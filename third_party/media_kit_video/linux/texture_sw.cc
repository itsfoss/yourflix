// This file is a part of media_kit
// (https://github.com/media-kit/media-kit).
//
// Copyright © 2021 & onwards, Hitesh Kumar Saini <saini123hitesh@gmail.com>.
// All rights reserved.
// Use of this source code is governed by MIT license that can be found in the
// LICENSE file.

#include "include/media_kit_video/texture_sw.h"

#include <string.h>

// YourFlix patch: mpv draws the video first and the subtitles on top of it, on
// the platform thread, while Flutter uploads the texture on its raster thread.
// Sharing one buffer let Flutter pick up frames whose subtitles were missing or
// half drawn, so finished frames are now passed on through these two.
typedef struct {
  guint8* pixels;
  gsize capacity;
  guint32 width;
  guint32 height;
} Frame;

struct _TextureSW {
  FlPixelBufferTexture parent_instance;
  guint32 current_width;
  guint32 current_height;
  VideoOutput* video_output;
  GMutex mutex;         /* Guards |pending| & |has_pending|. */
  Frame pending;        /* Newest finished frame, not yet taken by Flutter. */
  gboolean has_pending;
  Frame shown;          /* Frame Flutter reads. Raster thread only. */
};

G_DEFINE_TYPE(TextureSW, texture_sw, fl_pixel_buffer_texture_get_type())

static void texture_sw_init(TextureSW* self) {
  self->current_width = 1;
  self->current_height = 1;
  self->video_output = NULL;
  g_mutex_init(&self->mutex);
  self->pending = Frame{};
  self->has_pending = FALSE;
  self->shown = Frame{};
}

static void texture_sw_dispose(GObject* object) {
  G_OBJECT_CLASS(texture_sw_parent_class)->dispose(object);
}

static void texture_sw_finalize(GObject* object) {
  TextureSW* self = TEXTURE_SW(object);
  g_free(self->pending.pixels);
  g_free(self->shown.pixels);
  g_mutex_clear(&self->mutex);
  G_OBJECT_CLASS(texture_sw_parent_class)->finalize(object);
}

static void texture_sw_class_init(TextureSWClass* klass) {
  FL_PIXEL_BUFFER_TEXTURE_CLASS(klass)->copy_pixels = texture_sw_copy_pixels;
  G_OBJECT_CLASS(klass)->dispose = texture_sw_dispose;
  G_OBJECT_CLASS(klass)->finalize = texture_sw_finalize;
}

TextureSW* texture_sw_new(VideoOutput* video_output) {
  TextureSW* self = TEXTURE_SW(g_object_new(texture_sw_get_type(), NULL));
  self->video_output = video_output;
  return self;
}

void texture_sw_publish_frame(TextureSW* self,
                              const guint8* pixels,
                              guint32 width,
                              guint32 height) {
  gsize size = (gsize)width * height * 4;
  g_mutex_lock(&self->mutex);
  Frame* frame = &self->pending;
  if (frame->capacity < size) {
    g_free(frame->pixels);
    frame->pixels = (guint8*)g_malloc(size);
    frame->capacity = size;
  }
  memcpy(frame->pixels, pixels, size);
  frame->width = width;
  frame->height = height;
  self->has_pending = TRUE;
  g_mutex_unlock(&self->mutex);
}

gboolean texture_sw_copy_pixels(FlPixelBufferTexture* texture,
                                const guint8** buffer,
                                guint32* width,
                                guint32* height,
                                GError** error) {
  TextureSW* self = TEXTURE_SW(texture);
  VideoOutput* video_output = self->video_output;
  gint32 required_width = (guint32)video_output_get_width(video_output);
  gint32 required_height = (guint32)video_output_get_height(video_output);
  if (required_width > 0 && required_height > 0) {
    if (self->current_width != required_width ||
        self->current_height != required_height) {
      self->current_width = required_width;
      self->current_height = required_height;
      // Notify Flutter about the change in texture's dimensions.
      video_output_notify_texture_update(video_output);
    }
    g_mutex_lock(&self->mutex);
    if (self->has_pending) {
      Frame previous = self->shown;
      self->shown = self->pending;
      self->pending = previous;
      self->has_pending = FALSE;
    }
    g_mutex_unlock(&self->mutex);
    if (self->shown.pixels != NULL) {
      *buffer = self->shown.pixels;
      *width = self->shown.width;
      *height = self->shown.height;
    }
  }
  return TRUE;
}
