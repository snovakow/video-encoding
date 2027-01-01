#!/bin/bash
source "$(dirname "$BASH_SOURCE")/lib.sh"

# These are for HLS, where a player may start with the first size it's given, so they aren't in order of size
resolutions_mono="1344 960 2048 2880 4096" # 1280 640 960 1920 2048 2560 2880 3840 4096
resolutions_stereo="960 672 1440 2048 2896" # 960 672 1440 2048 2896

resolutions_mono2="2048 4096"
resolutions_stereo2="1440 2896"

AR_MONO="mono"
AR_STEREO="stereo"
AR_CONVERT="convert"
AR_SAME="same"

display_help() {
    echo
    echo "$(basename "$0") -- Program to process videos. FFmpeg required for encoding. mediafilesegmenter and variantplaylistcreator required for HLS."
    echo
    echo "Version: 1.0"
    echo
    echo "Usage: $(basename "$0") [options]"
    echo
    echo "General Options --------------------------------------------------------------"
    echo
    echo "   -? | -h | -help | --help"
    echo "              Show this help message."
    echo "   -e | --encode"
    echo "              Encode video (default: false, unless nothing else enabled)."
    echo "   -log       Output logs only without executing any commands."
    echo "   -basename <string>"
    echo "              Base name to prefix output files."
    echo "   -keep      Keep all intermediate files."
    echo
    echo "Dependency Locations ---------------------------------------------------------"
    echo
    echo "   -ffmpeg <path>"
    echo "   -ffprobe <path>"
    echo "   -mediafilesegmenter <path>"
    echo "   -variantplaylistcreator <path>"
    echo
    echo "Streaming Options ----------------------------------------------------------"
    echo
    echo "   -hls       Generate HLS stream, with i-frames."
    echo "   -hls-o | --hls-output <path>"
    echo "              Output directory for HLS (default: current directory)."
    echo "   -hls-2K | -hls-2k"
    echo "              Generate 2K output."
    echo "   -hls-1 | --hls-single"
    echo "              Generate single file HLS stream."
    echo
    echo "Video Options ----------------------------------------------------------------"
    echo
    echo "   -i | --input <path>"
    echo "              Input video source."
    echo "   -o | --output <path>"
    echo "              Video output directory (default: current directory)."
    echo "   -codec <value>"
    echo "              Encoding codec. Values:"
    echo "                  x264  (default)"
    echo "                  x265  (50-75% of x264 bitrate recommended)"
    echo "                  VP9 | vp9  (50-75% of x264 bitrate recommended, WebM output, not for HLS)"
    echo "   -a | --audio <value>"
    echo "              Audio codec as FFmpeg argument (default: aac for mp4, opus for VP9)."
    echo "   -aspect <value>"
    echo "              How to handle the video aspect ratio:"
    echo "                  ${AR_MONO} : Process a 360 video (default)."
    echo "                  ${AR_STEREO} : Process a top-bottom stereo video."
    echo "                  ${AR_CONVERT} : Take the top half of a top-bottom stereo video."
    echo "                  ${AR_SAME} : Retain input video dimensions."
    echo "   -crf <number>"
    echo "              Enable and set the x264 crf value:"
    echo "                  x265 default=28, lossless=24"
    echo "                  VP9 range=0-63, recommended 15-35, 31 recommended for 2K"
    echo "                  +/-6 is about double/half original bitrate"
    echo "                      Range: 0–51"
    echo "                      Sane Range: 17–28"
    echo "                      Default: 23"
    echo "                      Lossless: 0"
    echo "                      Visually Lossless: 17-18"
    echo "   -b | --bitrate <number>"
    echo "              Bitrate, multiple of width x height x fps/30, as a number or as n/d."
    echo "              Not relevant for crf encoding, unless VP9 encoding, or as a baseline for default bufsize or maxrate."
    echo "              With VP9 CRF encoding, it sets the max rate, '0' sets no max rate."
    echo "              Default: 2.22 (1000/450)"
    echo "   -bs | --bufsize <number>"
    echo "              Buffer size, multiple of width x height x fps/30, as a number or as n/d."
    echo "              Not relevant for VP9 CRF encoding."
    echo "              Use 'x' to not set a bufsize."
    echo "              Recommended: 1-2s"
    echo "              Default: 2s (With default bitrate, 1000/225=4.44)"
    echo "   -bx | --maxrate <number>"
    echo "              Maximum bitrate, multiple of width x height x fps/30, as a number or as n/d."
    echo "              Only relevant with bufsize."
    echo "              Not relevant for VP9 CRF encoding."
    echo "              Recommended 110-150% of bitrate, 200% is acceptable."
    echo "              Default: 150% of the bitrate (With default bitrate, 1000/300=3.33)"
    echo "   -p | --preset <value>"
    echo "              Set the preset (default: faster, not relevant for VP9):"
    echo "                  uf | ultrafast"
    echo "                  sf | superfast"
    echo "                  vf | veryfast"
    echo "                  fr | faster  (Great quality faster encode)"
    echo "                  f | fast"
    echo "                  m | medium"
    echo "                  s | slow  (5-10% better than medium)"
    echo "                  sr | slower  (5% better than slow)"
    echo "                  vs | veryslow  (3% better than slower)"
    echo "                  p | placebo  (~1% better than veryslow, not useful)"
    echo "   -tune <value>"
    echo "              Type of input content. Not relevant for VP9."
    echo "              'fastdecode' and 'zerolatency' can be combined with the others using full names and comma separating."
    echo "              x265 takes one at a time, and has no 'film' or 'stillimage'."
    echo "              Tunings include:"
    echo "                  f | film  (use for high quality movie content; lowers deblocking)"
    echo "                  a | animation  (good for cartoons; uses higher deblocking and more reference frames)"
    echo "                  g | grain  (preserves the grain structure in old, grainy film material)"
    echo "                  s | stillimage  (good for slideshow-like content)"
    echo "                  d | fastdecode  (allows faster decoding by disabling certain filters)"
    echo "                  z | zerolatency  (good for fast encoding and low-latency streaming)"
    echo "   -r | --resolutions <numbers>"
    echo "              Output resolution widths, space delimited."
    echo "                  Use 'o' or 'original' to inidicate input video width."
    echo "                  Use 'c' or 'copy' to inidicate input video width and height."
    echo "                  Default Mono: \"${resolutions_mono2}\", hls=\"${resolutions_mono}\""
    echo "                  Default Stereo: \"${resolutions_stereo2}\", hls=\"${resolutions_stereo}\""
    echo "   -full      Add the input resolution to the resolution list."
    echo "   -key | --key-frames <number>"
    echo "              FFmpeg force_key_frames in seconds (default: 2). For HLS, needs to be a factor of 6: 6, 3, 2, 1."
    echo "   -fps <number>"
    echo "              Frame rate, as a number or as n/d (default: the input's)."
    echo "   -time <number>"
    echo "              Encode time in seconds."
    echo
    exit 1
}

# A file name or a path as it goes into a command, which Bash reads again to run it. Anything in a name that Bash would
# act on is escaped.
quote() {
    printf %q "$1"
}

# One fact about the source's video, as ffprobe names it
probe() {
    "$ffprobe" -v error -select_streams v:0 -show_entries $1 -of default=noprint_wrappers=1:nokey=1 "$video"
}

# Prints a command, and runs it unless it's only to be printed. A failure becomes the script's own exit status.
status=0
run() {
    echo "$1"
    if [[ $executeCommands = true ]]; then echo; eval "$1" || status=$?; fi
}

ffmpeg="ffmpeg"
ffprobe="ffprobe"
mediafilesegmenter="mediafilesegmenter"
variantplaylistcreator="variantplaylistcreator"

do_encode=false
executeCommands=true
do_stream=false
do_2k=false
do_single=false
do_keep=false
do_full=false

do_keyRate=false

aspectMode=""

cropFilterDef="crop=h=in_h/2:y=0,"
cropFilter=""

video=""
preset=faster
tune=""

namePrefix=""
output="."
videoOut="."
keyRate=2
time=""
frameRate=""
frameRateVal=""
crfEn=false
crf=23

vcodec="libx264"
acodec=""

bitrateScale=""
maxrateScale=""
bufsizeScale=""
bufsizeDo=true

resolutions=""

while [ $# -gt 0 ]
do
    case "$1" in
        -\?|-h|-help|--help) display_help; ;;
        -e|--encode) do_encode=true; ;;
        -log) executeCommands=false; ;;
        -basename) namePrefix="$2"; shift;;
        -keep) do_keep=true; ;;

        -ffmpeg) ffmpeg="$2"; shift;;
        -ffprobe) ffprobe="$2"; shift;;
        -mediafilesegmenter) mediafilesegmenter="$2"; shift;;
        -variantplaylistcreator) variantplaylistcreator="$2"; shift;;

        -hls) do_stream=true; ;;
        -hls-o|--hls-output) output="$2"; shift;;
        -hls-2K|-hls-2k) do_2k=true; ;;
        -hls-1|--hls-single) do_single=true; ;;

        -i|--input) video="$2"; shift;;
        -o|--output) videoOut="$2"; shift;;
        -codec) 
			vcodec="$2"; shift
            if [[ "$vcodec" = "x264" ]]; then vcodec="libx264"
            elif [[ "$vcodec" = "x265" ]]; then vcodec="libx265"
            elif [[ "$vcodec" = "VP9" || "$vcodec" = "vp9" ]]; then vcodec="libvpx-vp9"
            else 
                echo
                echo "Invalid codec "$vcodec
                display_help
            fi
			;;
        -a|--audio) acodec="$2"; shift;;
        -aspect)
            aspectMode="$2"; shift
            if [[   "$aspectMode" != "$AR_MONO" &&
                    "$aspectMode" != "$AR_STEREO" &&
                    "$aspectMode" != "$AR_CONVERT" &&
                    "$aspectMode" != "$AR_SAME" ]];
            then
                echo
                echo "Invalid aspect option value: $aspectMode"
                display_help
            fi
            ;;
        -crf)
            crf="$2"; shift
            crfEn=true
            ;;
        -b|--bitrate) bitrateScale="$2"; shift;;
        -bs|--bufsize) bufsizeScale="$2"; shift;;
        -bx|--maxrate) maxrateScale="$2"; shift;;
        -p|--preset)
            preset="$2"; shift
            if [[ "$preset" = "uf" ]]; then preset="ultrafast"; fi
            if [[ "$preset" = "sf" ]]; then preset="superfast"; fi
            if [[ "$preset" = "vf" ]]; then preset="veryfast";  fi
            if [[ "$preset" = "fr" ]]; then preset="faster";    fi
            if [[ "$preset" = "f" ]];  then preset="fast";      fi
            if [[ "$preset" = "m" ]];  then preset="medium";    fi
            if [[ "$preset" = "s" ]];  then preset="slow";      fi
            if [[ "$preset" = "sr" ]]; then preset="slower";    fi
            if [[ "$preset" = "vs" ]]; then preset="veryslow";  fi
            if [[ "$preset" = "p" ]];  then preset="placebo";   fi
            if [[   "$preset" != "ultrafast" &&
                    "$preset" != "superfast" &&
                    "$preset" != "veryfast" &&
                    "$preset" != "faster" &&
                    "$preset" != "fast" &&
                    "$preset" != "medium" &&
                    "$preset" != "slow" &&
                    "$preset" != "slower" &&
                    "$preset" != "veryslow" &&
                    "$preset" != "placebo" ]];
            then
                echo
                echo "Invalid preset $preset"
                display_help
            fi
            ;;
        -tune)
            tune="$2"; shift
            if [[ "$tune" = "f" ]]; then tune="film";           fi
            if [[ "$tune" = "a" ]]; then tune="animation";      fi
            if [[ "$tune" = "g" ]]; then tune="grain";          fi
            if [[ "$tune" = "s" ]]; then tune="stillimage";     fi
            if [[ "$tune" = "d" ]]; then tune="fastdecode";     fi
            if [[ "$tune" = "z" ]]; then tune="zerolatency";    fi
            ;;
        -r|--resolutions) resolutions="$2"; shift;;
        -full) do_full=true; ;;
        -key|--key-frames )
            keyRate="$2"; shift
            do_keyRate=true;
            if [[   "$keyRate" != "6" &&
                    "$keyRate" != "3" &&
                    "$keyRate" != "2" &&
                    "$keyRate" != "1" ]];
            then
                echo
                echo "Invalid force_key_frames $keyRate"
                display_help
            fi
            ;;
        -fps) frameRate="-r $2 "; frameRateVal=$2; shift;;
        -time) time="$2"; shift;;
        *)
            echo
            echo "Invalid option: $1"
            display_help;;
    esac
    shift
done

if [[ $do_encode = false && $do_stream = false ]]; then
    do_encode=true
fi

if [[ "$vcodec" = "libx265" && ( $tune = "film" || $tune = "stillimage" || $tune = *,* ) ]]; then
    echo
    echo "Invalid tune for x265: $tune"
    display_help
fi

if [[ $do_stream = true && "$vcodec" = "libvpx-vp9" ]]; then
    echo
    echo "VP9 can't be packaged for HLS: mediafilesegmenter doesn't take WebM files."
    display_help
fi

if [[ ! -z $aspectMode ]]; then
    if [[ $aspectMode = $AR_MONO ]]; then echo "Processing a 360 video"; fi
    if [[ $aspectMode = $AR_STEREO ]]; then echo "Processing top-bottom stereo video"; fi
    if [[ $aspectMode = $AR_CONVERT ]]; then echo "Processing top-bottom stereo video cropped to mono"; fi
    if [[ $aspectMode = $AR_SAME ]]; then echo "Processing a video with an arbitrary aspect ratio"; fi
fi

echo
if [[ $aspectMode = $AR_CONVERT ]]; then
    cropFilter=$cropFilterDef
    echo "Processing top-bottom stereo video cropped to mono"
fi
if [[ $aspectMode = $AR_STEREO ]]; then
    echo "Processing top-bottom stereo video"
fi

echo "Encode video = "$do_encode

if [[ ! -z $namePrefix ]]; then
    echo "Output filenames prefix = "$namePrefix
fi

if [[ $do_encode = true ]]; then
	echo "Video codec: "$vcodec
	if [[ -z $acodec ]]; then
        if [[ "$vcodec" = "libvpx-vp9" ]]; then
			acodec="libopus"
		else
			acodec="aac"
        fi
	fi
	echo "Audio codec: "$acodec
fi

if [[ $do_encode = true && $crfEn = true ]]; then
    echo "CRF = "$crf
fi

# Bash works in whole numbers, so a bitrate of 2.5 becomes 25/10
for name in bitrateScale maxrateScale bufsizeScale; do
    scale=${!name}
    if [[ $scale =~ ^([0-9]*)\.([0-9]+)$ ]]; then
        printf -v $name %s "$((10#${BASH_REMATCH[1]}${BASH_REMATCH[2]}))/1${BASH_REMATCH[2]//?/0}"
    elif [[ ! -z $scale && ! $scale =~ ^[0-9]+(/[1-9][0-9]*)?$ && "$name $scale" != "bufsizeScale x" ]]; then
        echo
        echo "Invalid ${name%Scale}: $scale"
        display_help
    fi
done

if [[ $do_encode = true ]]; then
    crfNote="only used to calculate default maxrate and bufsize"
    if [[ "$vcodec" = "libvpx-vp9" && $crfEn = true ]]; then
        # VP9 is held to an average here, rather than to a maximum and a buffer, and "-bs x" lifts that too
        crfNote="the most it may average, 0 sets no limit"
        if [[ $bufsizeScale = "x" ]]; then bitrateScale=0; fi
        bufsizeScale="x"
    fi
    if [[ -z $bitrateScale ]]; then
        bitrateScale=1000/450
        lib_div_parse float_bitrateScale $bitrateScale num den
        if((den==1)); then amount=$num; else amount="scale, scale = ${bitrateScale} = ${float_bitrateScale}"; fi
        if [[ $bufsizeScale != "x" || "$vcodec" = "libvpx-vp9" ]]; then
            if [[ $crfEn = true ]]; then
                echo "bitrate = W x H x fps/30 x ${amount} (default, ${crfNote})"
            else
                echo "bitrate = W x H x fps/30 x ${amount} (default)"
            fi
        fi
    else
        lib_div_parse float_bitrateScale $bitrateScale num den
        if((den==1)); then amount=$num; else amount="scale, scale = ${bitrateScale} = ${float_bitrateScale}"; fi
        if [[ $crfEn = true ]]; then
            echo "bitrate = W x H x fps/30 x ${amount} (${crfNote})"
        else
            echo "bitrate = W x H x fps/30 x "$amount
        fi
    fi
    if [[ $bufsizeScale != "x" ]]; then
        if [[ -z $maxrateScale ]]; then
            maxrateScale=3*${bitrateScale}/2
            echo "maxrate = W x H x fps/30 x scale, scale = ${maxrateScale} = "$(mul 1.5 $float_bitrateScale)" (default)"
        else
            lib_div_parse float_maxrateScale $maxrateScale num den
            if((den==1)); then amount=$num; else amount="scale, scale = ${maxrateScale} = ${float_maxrateScale}"; fi
            echo "maxrate = W x H x fps/30 x "$amount
        fi
    fi
    if [[ -z $bufsizeScale ]]; then
        bufsizeScale=2*${bitrateScale}
        echo "bufsize = W x H x fps/30 x scale, scale = ${bufsizeScale} = "$(mul 2 $float_bitrateScale)" (default)"
    else
        if [[ $bufsizeScale = "x" ]]; then
            bufsizeDo=false
            echo "maxrate and bufsize not set"
        else
            lib_div_parse float_bufsizeScale $bufsizeScale num den
            if((den==1)); then amount=$num; else amount="scale, scale = ${bufsizeScale} = ${float_bufsizeScale}"; fi
            echo "bufsize = W x H x fps/30 x "$amount
        fi
    fi
fi

if [[ $do_encode = true || $do_stream = true ]]; then
    if [[ -z $video ]]; then
        echo
        echo "No video input."
        display_help
    fi
    if [[ -z $(probe stream=width) ]]; then
        echo
        echo "No video found in: $video"
        exit 1
    fi

    echo "video = "$video
    echo "video output location = "$videoOut
    if [[ $do_encode = true ]]; then
        if [[ "$vcodec" != "libvpx-vp9" ]]; then
			echo "preset = "$preset
			if [[ ! -z $tune ]]; then
				echo "tune = "$tune
			fi
        fi
        if [[ $do_stream = true ]]; then
            echo "force_key_frames = "$keyRate"s"
        fi
        if [[ ! -z $frameRateVal ]]; then
            echo "fps = "$frameRateVal
        fi
        if [[ ! -z $time ]]; then
            echo "duration = "$time"s"
            time="-t ${time} "
        fi
    fi
fi

echo
echo "Generate stream = "$do_stream
if [[ $do_stream = true ]]; then
    echo "output location = "$output
fi

levels=(
"1"
"1b"
"1.1"
"1.2"
"1.3"
"2"
"2.1"
"2.2"
"3"
"3.1"
"3.2"
"4"
"4.1"
"4.2"
"5"
"5.1"
"5.2"
"6"
"6.1"
"6.2"
)

speeds=(
1485
1485
3000
6000
11880
11880
19800
20250
40500
108000
216000
245760
245760
522240
589824
983040
2073600
4177920
8355840
16711680
)

sizes=(
99
99
396
396
396
396
792
1620
1620
3600
5120
8192
8192
8704
22080
36864
36864
139264
139264
139264
)

rates=(
64
128
192
384
768
2000
4000
4000
10000
14000
20000
20000
50000
50000
135000
240000
240000
240000
480000
800000
)

buffers=(
175
350
500
1000
2000
2000
4000
4000
10000
14000
20000
25000
62500
62500
135000
240000
240000
240000
480000
800000
)

levelLength=${#levels[@]}

# The lowest level with room for the frame, at its frame rate, and for the bitrate and buffer, in bits.
# Neither side of a frame may pass the square root of 8 times the size, and High profile has 1.25 times the
# bitrates and buffers of the tables.
function findLevel { # width, height, bitrate, buffer
    local across=$((($1+15)/16))
    local down=$((($2+15)/16))
    local blocks=$((across*down))
    local i
    for (( i=0; i<levelLength-1; i++ )); do
        if (( blocks<=sizes[i] && across*across<=8*sizes[i] && down*down<=8*sizes[i] &&
              blocks*fps_num<=speeds[i]*fps_den && $3<=rates[i]*1250 && $4<=buffers[i]*1250 )); then
            break
        fi
    done
    echo ${levels[i]}
}

if [[ -z $resolutions ]]; then 
    if [[ $aspectMode = $AR_STEREO ]]; then
        if [[ $do_stream = true ]]; then resolutions=$resolutions_stereo; else resolutions=$resolutions_stereo2; fi
    else
        if [[ $do_stream = true ]]; then resolutions=$resolutions_mono; else resolutions=$resolutions_mono2; fi
    fi
fi

if [[ $do_full = true ]]; then
    resolutions="${resolutions} c"
fi

declare -a widths=($resolutions)
declare -a heights
dataLength=${#widths[@]}

if [[ $do_encode = true ]]; then
    if [[ -z $frameRateVal ]]; then 
        frameRateVal=$(probe stream=avg_frame_rate)
    fi
    if [[ ! $frameRateVal =~ ^[1-9][0-9]*(\.[0-9]+)?(/[1-9][0-9]*)?$ ]]; then
        echo
        echo "Invalid frame rate: \"${frameRateVal}\". Set it with -fps."
        display_help
    fi
    lib_div_parse float_fps $frameRateVal fps_num fps_den
    if [[ $fps_num = *.* ]]; then
        fps_num=$(round $(mul $fps_num 1000))
        fps_den=$((fps_den*1000))
    fi
fi

in_width=0
in_height=0
if [[ $do_encode = true || $do_stream = true ]]; then
    in_width=$(probe stream=width)
    in_height=$(probe stream=height)

    # The size a video shows at can differ from the one it's stored at. Its pixels may not be square, as in DV and HDV,
    # and FFmpeg turns upright what was recorded with the camera on its side, as phones do.
    pixel=$(probe stream=sample_aspect_ratio)
    if [[ $pixel != "1:1" && $pixel =~ ^([1-9][0-9]*):([1-9][0-9]*)$ ]]; then
        in_width=$(((in_width*BASH_REMATCH[1]+BASH_REMATCH[2])/(2*BASH_REMATCH[2])*2)) # To the nearest even number
    fi
    if [[ $(probe stream_side_data=rotation) =~ ^-?(90|270)$ ]]; then
        width=$in_width
        in_width=$in_height
        in_height=$width
    fi

	if [[ $aspectMode = $AR_CONVERT ]]; then
		in_height=$[in_height/2]
	fi

    # The video is encoded in 4:2:0, which needs even sides
    in_width=$((in_width/2*2))
    in_height=$((in_height/2*2))

	# A width the source is too small for becomes the source's own, and c adds nothing after that. Smaller widths
	# are still added, as a list doesn't have to be in order of size.
	sizeCount=0
	sourceReached=false
	for (( i=0; i<dataLength; i++ )); do
		width=${widths[$i]}

		if [[ $width = "c" || $width = "copy" ]]; then
			if [[ $sourceReached = true ]]; then continue; fi
			width=$in_width
			height=$in_height
		else
			if [[ $width = "o" || $width = "original" ]]; then width=$in_width; fi
			if (( in_width < width )); then
				width=$in_width
				sourceReached=true
			fi
			width=$((width/2*2))

			if [[ $aspectMode = $AR_SAME ]]; then
				height=$(((width*in_height+in_width)/(2*in_width)*2)) # To the nearest even number
			elif [[ $aspectMode = $AR_STEREO ]]; then
				height=$(min $width $in_height)
				height=$[height/16*16] # Height multiples of 16 avoids Android issues with stereo videos
			else
				height=$(min $[width/2] $in_height)
				height=$[height/2*2]
			fi
		fi

		# The source's own size can come up more than once, and two encodes can't share a file
		for (( j=0; j<sizeCount; j++ )); do
			if (( widths[j]==width && heights[j]==height )); then continue 2; fi
		done
		widths[$sizeCount]=$width
		heights[$sizeCount]=$height
		sizeCount=$((sizeCount+1))
	done
	dataLength=$sizeCount

	#     if [[ $aspectMode = $AR_STEREO ]]; then
	#         in_width=$[in_width/16*16] # Multiples of 16 should produce better encodes, and avoids Android issues with stereo videos
	#     else
	#         in_width=$[in_width/2/2*2*2] # Make sure 2:1 height results
	#     fi
fi

if [[ $do_encode = true ]]; then
    echo
    if [[ $executeCommands = true ]]; then mkdir -p "$videoOut"; fi
	codecProfile="high"
	if [[ "$vcodec" = "libx265" ]]; then
		codecProfile="main"
	elif [[ "$vcodec" = "libvpx-vp9" ]]; then
		codecProfile="0" # For HDR, a profile or 2 or 3 is required.
	fi
    # Codec parameters are split at colons and have quotes and escapes of their own, so a path in them has these escaped
    paramPath=$(echo "$videoOut" | sed "s/[\\\\':]/\\\\&/g")

    # x264 scales one first pass to every size, so they all share a log. It's named here because the log
    # FFmpeg would name has a number in it, which isn't the same in the second pass for any size but the first.
    # The pass is left to FFmpeg's own option, as only that has x264 run its fast first pass.
    passParam="-x264-params stats=$(quote "${paramPath}/x264_2pass.log") -pass "

    command="$(quote "$ffmpeg") -i $(quote "$video")"
    command264_1=$command
    command264_2=$command
    commandVP9=""
    for (( i=0; i<dataLength; i++ )); do
        width=${widths[$i]}
        height=${heights[$i]}

        bitrateAudio=128
        if (( width*height <= 1920*960 )); then bitrateAudio=96; fi
        if (( width*height <= 960*480 )); then bitrateAudio=64; fi

        forceKeyFrames=""
        if [[ $do_stream = true || $do_keyRate = true ]]; then
            forceKeyFrames="-force_key_frames 'expr:gte(t,n_forced*${keyRate})' "
        fi

        filter="${cropFilter}scale=${width}:${height}:flags=lanczos,setsar=1/1"
        filter="-filter:v \"${filter}\""

        res_rate=$((width*height*fps_num/fps_den/30))
        bitrate=$[$res_rate*$bitrateScale]

        if [[ "$vcodec" = "libvpx-vp9" ]]; then
            # VP9 takes two passes for a crf as well as for a bitrate, as libvpx only has all its means to quality in two.
            # These are Google's settings for video on demand: a first pass for each size, at speed 4, then a second at 1,
            # or at 2 from 720 lines up, at least half the bitrate throughout, and a keyframe every 240 frames at most.
            # VP9 has levels of its own, and libvpx is left to work that out.
            rateParam="-b:v ${bitrate}"
            if [[ $crfEn = true ]]; then
                rateParam="-crf ${crf} ${rateParam}"
            else
                rateParam="${rateParam} -minrate $[$bitrate/2]"
                if [ $bufsizeDo = true ]; then
                    rateParam="${rateParam} -maxrate $[$res_rate*$maxrateScale] -bufsize $[$res_rate*$bufsizeScale]"
                fi
            fi
            speed=1
            if (( height >= 720 )); then speed=2; fi

            echo $width "x" $height": ${rateParam} audio=${bitrateAudio}k"
            command="$(quote "$ffmpeg") -i $(quote "$video") -y ${time}${frameRate}${forceKeyFrames}${filter} -pix_fmt yuv420p"
            command="$command -c:v ${vcodec} -profile:v ${codecProfile} ${rateParam} -g 240"
            command="$command -passlogfile $(quote "${videoOut}/vp9_2pass_${width}x${height}") -pass"
            if [[ ! -z $commandVP9 ]]; then commandVP9="$commandVP9 && "; fi
            commandVP9="${commandVP9}$command 1 -cpu-used 4 -an -f webm -hide_banner /dev/null && $command 2 -cpu-used ${speed}"
            commandVP9="$commandVP9 -c:a ${acodec} -b:a ${bitrateAudio}k -hide_banner $(quote "${videoOut}/${namePrefix}${width}x${height}.webm")"
            continue
        fi

        # FFmpeg takes these in bits per second for both codecs, where x265's own parameters are in kilobits
        rateStr=""
        rateParam=""
        maxrate=0
        bufsize=0
        if [ $bufsizeDo = true ]; then
            maxrate=$[$res_rate*$maxrateScale]
            bufsize=$[$res_rate*$bufsizeScale]
            rateParam="-maxrate ${maxrate} -bufsize ${bufsize} "
            rateStr="maxrate=${maxrate} bufsize=${bufsize} "
        elif [ $crfEn = false ]; then
            maxrate=$bitrate
        fi

        if [[ "$vcodec" = "libx265" ]]; then
            # H.265 has levels of its own, which x265 works out from the size, the frame rate and the limits it's given.
            # Apple's players only take H.265 with this tag, and it has a first pass for each size.
            codecParam="-profile:v ${codecProfile} -tag:v hvc1"
            levelStr=""
            passParam="-x265-params stats=$(quote "${paramPath}/x265_2pass_${width}x${height}"):pass="
        else
            level=$(findLevel $width $height $maxrate $bufsize)
            codecParam="-profile:v ${codecProfile} -level ${level}"
            levelStr=" level=${level}"
        fi
        if [ $crfEn = false ]; then
            rateParam="${rateParam}${passParam}"
        fi

		presetFlag="-preset $preset "
		tuneFlag=""
		if [[ ! -z $tune ]]; then
			tuneFlag="-tune $tune "
		fi

        if [[ $crfEn = false ]]; then
            echo $width "x" $height": bitrate=$bitrate ${rateStr}audio=${bitrateAudio}k${levelStr}"
            command="-y ${time}${frameRate}${tuneFlag}${presetFlag}-movflags faststart ${forceKeyFrames}${filter}"
            command="$command -pix_fmt yuv420p -c:v ${vcodec} ${codecParam} -b:v ${bitrate}"
            if [[ "$vcodec" = "libx265" ]] || (( i == (dataLength-1)/2 )); then
              command264_1="$command264_1 $command -an -f mp4 ${rateParam}1 -hide_banner /dev/null"
            fi
            command264_2="$command264_2 $command -c:a ${acodec} -b:a ${bitrateAudio}k ${rateParam}2 -hide_banner $(quote "${videoOut}/${namePrefix}${width}x${height}.mp4")"
        else
            echo $width "x" $height": ${rateStr}audio=${bitrateAudio}k${levelStr}"
            command="$command -y ${time}${frameRate}${tuneFlag}${presetFlag}-movflags faststart"
            command="$command ${forceKeyFrames}${rateParam}${codecParam}"
            command="$command ${filter} -c:a ${acodec} -b:a ${bitrateAudio}k -pix_fmt yuv420p -c:v ${vcodec} -crf $crf -hide_banner"
            command="$command $(quote "${videoOut}/${namePrefix}${width}x${height}.mp4")"
        fi
    done

    echo
    if [[ "$vcodec" = "libvpx-vp9" ]]; then
        command=$commandVP9
    elif [ $crfEn = false ]; then
        command="$command264_1 && $command264_2"
    fi
    run "$command"

    if [[ $do_keep = false && ( $crfEn = false || "$vcodec" = "libvpx-vp9" ) ]]; then
        if [[ $executeCommands = true ]]; then 
			if [[ "$vcodec" = "libx265" ]]; then
				rm -f "${videoOut}"/x265_2pass_*x*
			elif [[ "$vcodec" = "libvpx-vp9" ]]; then
				rm -f "${videoOut}"/vp9_2pass_*x*.log
			else
				rm -f "${videoOut}"/x264_2pass.log "${videoOut}"/x264_2pass.log.mbtree
			fi
		fi
    fi

    if (( status != 0 )); then
        echo
        echo "The encode failed."
        exit $status
    fi
fi

base="$(quote "$mediafilesegmenter") -start-segments-with-iframe -t 6"
if [[ $do_stream = true ]]; then
    echo
    if [[ $executeCommands = true ]]; then mkdir -p "$output"; fi
    for (( i=0; i<dataLength; i++ )); do
        width=${widths[$i]}
        height=${heights[$i]}
        if [[ $executeCommands = true ]]; then rm "$output"/"${namePrefix}${width}x${height}"/*; fi
        if [[ $executeCommands = true ]]; then mkdir "$output"/"${namePrefix}${width}x${height}"; fi

        command=$base
        if [[ $do_single = true ]]; then
            command="$command -s"
        fi
		if [[ "$vcodec" = "libx265" ]]; then
            command="$command -r"
		fi

        outputName=${videoOut}/${namePrefix}${width}x${height}
        command="$command -f $(quote "$output/${namePrefix}${width}x${height}") $(quote "${outputName}.mp4")"
        run "$command"
    done
fi

if [[ $aspectMode = $AR_STEREO ]]; then
    limit2K_val=1440*1440
else
    limit2K_val=2048*1024
fi

if [[ $do_stream = true ]]; then
    commandBase="$(quote "$variantplaylistcreator") -o "

    limit2K=false
    command="$commandBase$(quote "${output}/${namePrefix}variant.m3u8")"
    for (( i=0; i<dataLength; i++ )); do
        width=${widths[$i]}
        height=${heights[$i]}
        command="$command $(quote "${namePrefix}${width}x${height}/prog_index.m3u8") $(quote "$videoOut/${namePrefix}${width}x${height}.plist")"
		command="$command -iframe-url $(quote "${namePrefix}${width}x${height}/iframe_index.m3u8")"
        if [ "$do_2k" = true ] && (( width*height > limit2K_val )); then limit2K=true; fi
    done
    echo
    run "$command"

    if [[ $limit2K = true ]]; then
        command="$commandBase$(quote "${output}/${namePrefix}variant2K.m3u8")"
        for (( i=0; i<dataLength; i++ )); do
            width=${widths[$i]}
	        height=${heights[$i]}
            if (( width*height <= limit2K_val )); then
                command="$command $(quote "${namePrefix}${width}x${height}/prog_index.m3u8") $(quote "$videoOut/${namePrefix}${width}x${height}.plist")"
                command="$command -iframe-url $(quote "${namePrefix}${width}x${height}/iframe_index.m3u8")"
            fi
        done
        run "$command"
    fi

    # mediafilesegmenter leaves a plist beside each video. Any others in the folder aren't this script's to delete.
    if [[ $do_keep = false && $executeCommands = true ]]; then
        for (( i=0; i<dataLength; i++ )); do
            rm -f "${videoOut}/${namePrefix}${widths[$i]}x${heights[$i]}.plist"
        done
    fi
fi

exit $status

#https://developers.google.com/media/vp9/settings/vod/#multi-resolution_encoding
#http://wiki.webmproject.org/adaptive-streaming/instructions-to-playback-adaptive-webm-using-dash
#https://trac.ffmpeg.org/wiki/Encode/VP9

# -deadline For legacy reasons, the option is also accessible with -quality in ffmpeg.
# good is the default and recommended for most applications.
# best is recommended if you have lots of time and want the best compression efficiency.
# realtime is recommended for live / fast encoding.

# -cpu-used sets how efficient the compression will be. For legacy reasons, the option is also accessible with -speed in ffmpeg.
# When the deadline/quality parameter is good or best, values for -cpu-used can be set between 0 and 5. The default is 0.
# Using 1 or 2 will increase encoding speed at the expense of having some impact on quality and rate control accuracy.
# 4 or 5 will turn off rate distortion optimization, having even more of an impact on quality.
# For two-pass encoding, it is recommended to set a higher speed for the first pass (e.g., 4), and a lower one for the second pass (e.g. 1).

# ffmpeg -i video.mp4 -i audio.mp4 -acodec copy -vcodec copy -map 0:v -map 1:a out.mp4
