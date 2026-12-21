#!/bin/sh
# Loudness-matches every new track in assets/music/<slot>/ (mp3 / wav / flac / m4a / ogg) to -14 LUFS as
# .ogg, deletes the original, and reimports. Already-done files carry the tag TBM_NORM and are skipped.
# Usage: sh tools/music.sh
cd "$(dirname "$0")/.." || exit 1
G="${GODOT:-/c/Users/adive/Downloads/Godot_v4.7-stable_win64.exe/Godot_v4.7-stable_win64_console.exe}"
n=0
for f in assets/music/*/*; do
	case "$f" in *.import|*.gitkeep) continue ;; esac
	ext=$(echo "${f##*.}" | tr 'A-Z' 'a-z')
	case "$ext" in mp3|wav|flac|m4a|aac|ogg) ;; *) continue ;; esac
	if [ "$ext" = ogg ] && ffprobe -v error -show_entries stream_tags=TBM_NORM -of csv=p=0 "$f" 2>/dev/null | grep -q 1; then
		continue
	fi
	dir=$(dirname "$f")
	base=$(basename "$f" ".${f##*.}" | tr 'A-Z ' 'a-z_' | tr -cd 'a-z0-9_-')
	out="$dir/$base.ogg"
	tmp="$dir/.$base.tmp.ogg"
	if ffmpeg -v error -y -i "$f" -vn -af "loudnorm=I=-14:TP=-1.5:LRA=11" -ar 44100 -c:a libvorbis -q:a 5 \
			-metadata TBM_NORM=1 "$tmp"; then
		rm -f "$f" "$f.import"
		mv "$tmp" "$out"
		echo "ok   $out"
		n=$((n + 1))
	else
		rm -f "$tmp"
		echo "FAIL $f"
	fi
done
echo "$n track(s) converted"
"$G" --headless --path . --import > /dev/null 2>&1
for s in menu select loadout settings career results match final calm; do
	echo "$s: $(ls assets/music/$s 2>/dev/null | grep -v '\.import$' | tr '\n' ' ')"
done
