# NOAA Storms Pipeline

A one-command pipeline that downloads a year of NOAA Storm Events data, converts it to GeoParquet, and lands it ready for analysis in DuckDB, GeoPandas, or QGIS.

## What it does

`pipeline.sh` takes a year (default: 2024), pulls the monthly `locations` files from NOAA's public archive, merges them into a single CSV, and converts it to a GeoParquet file at `data/processed/storms_{YEAR}.parquet`.

Total runtime: about 90 seconds for a typical year on a home internet connection.

## The data

- **Source:** [NOAA Storm Events Database](https://www.ncei.noaa.gov/data/storm-events/)
- **License:** Public domain (US federal data)
- **What's in it:** point locations for every recorded storm event in the United States for the given year

## How to run it

Requires GDAL (for `ogr2ogr`) and `curl`.

```bash
git clone https://github.com/adamgoodell/noaa-storms-pipeline.git
cd noaa-storms-pipeline
chmod +x pipeline.sh
./pipeline.sh
```

To run for a specific year:

```bash
./pipeline.sh 2023
```

## What I learned

The hardest part was learning how to navigate the public dataset and accessing the correct data as the database was recently reorganized. Without that, the pipeline may have worked but would have simply generated useless data that couldn't be visualized. However using an AI assistant to help navigate and explore made it easy to complete the requirements to build the pipeline successfully.

## Stack

- bash
- curl
- GDAL / ogr2ogr
- GeoParquet
