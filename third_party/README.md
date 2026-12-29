# Patched packages

## media_kit_video

This is [media_kit_video](https://pub.dev/packages/media_kit_video) 2.0.1 (MIT licence, see its `LICENSE`)
with one fix for Linux.

When there is no GPU rendering, which includes most X11 desktops with current Flutter versions
([media_kit #1404](https://github.com/media-kit/media-kit/issues/1404)), the plugin gave Flutter the same buffer mpv was
still drawing into. mpv adds subtitles last, so now and then a frame was shown with the subtitle missing or cut off. The
plugin now hands over a copy of each finished frame.

The changes are in `linux/texture_sw.cc`, `linux/include/media_kit_video/texture_sw.h` and `linux/video_output.cc`,
marked with "YourFlix patch". To see them, compare the folder with the published package:

```bash
diff -r ~/.pub-cache/hosted/pub.dev/media_kit_video-2.0.1 third_party/media_kit_video
```

Once media_kit has a fix of its own, delete the folder and put `media_kit_video: ^<version>` back in `pubspec.yaml`.
