#!/bin/bash
# Preview sheets for the Counterfire map thumbnails. No text is baked into any asset.
set -e
cd "$(dirname "$0")/../../art/cfthumb"
MAPS="test district valley citadel grand"

rm -rf /tmp/cfth && mkdir -p /tmp/cfth
for m in $MAPS; do
  # thumb with its mark in the bottom right corner, 12 px inset
  convert "map_${m}_480x270.png" \( "marks/mark_${m}_96.png" -resize 64x64 \) \
    -gravity southeast -geometry +12+12 -composite "/tmp/cfth/with_${m}.png"
  convert "/tmp/cfth/with_${m}.png" map_locked_480x270.png -composite "/tmp/cfth/locked_${m}.png"
done

montage /tmp/cfth/with_*.png -tile 2x -geometry +8+8 -background '#EEF1F4' preview_thumbs_light.png
montage /tmp/cfth/with_*.png -tile 2x -geometry +8+8 -background '#14160F' preview_thumbs_dark.png
montage /tmp/cfth/locked_*.png -tile 2x -geometry +8+8 -background '#0c0e0d' preview_locked.png
montage marks/mark_*.png -tile 5x1 -geometry +10+10 -background '#14160F' preview_marks_dark.png
montage marks/mark_*.png -tile 5x1 -geometry +10+10 -background '#EEF1F4' preview_marks_light.png
# marks at 48 px, to prove they still read small
mkdir -p /tmp/cfth/s && for m in $MAPS; do convert "marks/mark_${m}_96.png" -resize 48x48 "/tmp/cfth/s/${m}.png"; done
montage /tmp/cfth/s/*.png -tile 5x1 -geometry +6+6 -background '#14160F' -label '%f' preview_marks_48.png
rm -rf /tmp/cfth
ls -la preview_*.png
