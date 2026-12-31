# Patched packages

## media_kit_video

This is [media_kit_video](https://pub.dev/packages/media_kit_video) 2.0.1 (MIT licence, see its `LICENSE`)
with fixes for Linux. They come from media_kit's own pull requests, except where marked "YourFlix patch".

| Fix | From |
|---|---|
| Video is drawn with the GPU on X11. With Flutter 3.38 and later it always fell back to slow software rendering there ([issue 7](https://github.com/itsfoss/yourflix/issues/7), [media_kit #1404](https://github.com/media-kit/media-kit/issues/1404)). | [PR 1466](https://github.com/media-kit/media-kit/pull/1466), open |
| No black video with GPU rendering on Intel Xe2 graphics. | [PR 1464](https://github.com/media-kit/media-kit/pull/1464), open |
| GPU rendering doesn't hold up Flutter's drawing until a frame is due. | [PR 1440](https://github.com/media-kit/media-kit/pull/1440), merged after 2.0.1 |
| Software rendering doesn't hold up the interface until a frame is due. | [PR 1497](https://github.com/media-kit/media-kit/pull/1497), open |
| Subtitles don't flicker with software rendering. | YourFlix |

We changed three things in those pull requests:

- On Wayland, outputs that 2.0.1 drew in software still are. PR 1466 moves them to the GPU as well; here only X11 does that
  for now (`linux/video_output.cc`).
- PR 1464 leaked GPU memory each time the video size changed.
- PR 1464 needs OpenGL ES 3. Without it, the app would have crashed; now the extra copy is skipped (`linux/texture_gl.cc`).

The subtitle fix: without GPU rendering, the plugin gave Flutter the same buffer mpv was still drawing into. mpv adds
subtitles last, so now and then a frame was shown with the subtitle missing or cut off. The plugin now hands over a copy of
each finished frame. It is in `linux/texture_sw.cc`, `linux/include/media_kit_video/texture_sw.h` and
`linux/video_output.cc`.

To see which way a video is drawn, start YourFlix from a terminal, play something and look for `H/W rendering` or
`S/W rendering` in the output.

To see all the changes, compare the folder with the published package:

```bash
diff -r ~/.pub-cache/hosted/pub.dev/media_kit_video-2.0.1 third_party/media_kit_video
```

### Keeping up with media_kit

[A workflow](../.github/workflows/media-kit.yml) checks media_kit every week and opens an issue when there is a new release,
a change to its Linux code, or news on a pull request we follow. To check by hand:

```bash
scripts/check-media-kit.sh
```

After reviewing the changes, record them as seen and commit the updated `media_kit_video.upstream.json`:

```bash
scripts/check-media-kit.sh --update
```

To follow another pull request, add it to `pull_requests` in that file.

Once a media_kit release has all the fixes above, delete the folder, `media_kit_video.upstream.json`, the script and the
workflow, and put `media_kit_video: ^<version>` back in `pubspec.yaml`.
