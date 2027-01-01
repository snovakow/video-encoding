# Video Encoding

**Bash + FFmpeg + Apple's HLS tools**

FFmpeg scripts and H.264 level and bitrate settings for encoding and streaming standard, 360° mono and 360° stereo video.

There is a script that encodes a video to a set of sizes, a calculator for the sizes, levels and bitrates, and a guide to the FFmpeg commands and settings behind them. The bitrate targets are for high-quality efficiency: video that looks good, in no more bits than that takes.

This repository is an archive, kept for reference.

The settings cover three kinds of video:

- **Standard** video keeps the shape of its source, such as 16:9.
- **360° mono** is one view of the whole surroundings, twice as wide as it is high.
- **360° stereo** is two of those views, one for each eye, stacked top and bottom to make a square frame.

| File | What it does |
|---|---|
| `encode.sh` | Encodes a video to one or more sizes with FFmpeg, and can package the result as an HLS stream |
| `encoding.html` | A calculator for the browser: the largest frame an H.264 level allows for a frame rate and shape, with a bitrate to suit |
| `lib.sh` | The arithmetic `encode.sh` uses |

## Using encode.sh

`encode.sh` expects 360° mono video unless it is told otherwise. Without `-crf` it encodes in two passes to an average bitrate.

```sh
# 360° mono, at the default widths of 2048 and 4096
./encode.sh -i input.mp4 -o output

# 360° stereo, at the default widths of 1440 and 2896
./encode.sh -i input.mp4 -o output -aspect stereo

# Standard video, in its own shape, at widths of 1280 and 1920
./encode.sh -i input.mp4 -o output -aspect same -r "1280 1920"

# A set quality rather than a set bitrate
./encode.sh -i input.mp4 -o output -crf 20

# H.265 or VP9, at a set quality
./encode.sh -i input.mp4 -o output -codec x265 -crf 28
./encode.sh -i input.mp4 -o output -codec vp9 -crf 31

# 360° mono at five widths from 960 to 4096, packaged for HLS
./encode.sh -i input.mp4 -o output -e -hls -hls-o stream
```

Add `-log` to print the commands without running them. `./encode.sh -h` lists every option.

`-b` sets the bitrate as a multiple of width × height at 30 fps, as a number or a fraction, and it scales with the frame rate from there. It is 1000/450 unless you change it, which is 2.22.

H.265 and VP9 need only about 50 to 75% of the bitrate H.264 does, so it's worth lowering for them: `-b 3/2` is about two thirds of the usual.

- **H.265** goes into MP4 files, with the tag that Safari and QuickTime need to play it. x265's own default for `-crf` is 28.
- **VP9** goes into WebM files with Opus sound, and Apple's tools can't package those for HLS. Its `-crf` goes from 0 to 63 and is most useful from 15 to 35. With it, `-b` is the most the video may average, and `-b 0` sets no limit.

## Using encoding.html

Open `encoding.html` in a browser. Choose a frame rate, a shape and a resolution from 1K to 8K, and it gives the frame sizes to use, with the level and bitrate for each. It can also list what every level allows.

**Custom** takes any other frame rate or shape, as two whole numbers, such as 30000/1001 or 16:9. Tick **Decimal** to give it as one number instead, such as 29.97 or 2.39. Whole numbers keep a shape exact. A decimal counts as about that shape, with the sides rounded to whole pixels, which often allows a slightly larger frame: at 4K and 29.97 fps, 1.7 gives 3760 × 2212 where 17:10 gives 3740 × 2200.

Tick **360 mode** for just the usual sizes of 360° video: a 2K and a 4K frame, mono or stereo.

## Sizes, levels and bitrates

An H.264 level caps a video's frame size, the pixels it decodes per second and its bitrate. Players go by it. A video marked too low can stutter or fail on a device that trusted the level, and one marked too high can be refused by a device that could have played it. The right level is the lowest one the video fits.

| Kind | Size | Level up to 30 fps | Level at 60 fps | Average bitrate at 30 fps |
|---|---|---|---|---|
| Standard | 1280 × 720 | 3.1 | 3.2 | 2.0 Mbit/s |
| Standard | 1920 × 1080 | 4.0 | 4.2 | 4.6 Mbit/s |
| Standard | 3840 × 2160 | 5.1 | 5.2 | 18.4 Mbit/s |
| 360° mono | 960 × 480 | 3.1 | 3.1 | 1.0 Mbit/s |
| 360° mono | 1344 × 672 | 3.1 | 3.2 | 2.0 Mbit/s |
| 360° mono | 2048 × 1024 | 4.0 | 4.2 | 4.7 Mbit/s |
| 360° mono | 2880 × 1440 | 5.0 | 5.1 | 9.2 Mbit/s |
| 360° mono | 4096 × 2048 | 5.1 | 5.2 | 18.6 Mbit/s |
| 360° stereo | 672 × 672 | 3.1 | 3.1 | 1.0 Mbit/s |
| 360° stereo | 960 × 960 | 3.1 | 3.2 | 2.0 Mbit/s |
| 360° stereo | 1440 × 1440 | 4.0 | 4.2 | 4.6 Mbit/s |
| 360° stereo | 2048 × 2048 | 5.0 | 5.1 | 9.3 Mbit/s |
| 360° stereo | 2896 × 2896 | 5.1 | 5.2 | 18.6 Mbit/s |

The levels follow the limits in the H.264 standard, which Wikipedia lists under [Levels](https://en.wikipedia.org/wiki/Advanced_Video_Coding#Levels). The bitrates are targets for high-quality efficiency, and follow three rules:

- **Average:** width × height × 2.22 bits per second at 30 fps (exactly, 1000 ÷ 450), and in proportion at other frame rates, so twice that at 60 fps.
- **Maximum:** 1.5 times the average.
- **Buffer:** twice the average, which is two seconds of video.

Each 360° size has about twice the pixels of the one before it, so a stream can move between them without a big jump in quality. The heights for stereo are multiples of 16, because other heights can cause trouble on Android.

## Encoding with FFmpeg

This makes a 1080p H.264 file from a source of up to 30 fps:

```sh
ffmpeg -i input.mp4 \
  -filter:v "scale=1920:1080:flags=lanczos,setsar=1/1" \
  -c:v libx264 -preset faster -profile:v high -level 4.0 -pix_fmt yuv420p \
  -crf 23 -maxrate 6912000 -bufsize 9216000 \
  -c:a aac -b:a 128k -movflags faststart output.mp4
```

For another size, change the scale, the level, and the maximum and buffer.

- **`-crf`** sets the quality, and lower is better. x264's default is 23, 17 to 28 is the useful range, and 17 or 18 looks the same as the source or close to it. Going up by 6 roughly halves the bitrate, and going down by 6 doubles it.
- **`-maxrate`** and **`-bufsize`** are the maximum and the buffer. They hold the bitrate down in busy scenes, so that a stream stays within what a connection can carry.
- **`-preset`** trades encoding time for file size. `faster` encodes quickly at good quality. Slower presets make smaller files at the same quality, with less to gain at each step.
- **`-movflags faststart`** puts the file's index at the front, so that it can start playing before it has all downloaded.

To aim for a file size instead of a quality, give the average bitrate with `-b:v` in place of `-crf`, and encode in two passes.

This joins the picture of one file with the sound of another, without encoding either again:

```sh
ffmpeg -i video.mp4 -i audio.mp4 -map 0:v -map 1:a -c copy output.mp4
```

## Streaming with HLS

HLS cuts a video into short segments and lists them in a playlist. With a playlist for each size, a player can move between sizes as its connection changes.

The segments here are 6 seconds long and each one starts on a keyframe, so the time between keyframes has to divide evenly into 6: every 1, 2, 3 or 6 seconds. Added to the command above, before the output file, this sets one every 2 seconds:

```sh
-force_key_frames "expr:gte(t,n_forced*2)"
```

Apple's `mediafilesegmenter` then cuts the segments, and `variantplaylistcreator` writes the playlist that ties the sizes together. `encode.sh -hls` runs both.

FFmpeg can also do this step, without Apple's tools. For two H.264 sizes with sound, made by `encode.sh` with `-key 2`, this writes the segments and a playlist for both, `stream/variant.m3u8`:

```sh
ffmpeg -i output/1280x720.mp4 -i output/1920x1080.mp4 -map 0 -map 1 -c copy \
  -f hls -hls_time 6 -hls_playlist_type vod -master_pl_name variant.m3u8 \
  -var_stream_map "v:0,a:0 v:1,a:1" stream/%v/prog_index.m3u8
```

H.265 needs `-hls_segment_type fmp4` as well. FFmpeg doesn't make the playlists of keyframes that Apple's tools do, which Apple's players use to show the picture while seeking.

## Requirements

- **FFmpeg**, built with x264, with x265 for H.265, and with libvpx and libopus for VP9. On a Mac, [MacPorts](https://www.macports.org) installs it with all of them: `sudo port install ffmpeg`.
- **Apple's HTTP Live Streaming tools**, for `encode.sh -hls` only. They come from [Apple's developer site](https://developer.apple.com/streaming/), and version 2.0.284 needs macOS 26 or later.

Last tested in January 2027 on macOS 12, with FFmpeg 9.1, x264 core 165, x265 4.2 and libvpx 1.17. Apple's tools don't run there, so `-hls` was only tested with stand-ins for them.
