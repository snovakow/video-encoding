#!/bin/bash
source ${BASH_SOURCE%/*}/lib.sh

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
    echo "   -thumbs    Generate thumbs, in thumbs directory, for seeking."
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
    echo "              Video or thumbs output directory (default: current directory)."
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
    echo "              Bitrate, multiple of width x height."
    echo "              Not relevant for crf encoding, unless VP9 encoding, or as a baseline for default bufsize or maxrate."
    echo "              With VP9 CRF encoding, it sets the max rate, '0' sets no max rate."
    echo "              Default: 2.22 (1000/450)"
    echo "   -bs | --bufsize <number>"
    echo "              Buffer size, multiple of width x height."
    echo "              Not relevant for VP9 CRF encoding."
    echo "              Use 'x' to not set a bufsize."
    echo "              Recommended: 1-2s"
    echo "              Default: 2s (With default bitrate, 1000/225=4.44)"
    echo "   -bx | --maxrate <number>"
    echo "              Maximum bitrate, multiple of width x height."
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
    echo "              Frame rate."
    echo "   -time <number>"
    echo "              Encode time in seconds."
    echo
    exit 1
}

ffmpeg="ffmpeg"
ffprobe="ffprobe"
mediafilesegmenter="mediafilesegmenter"
variantplaylistcreator="variantplaylistcreator"

do_encode=false
executeCommands=true
do_thumbs=false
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
        -thumbs) do_thumbs=true; ;;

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

if [[ $do_encode = false && $do_stream = false && $do_thumbs = false ]]; then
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
                echo "bitrate = W x H x ${amount} (default, ${crfNote})"
            else
                echo "bitrate = W x H x ${amount} (default)"
            fi
        fi
    else
        lib_div_parse float_bitrateScale $bitrateScale num den
        if((den==1)); then amount=$num; else amount="scale, scale = ${bitrateScale} = ${float_bitrateScale}"; fi
        if [[ $crfEn = true ]]; then
            echo "bitrate = W x H x ${amount} (${crfNote})"
        else
            echo "bitrate = W x H x "$amount
        fi
    fi
    if [[ $bufsizeScale != "x" ]]; then
        if [[ -z $maxrateScale ]]; then
            maxrateScale=3*${bitrateScale}/2
            echo "maxrate = W x H x scale, scale = ${maxrateScale} = "$(mul 1.5 $float_bitrateScale)" (default)"
        else
            lib_div_parse float_maxrateScale $maxrateScale num den
            if((den==1)); then amount=$num; else amount="scale, scale = ${maxrateScale} = ${float_maxrateScale}"; fi
            echo "maxrate = W x H x "$amount
        fi
    fi
    if [[ -z $bufsizeScale ]]; then
        bufsizeScale=2*${bitrateScale}
        echo "bufsize = W x H x scale, scale = ${bufsizeScale} = "$(mul 2 $float_bitrateScale)" (default)"
    else
        if [[ $bufsizeScale = "x" ]]; then
            bufsizeDo=false
            echo "maxrate and bufsize not set"
        else
            lib_div_parse float_bufsizeScale $bufsizeScale num den
            if((den==1)); then amount=$num; else amount="scale, scale = ${bufsizeScale} = ${float_bufsizeScale}"; fi
            echo "bufsize = W x H x "$amount
        fi
    fi
fi

echo "Generate thumbs = "$do_thumbs

if [[ $do_encode = true || $do_thumbs = true || $do_stream = true ]]; then
    if [[ -z $video ]]; then
        echo
        echo "No video input."
        display_help
    fi

    echo "video = "$video
    if [[ $do_encode = true || $do_stream = true ]]; then
        echo "video output location = "$videoOut
    fi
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

    fi
    if [[ $do_encode = true || $do_thumbs = true ]]; then
        if [[ ! -z $time ]]; then
            echo "duration = "$time"s"
            time="-t ${time} "
        fi
    fi
    if [[ $do_thumbs = true ]]; then
        echo "thumbs output location = $videoOut/thumbs"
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

declare -a levelsAll
levelLength=${#levels[@]}

LEVEL_W=0
LEVEL_H=1
LEVEL_BLOCKS_PER_FRAME=2
LEVEL_RATE_LIMIT=3
LEVEL_RATE=4
LEVEL_MAX=5
LEVEL_BUF=6

function findLevelForRes { # width, height
    local width=$1
    local height=$2

    local found=false
    local leveli
    for (( i=levelLength-1; i>=0; i-- )); do
        level=(${levelsAll[i]})
        if (( ${level[$LEVEL_W]}<=width && ${level[$LEVEL_H]}<=height )); then
            found=true
            leveli=${levels[i+1]}
            break
        fi
    done
    if [[ $found = false ]]; then
        leveli=${levels[levelLength]}
    fi
    echo $leveli
}

function findLevel { # rate, opt_maxLevel
    local rate=$1
    local maxLevel
    if [ $# -ge 2 ]; then
        maxLevel=$2
    else
        maxLevel=$levelLength
    fi

    local found=false
    local leveli
    for (( i=maxLevel-1; i>=0; i-- )); do
        level=(${levelsAll[i]})
        if (( ${level[$LEVEL_RATE]}<rate )); then
            found=true
            leveli=${levels[i+1]}
            break
        fi
    done
    if [[ $found = false ]]; then
        leveli=${levels[maxLevel]}
    fi
    echo $leveli
}

function calcBlocks { # level, fpsn, fpsd
	local speed=${speeds[$1]}
	local blocksPerFrame=$(div $(mul $speed $3) $2)
    echo $(min $blocksPerFrame ${sizes[$1]})
}

function findAspectRes { # result_input_dimIn, input_dimOut, armul, ardiv
    eval local dimIn="\$$1"
    local dimOut
	for (( dimIn=$(floor $dimIn); dimIn>=0; dimIn-- )); do
        dimOut=$(div $(mul $dimIn $3) $4)
		if [ "$dimOut" = $(floor $dimOut) ]; then break; fi
	done
    local _dimIn=$1
    eval $_dimIn="'$dimIn'"
    local _dimOut=$2
    eval $_dimOut="'$dimOut'"
}
function calc { # blocksPerFrame, fpsn, fpsd, arn, ard, x16, rateLimit, resLimit
    local blocksPerFrame=$1
    local fpsn=$2
    local fpsd=$3
    local arn=$4
    local ard=$5
    local x16=$6
    local rateLimit=$7
    local resLimit=$8
    local have_resLimit=false
    if [ $# -ge 8 ]; then have_resLimit=true; fi

 	local w
    local h
    local ar=$(div $arn $ard)

    if [[ $have_resLimit = true ]]; then
        if [[ $x16 = true ]]; then
            resLimit=$((resLimit/16))
        else
            resLimit=$((resLimit/2))
        fi
    fi
	if (( arn<=ard )); then
        w=$(sqrt $(mul $blocksPerFrame $ar))
        if [[ $x16 = false ]]; then w=$(mul $w 8); fi
        findAspectRes w h $ard $arn
        if [[ $have_resLimit = true ]]; then
        	if (( h>resLimit )); then
                w=$(div $(mul $resLimit $arn) $ard)
                findAspectRes w h $ard $arn
            fi
        fi
	else
        h=$(sqrt $(div $blocksPerFrame $ar))
        if [[ $x16 = false ]]; then h=$(mul $h 8); fi
        findAspectRes h w $arn $ard
        if [[ $have_resLimit = true ]]; then
        	if (( w>resLimit )); then
                h=$(div $(mul $resLimit $ard) $arn)
                findAspectRes h w $arn $ard
            fi
        fi
	fi

    if [[ $x16 = true ]]; then
		w=$((w*16))
		h=$((h*16))
    else
		w=$((w*2))
		h=$((h*2))
    fi

    local res_rate=$((w*h*fpsn))
	local rate=$((res_rate*$bitrateScale/fpsd/30))
 	rate=$(min $rate $rateLimit)

    declare -a result
    result[$LEVEL_W]=$w
    result[$LEVEL_H]=$h
    result[$LEVEL_BLOCKS_PER_FRAME]=$blocksPerFrame
    result[$LEVEL_RATE_LIMIT]=$rateLimit
    result[$LEVEL_RATE]=$rate
    if [[ $bufsizeDo = true ]]; then
        local max=$((res_rate*$maxrateScale/fpsd/30))
        local buf=$((res_rate*$bufsizeScale/fpsd/30))
        max=$(min $max $rateLimit)
        buf=$(min $buf $rateLimit)
        result[$LEVEL_MAX]=$max
        result[$LEVEL_BUF]=$buf
    fi
    echo ${result[@]}
}

if [[ -z $resolutions ]]; then 
    if [[ $aspectMode = $AR_STEREO ]]; then
        if [[ $do_stream = true ]]; then resolutions=$resolutions_stereo; else resolutions=$resolutions_stereo2; fi
    else
        if [[ $do_stream = true ]]; then resolutions=$resolutions_mono; else resolutions=$resolutions_mono2; fi
    fi

    if [[ $do_full = true ]]; then
        resolutions="${resolutions} c"
    fi

fi

declare -a widths=($resolutions)
declare -a heights
dataLength=${#widths[@]}

if [[ $do_encode = true ]]; then
    if [[ -z $frameRateVal ]]; then 
        frameRateVal=$("$ffprobe" -v error -select_streams v:0 -show_entries stream=avg_frame_rate -of default=noprint_wrappers=1:nokey=1 "$video")
    fi
    lib_div_parse float_fps $frameRateVal fps_num fps_den
fi

in_width=0
in_height=0
if [[ $do_encode = true || $do_stream = true ]]; then
    in_width=$("$ffprobe" -v error -of default=noprint_wrappers=1:nokey=1 -select_streams v:0 -show_entries stream=width "$video")
    in_height=$("$ffprobe" -v error -of default=noprint_wrappers=1:nokey=1 -select_streams v:0 -show_entries stream=height "$video")

	if [[ $aspectMode = $AR_CONVERT ]]; then
		in_height=$[in_height/2]
	fi

	prevWidth=0
	prevHeight=0
	for (( i=0; i<dataLength; i++ )); do
		width=${widths[$i]}
		
		if [[ $width = "c" || $width = "copy" ]]; then
			if (( in_width > prevWidth && in_height >= prevHeight )) || (( in_width >= prevWidth && in_height > prevHeight )); then
				width=$in_width
				widths[$i]=$width
				heights[$i]=$in_height
			else
				dataLength=$((i+1))
				break
			fi
			prevHeight=$in_height
		else 
			if [[ $width = "o" || $width = "original" ]]; then 
				if (( in_width > prevWidth )); then
					width=$in_width
					widths[$i]=$width
				else
					dataLength=$((i+1))
					break
				fi
				widths[$i]=$in_width
			fi

			if [[ $aspectMode = $AR_SAME ]]; then
				if (( in_width < width )); then
					widths[$i]=$in_width
					heights[$i]=$[in_width*in_height/in_width/2*2]
					dataLength=$((i+1))
					break
				fi

				height=$[width*in_height/in_width/2*2]
				heights[$i]=$height
				prevHeight=$height
				continue
			fi

			if [[ $aspectMode = $AR_STEREO ]]; then
				height=$width
			else
				height=$[width/2]
			fi

			height=$(min $height $in_height)

			if [[ $aspectMode = $AR_STEREO ]]; then
				height=$[height/16*16] # Height multiples of 16 avoids Android issues with stereo videos
				#height=$[height/2*2]
			else
				height=$[height/2*2]
			fi

			heights[$i]=$height

			if (( in_width < width )); then
				widths[$i]=$in_width
				if [[ $aspectMode = $AR_STEREO ]]; then
					max_height=$in_width
					max_height=$[max_height/16*16]
				else
					max_height=$[in_width/2]
					max_height=$[max_height/2*2]
				fi

				if (( max_height < height )); then
					heights[$i]=$max_height
				fi
				dataLength=$((i+1))
				break
			fi
			prevHeight=$height

		fi
		prevWidth=$width

	done

	#     if [[ $aspectMode = $AR_STEREO ]]; then
	#         in_width=$[in_width/16*16] # Multiples of 16 should produce better encodes, and avoids Android issues with stereo videos
	#     else
	#         in_width=$[in_width/2/2*2*2] # Make sure 2:1 height results
	#     fi
fi

if [[ $do_encode = true ]]; then
    # blocksPerFrame=$(calcBlocks 15 $fps_num $fps_den)
    # result=($(calc $blocksPerFrame $fps_num $fps_den 4096 2048 true $((${rates[15]}*1000)) 3200))
    # w=${result[0]}
    # h=${result[1]}
    # echo $w
    # echo $h
    # echo ${result[2]}
    # echo ${result[3]}
    # echo ${result[4]}
    # echo ${result[5]}
    # echo ${result[6]}
    # echo "---"

    if [[ $aspectMode = $AR_SAME ]]; then
		for (( i=0; i<levelLength; i++ )); do
			blocksPerFrame=$(calcBlocks $i $fps_num $fps_den)
			rateLimit=$((${rates[i]}*1000))
			levelsAll[i]=$(calc $blocksPerFrame $fps_num $fps_den $in_width $in_height false $rateLimit)
		done
	fi

    # for (( i=0; i<levelLength; i++ )); do
	# 	level=(${levelsAll[i]})
    #     echo level=${levels[i]}
    #     echo w=${level[$LEVEL_W]}
    #     echo h=${level[$LEVEL_H]}
    #     echo blocksPerFrame=${level[$LEVEL_BLOCKS_PER_FRAME]}
    #     echo rateLimit=${level[$LEVEL_RATE_LIMIT]}
    #     echo rate=${level[$LEVEL_RATE]}
    #     echo max=${level[$LEVEL_MAX]}
    #     echo buf=${level[$LEVEL_BUF]}
    #     echo "---"
	# done

	# echo $(findLevel 16000000 17)

    # limits=(9 11 15 17);
    # limitLabels=("1K" "2K" "4K" "8K");

    echo
    if [[ $executeCommands = true ]]; then mkdir -p "$videoOut"; fi
	codecProfile="high"
	if [[ "$vcodec" = "libx265" ]]; then
		codecProfile="main"
	elif [[ "$vcodec" = "libvpx-vp9" ]]; then
		codecProfile="0" # For HDR, a profile or 2 or 3 is required.
	fi
    # Codec parameters are split at colons and have quotes of their own, so a path in them has both escaped
    paramPath=$(echo "$videoOut" | sed "s/[':]/\\\\&/g")

    # x264 scales one first pass to every size, so they all share a log. It's named here because the log
    # FFmpeg would name has a number in it, which isn't the same in the second pass for any size but the first.
    passParam="-x264-params stats=\"${paramPath}/x264_2pass.log\":pass="

    command="\"${ffmpeg}\" -i \"${video}\""
    command264_1=$command
    command264_2=$command
    commandVP9=""
    for (( i=0; i<dataLength; i++ )); do
        width=${widths[$i]}
        height=${heights[$i]}
        level="6.0"
        if [[ $aspectMode = $AR_STEREO ]]; then
            if (( width <= 586 )); then
                level="3.0";
            elif (( width <= 960 )); then
                level="3.1";
            elif (( width <= 1448 )); then
                level="4.0";
            elif (( width <= 2242 )); then
                level="5.0";
            elif (( width <= 2896 )); then
                level="5.1";
            elif (( width <= 3072 )); then
                level="5.2";
            fi
        elif [[ $aspectMode = $AR_SAME ]]; then
	        level=$(findLevelForRes $width $height)
		else
            if (( width <= 828 )); then
                level="3.0";
            elif (( width <= 1356 )); then
                level="3.1";
            elif (( width <= 2048 )); then
                level="4.0";
            elif (( width <= 3172 )); then
                level="5.0";
            elif (( width <= 4096 )); then
                level="5.1";
            elif (( width <= 4344 )); then
                level="5.2";
            fi
        fi

        bitrateAudio=128
        if (( width*height <= 1920*960 )); then bitrateAudio=96; fi
        if (( width*height <= 960*480 )); then bitrateAudio=64; fi

        forceKeyFrames=""
        if [[ $do_stream = true || $do_keyRate = true ]]; then
            forceKeyFrames="-force_key_frames 'expr:gte(t,n_forced*${keyRate})' "
        fi

        filter="${cropFilter}scale=${width}:${height}:flags=lanczos,setsar=1/1"
        filter="-filter:v \"${filter}\""

        res_rate=$[$width*$height]

        if [[ "$vcodec" = "libvpx-vp9" ]]; then
            # VP9 takes two passes for a crf as well as for a bitrate, as libvpx only has all its means to quality in two.
            # These are Google's settings for video on demand: a first pass for each size, at speed 4, then a second at 1,
            # or at 2 from 720 lines up, at least half the bitrate throughout, and a keyframe every 240 frames at most.
            # The level is H.264's and VP9 has its own, so libvpx is left to work that out.
            bitrate=$[$res_rate*$bitrateScale]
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
            command="\"${ffmpeg}\" -i \"${video}\" -y ${time}${frameRate}${forceKeyFrames}${filter} -pix_fmt yuv420p"
            command="$command -c:v ${vcodec} -profile:v ${codecProfile} ${rateParam} -g 240"
            command="$command -passlogfile \"${videoOut}/vp9_2pass_${width}x${height}\" -pass"
            if [[ ! -z $commandVP9 ]]; then commandVP9="$commandVP9 && "; fi
            commandVP9="${commandVP9}$command 1 -cpu-used 4 -an -f webm -hide_banner /dev/null && $command 2 -cpu-used ${speed}"
            commandVP9="$commandVP9 -c:a ${acodec} -b:a ${bitrateAudio}k -hide_banner \"${videoOut}/${namePrefix}${width}x${height}.webm\""
            continue
        fi

        codecParam="-profile:v ${codecProfile} -level ${level}"
        levelStr=" level=${level}"
        if [[ "$vcodec" = "libx265" ]]; then
            # H.265 has levels of its own, which x265 works out from the size, the frame rate and the limits it's given.
            # Apple's players only take H.265 with this tag, and it has a first pass for each size.
            codecParam="-profile:v ${codecProfile} -tag:v hvc1"
            levelStr=""
            passParam="-x265-params stats=\"${paramPath}/x265_2pass_${width}x${height}\":pass="
        fi

        # FFmpeg takes these in bits per second for both codecs, where x265's own parameters are in kilobits
        rateStr=""
        rateParam=""
        if [ $bufsizeDo = true ]; then
            maxrate=$[$res_rate*$maxrateScale]
            bufsize=$[$res_rate*$bufsizeScale]
            rateParam="-maxrate ${maxrate} -bufsize ${bufsize} "
            rateStr="maxrate=${maxrate} bufsize=${bufsize} "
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
            bitrate=$[$res_rate*$bitrateScale]
            echo $width "x" $height": bitrate=$bitrate ${rateStr}audio=${bitrateAudio}k${levelStr}"
            command="-y ${time}${frameRate}${tuneFlag}${presetFlag}-movflags faststart ${forceKeyFrames}${filter}"
            command="$command -pix_fmt yuv420p -c:v ${vcodec} ${codecParam} -b:v ${bitrate}"
            if [[ "$vcodec" = "libx265" ]] || (( i == (dataLength-1)/2 )); then
              command264_1="$command264_1 $command -an -f mp4 ${rateParam}1 -hide_banner /dev/null"
            fi
            command264_2="$command264_2 $command -c:a ${acodec} -b:a ${bitrateAudio}k ${rateParam}2 -hide_banner \"${videoOut}/${namePrefix}${width}x${height}.mp4\""
        else
            echo $width "x" $height": ${rateStr}audio=${bitrateAudio}k${levelStr}"
            command="$command -y ${time}${frameRate}${tuneFlag}${presetFlag}-movflags faststart"
            command="$command ${forceKeyFrames}${rateParam}${codecParam}"
            command="$command ${filter} -c:a ${acodec} -b:a ${bitrateAudio}k -pix_fmt yuv420p -c:v ${vcodec} -crf $crf -hide_banner"
            command="$command \"${videoOut}/${namePrefix}${width}x${height}.mp4\""
        fi
    done

    echo
    if [[ "$vcodec" = "libvpx-vp9" ]]; then
        command=$commandVP9
    elif [ $crfEn = false ]; then
        command="$command264_1 && $command264_2"
    fi
    echo $command
    if [[ $executeCommands = true ]]; then echo; eval $command; fi

    if [[ $do_keep = false && ( $crfEn = false || "$vcodec" = "libvpx-vp9" ) ]]; then
        if [[ $executeCommands = true ]]; then 
			if [[ "$vcodec" = "libx265" ]]; then
				rm "${videoOut}"/x265_2pass_*x*;
			elif [[ "$vcodec" = "libvpx-vp9" ]]; then
				rm "${videoOut}"/vp9_2pass_*x*.log
			else
				rm -f "${videoOut}"/x264_2pass.log "${videoOut}"/x264_2pass.log.mbtree
			fi
		fi
    fi

fi

if [[ $do_thumbs = true ]]; then
    cropFilterThumb=""
    if [[ $aspectMode = $AR_CONVERT || $aspectMode = $AR_STEREO ]]; then
        cropFilterThumb="crop=h=in_h/2:y=0,";
    fi
    
    echo
    if [[ $executeCommands = true ]]; then mkdir -p "$videoOut"/thumbs; fi
    if [[ $executeCommands = true ]]; then rm "$videoOut"/thumbs/*; fi
    command="\"${ffmpeg}\" ${time}-ss 2.5 -i \"${video}\" -vf '${cropFilterThumb}fps=1/5,scale=144:72:flags=lanczos,unsharp' -hide_banner \"$videoOut/thumbs/thumb_%05d.jpg\""
    echo $command
    if [[ $executeCommands = true ]]; then echo; eval $command; fi
fi

base="\"${mediafilesegmenter}\" -start-segments-with-iframe -t 6"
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
        command="$command -f \"$output/${namePrefix}${width}x${height}\" \"${outputName}.mp4\""
        echo $command
        if [[ $executeCommands = true ]]; then echo; eval $command; fi
    done
fi

if [[ $aspectMode = $AR_STEREO ]]; then
    limit2K_val=1440*1440
else
    limit2K_val=2048*1024
fi

if [[ $do_stream = true ]]; then
    commandBase="\"${variantplaylistcreator}\" -o "

    limit2K=false
    command="$commandBase\"${output}/${namePrefix}variant.m3u8\""
    for (( i=0; i<dataLength; i++ )); do
        width=${widths[$i]}
        height=${heights[$i]}
        command="$command \"${namePrefix}${width}x${height}/prog_index.m3u8\" \"$videoOut/${namePrefix}${width}x${height}.plist\""
		command="$command -iframe-url \"${namePrefix}${width}x${height}/iframe_index.m3u8\""
        if [ "$do_2k" = true ] && (( width*height > limit2K_val )); then limit2K=true; fi
    done
    echo
    echo $command
    if [[ $executeCommands = true ]]; then echo; eval $command; fi

    if [[ $limit2K = true ]]; then
        command="$commandBase\"${output}/${namePrefix}variant2K.m3u8\""
        for (( i=0; i<dataLength; i++ )); do
            width=${widths[$i]}
	        height=${heights[$i]}
            if (( width*height <= limit2K_val )); then
                command="$command \"${namePrefix}${width}x${height}/prog_index.m3u8\" \"$videoOut/${namePrefix}${width}x${height}.plist\""
                command="$command -iframe-url \"${namePrefix}${width}x${height}/iframe_index.m3u8\""
            fi
        done
        echo $command
        if [[ $executeCommands = true ]]; then echo; eval $command; fi
    fi

    if [[ $do_keep = false ]]; then
        if [[ $executeCommands = true ]]; then rm "${videoOut}"/*.plist; fi
    fi
fi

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
