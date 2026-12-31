# Video playback problems

## The picture is black, garbled or flickering

Some graphics drivers have trouble with the way YourFlix draws video. Go to Settings -> Playback, switch off "Hardware video rendering" and open the video again.

YourFlix then draws the picture with the processor instead of the graphics card. That works everywhere, but it's slower, and the picture is drawn at 1920x1080 at most.

If this helps, please [open an issue](https://github.com/itsfoss/yourflix/issues) and mention your graphics card and driver.

## Video lags while the sound is fine

First check that "Hardware video rendering" is on in Settings -> Playback.

Then see how the video is drawn. Start YourFlix from a terminal, play something and look for one of these lines:

- `H/W rendering`: the graphics card draws the video
- `S/W rendering`: the processor draws it; the reason is given in brackets

If the graphics card is used and heavy files, such as 4K ones, still stutter, your system may be missing the driver for hardware decoding. On Ubuntu or Debian with newer Intel graphics, you can install it with:

```bash
sudo apt install intel-media-va-driver
```

---

[Back to the README](../README.md) · [All docs](README.md)
