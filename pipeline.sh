#!/usr/bin/env bash
#
# pipeline.sh — Download a year of NOAA Storm Events, convert to GeoParquet.
#
# Usage:   ./pipeline.sh [YEAR]
# Example: ./pipeline.sh 2024
#
# Requires: bash, curl, ogr2ogr (GDAL >= 3.5)

set -euo pipefail

# -----------------------------------------------------------------------------
# Config
# -----------------------------------------------------------------------------

YEAR="${1:-2024}"

BASE_URL="https://www.ncei.noaa.gov/data/storm-events/access/original/${YEAR}"
RAW_DIR="data/raw/${YEAR}"
PROCESSED_DIR="data/processed"
MERGED_CSV="${RAW_DIR}/storms_${YEAR}_merged.csv"
OUT_PARQUET="${PROCESSED_DIR}/storms_${YEAR}.parquet"

# -----------------------------------------------------------------------------
# Step 1: Set up directories
# -----------------------------------------------------------------------------

echo "[1/4] Setting up directories"
mkdir -p "$RAW_DIR" "$PROCESSED_DIR"

# -----------------------------------------------------------------------------
# Step 2: Discover and download monthly files
# -----------------------------------------------------------------------------

echo "[2/4] Downloading ${YEAR} monthly files"

LISTING=$(curl -sL "${BASE_URL}/")
FILENAMES=$(echo "$LISTING" | grep -oE "StormEvents_locations_s${YEAR}[0-9]{4}_e${YEAR}[0-9]{4}_c[0-9]{8}\.csv" | sort -u)

if [ -z "$FILENAMES" ]; then
  echo "ERROR: No files found for ${YEAR} at ${BASE_URL}" >&2
  exit 1
fi

echo "$FILENAMES" | while read -r fname; do
  out="${RAW_DIR}/${fname}"
  if [ -f "$out" ]; then
    echo "  ${fname}: already downloaded, skipping."
  else
    echo "  Downloading ${fname}..."
    curl -sL -o "$out" --fail "${BASE_URL}/${fname}"
  fi
done

# -----------------------------------------------------------------------------
# Step 3: Merge monthly CSVs into one
# -----------------------------------------------------------------------------

echo "[3/4] Merging monthly CSVs"
if [ -f "$MERGED_CSV" ]; then
  echo "  Already merged, skipping."
else
  first=true
  for f in "${RAW_DIR}"/StormEvents_locations_*.csv; do
    if $first; then
      cat "$f" > "$MERGED_CSV"
      first=false
    else
      tail -n +2 "$f" >> "$MERGED_CSV"
    fi
  done
fi

# -----------------------------------------------------------------------------
# Step 4: Convert CSV to GeoParquet
# -----------------------------------------------------------------------------

echo "[4/4] Converting to GeoParquet"
if [ -f "$OUT_PARQUET" ]; then
  echo "  Already converted, skipping."
else
  ogr2ogr \
    -f Parquet \
    "$OUT_PARQUET" \
    "$MERGED_CSV" \
    -oo X_POSSIBLE_NAMES=lon \
    -oo Y_POSSIBLE_NAMES=lat \
    -a_srs EPSG:4326
fi

echo "Done. Output: ${OUT_PARQUET}"
echo "Open it in DuckDB:"
echo "  duckdb -c \"INSTALL spatial; LOAD spatial; SELECT COUNT(*) FROM read_parquet('${OUT_PARQUET}');\""
