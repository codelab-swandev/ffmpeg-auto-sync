#!/usr/bin/env bash
# delmergedrename.sh
# Rename files removing '_merged' suffix (e.g. file_merged.mp4 -> file.mp4)
# Use carefully: supports --target-dir and --dry-run
set -euo pipefail
IFS=$'\n\t'

print_usage() {
  cat <<'USAGE'
Usage: delmergedrename.sh [--target-dir PATH] [--dry-run] [--help]

Options:
  --target-dir PATH   Directory to operate on (default: /data/Class/00__FullStack-RoadMaps)
  --dry-run           Show what would be renamed, do not perform actions
  --help              Show this help message
USAGE
}

TARGET_DIR="/data/Class/00__FullStack-RoadMaps"
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target-dir) TARGET_DIR="$2"; shift 2;;
    --dry-run) DRY_RUN=1; shift;;
    -h|--help) print_usage; exit 0;;
    *) echo "Unknown argument: $1"; print_usage; exit 2;;
  esac
done

if [ ! -d "$TARGET_DIR" ]; then
  echo "Target directory not found: $TARGET_DIR"
  exit 1
fi

mapfile -t files < <(find "$TARGET_DIR" -type f -name "*_merged.mp4" -print)

if [ ${#files[@]} -eq 0 ]; then
  echo "No *_merged.mp4 files found in $TARGET_DIR"
  exit 0
fi

echo "Found ${#files[@]} files. Running${DRY_RUN:+ (dry-run)}..."
for f in "${files[@]}"; do
  new="${f/_merged/}"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[DRY-RUN] Would rename: $f -> $new"
  else
    mv "$f" "$new"
    echo "Renamed: $f -> $new"
  fi
done

echo "Done."
