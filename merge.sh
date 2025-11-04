#!/usr/bin/env bash
# merge.sh
# Professional, safe, parallel mp4+mp3 merger
# - Scans recursively for .mp4 files and pairs with same-name .mp3
# - Verifies duration similarity before merging
# - Creates <original>_merged.mp4 and removes originals only after successful verification
# - Supports --dry-run and --base-dir options
# - Parallelized using nproc
set -euo pipefail
IFS=$'\n\t'

print_usage() {
  cat <<'USAGE'
Usage: merge.sh [--base-dir PATH] [--dry-run] [--help]

Options:
  --base-dir PATH   Directory to scan (default: current working directory)
  --dry-run         Show what would be done, do not perform merges or deletions
  --help            Show this help message
USAGE
}

BASE_DIR="$(pwd)"
DRY_RUN=0
THREADS=$(nproc 2>/dev/null || echo 1)
LOG_FILE="merge_progress.log"

# parse args
while [[ $# -gt 0 ]]; do
  case "$1" in
    --base-dir) BASE_DIR="$2"; shift 2;;
    --dry-run) DRY_RUN=1; shift;;
    -h|--help) print_usage; exit 0;;
    *) echo "Unknown argument: $1"; print_usage; exit 2;;
  esac
done

# checks
command -v ffmpeg >/dev/null 2>&1 || { echo "ffmpeg not found in PATH"; exit 1; }
command -v ffprobe >/dev/null 2>&1 || { echo "ffprobe not found in PATH"; exit 1; }

LOG_PATH="$BASE_DIR/$LOG_FILE"
touch "$LOG_PATH"

append_log() {
    local line="$1"
    if command -v flock >/dev/null 2>&1; then
        ( flock -x 200 printf '%s\n' "$line" >&200 ) 200>>"$LOG_PATH"
    else
        printf '%s\n' "$line" >> "$LOG_PATH"
    fi
}

get_duration() {
  ffprobe -v error -show_entries format=duration -of csv=p=0 "$1" 2>/dev/null || echo ""
}

mapfile -t mp4_files < <(find "$BASE_DIR" -type f -iname '*.mp4' -print)
total=${#mp4_files[@]}
if [ "$total" -eq 0 ]; then
  echo "No .mp4 files found under $BASE_DIR"
  exit 0
fi

ok_pairs=()
missing_audio=()
dur_mismatch=()

for mp4 in "${mp4_files[@]}"; do
  base="$(basename "$mp4" .mp4)"
  dir="$(dirname "$mp4")"
  mp3="$dir/$base.mp3"

  if [ ! -f "$mp3" ]; then
    missing_audio+=("$mp4")
    continue
  fi

  dur_mp4=$(get_duration "$mp4")
  dur_mp3=$(get_duration "$mp3")

  if [ -z "$dur_mp4" ] || [ -z "$dur_mp3" ]; then
    dur_mismatch+=("$mp4|$mp3|unreadable")
    continue
  fi

  diff=$(awk -v a="$dur_mp4" -v b="$dur_mp3" 'BEGIN{d=a-b; if(d<0)d=-d; printf("%.3f",d)}')
  if (( $(awk "BEGIN{print ($diff>0.5)?1:0}") )); then
    dur_mismatch+=("$mp4|$mp3|$diff")
  else
    ok_pairs+=("$mp4|$mp3")
  fi
done

# summary
cat <<SUMMARY
Scan: $BASE_DIR
Total .mp4 found        : $total
Ready to merge (ok)     : ${#ok_pairs[@]}
Duration mismatches     : ${#dur_mismatch[@]}
Missing audio (.mp3)    : ${#missing_audio[@]}
Log file                : $LOG_PATH
SUMMARY

if [ "$DRY_RUN" -eq 1 ]; then
  echo "[DRY-RUN] Listing up to 20 ready pairs:"
  for i in "${!ok_pairs[@]}"; do
    [ $i -ge 20 ] && break
    IFS='|' read -r mp4 mp3 <<< "${ok_pairs[$i]}"
    echo " -> $mp4 + $mp3 -> ${mp4%.mp4}_merged.mp4"
  done
  exit 0
fi

process_pair() {
  local entry="$1"
  IFS='|' read -r mp4 mp3 <<< "$entry"
  base="$(basename "$mp4" .mp4)"
  dir="$(dirname "$mp4")"
  out="$dir/${base}_merged.mp4"

  echo "Merging: $base"
  if ffmpeg -y -i "$mp4" -i "$mp3" -c:v copy -c:a aac -b:a 256k -map 0:v:0 -map 1:a:0 -shortest "$out" -loglevel error; then
    if ffprobe -v error -show_entries format=duration -of csv=p=0 "$out" >/dev/null 2>&1; then
      echo "OK: $out"
      rm -f "$mp4" "$mp3"
      append_log "OK|$base|$out"
    else
      echo "VERIFY_FAIL: $base (output unreadable)"
      [ -f "$out" ] && rm -f "$out"
      append_log "VERIFY_FAIL|$base"
    fi
  else
    echo "MERGE_FAIL: $base"
    [ -f "$out" ] && rm -f "$out"
    append_log "MERGE_FAIL|$base"
  fi
}

export -f process_pair append_log
printf "%s\n" "${ok_pairs[@]}" | xargs -r -n1 -P "$THREADS" -I{} bash -c 'process_pair "$@"' _ {}

echo "All merges complete. See $LOG_PATH"
