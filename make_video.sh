#!/bin/bash
# Build video.mp4 for the Astral Age Sprint entry.
# 8 AI-generated stills (frames/shot1..8.webp, made with the image model
# from the prompts in frames/PROMPTS.md) become 8 slow-zoom shots joined
# by 1-second crossfades, over an original synth-pad soundtrack
# (layered sine tones, no borrowed music). Output: 1080x1920, ~53 s,
# H.264 + AAC. Then keyframes.jpg is made with the exact commands from
# the competition's RULES.txt.
set -euo pipefail
cd "$(dirname "$0")"

SHOTS="shot1-cliff shot2-valley shot3-tree shot4-portal shot5-city shot6-ribbons shot7-whale shot8-dawn"
SEG=7.5
XFADE=1
FPS=30

# 1) One segment per still: slow zoom (alternate in / out), 30 fps.
i=0
for s in $SHOTS; do
  i=$((i + 1))
  if [ $((i % 2)) -eq 1 ]; then
    Z="min(zoom+0.00045,1.15)"
  else
    Z="if(eq(on\,1)\,1.15\,max(zoom-0.00045\,1.0))"
  fi
  ffmpeg -v error -y -loop 1 -i "frames/$s.webp" \
    -vf "scale=2160:3840,zoompan=z='$Z':d=225:s=1080x1920:fps=$FPS,format=yuv420p" \
    -t "$SEG" -c:v libx264 -preset medium -crf 20 "seg$i.mp4"
done

# 2) Crossfade the 8 segments into one video (53 s total).
DUR=$(python3 -c "print(8*$SEG - 7*$XFADE)")
FILTER=""
PREV="[0:v]"
OFF=$(python3 -c "print($SEG - $XFADE)")
for i in 2 3 4 5 6 7 8; do
  FILTER="$FILTER$PREV[$((i-1)):v]xfade=transition=fade:duration=$XFADE:offset=$OFF[x$i];"
  PREV="[x$i]"
  OFF=$(python3 -c "print($OFF + $SEG - $XFADE)")
done
ffmpeg -v error -y $(for i in 1 2 3 4 5 6 7 8; do echo -n "-i seg$i.mp4 "; done) \
  -filter_complex "$FILTER" -map "[x8]" -c:v libx264 -preset medium -crf 20 \
  -t "$DUR" video-nomusic.mp4

# 3) Original soundtrack: a slow dreamy synth pad (A minor add9 chord:
# A2, C3, E3, B3) with tremolo and echo, faded in and out. No samples,
# no borrowed music: pure sine tones shaped by ffmpeg filters.
ffmpeg -v error -y -f lavfi -i "sine=frequency=110:duration=$DUR" \
  -f lavfi -i "sine=frequency=130.81:duration=$DUR" \
  -f lavfi -i "sine=frequency=164.81:duration=$DUR" \
  -f lavfi -i "sine=frequency=246.94:duration=$DUR" \
  -f lavfi -i "sine=frequency=440:duration=$DUR" \
  -filter_complex "[0]volume=0.30,tremolo=f=0.10:d=0.5[a];[1]volume=0.22,tremolo=f=0.13:d=0.5[b];[2]volume=0.22,tremolo=f=0.10:d=0.5[c];[3]volume=0.16,tremolo=f=0.20:d=0.5[d];[4]volume=0.05,tremolo=f=0.25:d=0.5[e];[a][b][c][d][e]amix=inputs=5:normalize=0,aecho=0.8:0.7:60|90:0.25|0.18,afade=t=in:st=0:d=3,afade=t=out:st=$(python3 -c "print($DUR-3)"):d=3,volume=0.9" \
  -t "$DUR" -c:a aac -b:a 128k pad.m4a

# 4) Mux picture + sound.
ffmpeg -v error -y -i video-nomusic.mp4 -i pad.m4a \
  -c:v copy -c:a aac -b:a 128k -movflags +faststart video.mp4

# 5) keyframes.jpg with the exact commands from RULES.txt.
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 video.mp4)
for i in 0 1 2 3 4 5 6 7; do
  T=$(awk -v i=$i -v d="$D" 'BEGIN { printf "%.3f", (i + 0.5) * d / 8 }')
  ffmpeg -v error -y -ss "$T" -i video.mp4 -frames:v 1 \
    -vf "scale=248:441:force_original_aspect_ratio=decrease,pad=248:441:(ow-iw)/2:(oh-ih)/2:black" still-$i.png
done
ffmpeg -v error -y -i still-%d.png -vf "tile=4x2:padding=4:color=black" -frames:v 1 -q:v 3 keyframes.jpg
rm -f still-*.png seg*.mp4 video-nomusic.mp4 pad.m4a

ffprobe -v error -show_entries format=duration,size -show_entries stream=codec_type,codec_name,width,height -of default=noprint_wrappers=1 video.mp4
ls -la video.mp4 keyframes.jpg
