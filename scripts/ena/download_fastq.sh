#!/usr/bin/env bash

set -euo pipefail

# Configuration
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RUN="${1:?Usage: download_fastq.sh RUN_ACCESSION}"
TSV_FILE="$ROOT/data/metadata/ena_small_datasets.tsv"
OUTPUT_DIR="$ROOT/data/raw/$RUN"

mkdir -p "$OUTPUT_DIR"

# Extract FASTQ URLs and MD5 checksums
metadata=$(awk -F '\t' -v run="$RUN" '
NR == 1 {
    for (i=1; i<=NF; i++) {
        if ($i=="run_accession") r=i
        if ($i=="fastq_ftp") f=i
        if ($i=="fastq_md5") m=i
    }
    next
}
r && f && m && $r == run {
    print $f
    print $m
    found++
}
END {
    if (found != 1) exit 1
}
' "$TSV_FILE")

mapfile -t fields <<< "$metadata"

if [[ ${#fields[@]} -ne 2 ]]; then
    echo "Missing FASTQ URLs or checksums" >&2
    exit 1
fi

IFS=';' read -r -a urls <<< "${fields[0]}"
IFS=';' read -r -a checksums <<< "${fields[1]}"

if [[ ${#urls[@]} -ne 2 || ${#checksums[@]} -ne 2 ]]; then
    echo "Expected two paired-end files and checksums" >&2
    exit 1
fi

echo "=== FASTQ Download: $RUN ==="
date --iso-8601=seconds

# Download and verify both FASTQ files
for i in "${!urls[@]}"; do

    url="${urls[$i]}"
    checksum="${checksums[$i]}"
    filename=$(basename "$url")
    output="$OUTPUT_DIR/$filename"

    [[ "$url" == ftp.sra.ebi.ac.uk/* ]]
    [[ "$filename" == "${RUN}_$((i+1)).fastq.gz" ]]
    [[ "$checksum" =~ ^[a-fA-F0-9]{32}$ ]]

    if [[ -f "$output" ]] &&
       printf '%s  %s\n' "$checksum" "$output" | md5sum -c --status; then
        echo "Already verified: $filename"
        continue
    fi

    echo "Downloading or resuming: $filename"

    transfer_ok=false

    for attempt in {1..8}; do

        echo "Attempt $attempt/8"

        if [[ -f "$output.part" ]]; then
            echo "Existing bytes: $(stat -c%s "$output.part")"

            if printf '%s  %s\n' "$checksum" "$output.part" |
                md5sum -c --status; then
                break
            fi
        fi

        if curl --fail --location \
            --silent --show-error \
            --connect-timeout 60 \
            --max-time 1800 \
            --speed-time 90 \
            --speed-limit 1024 \
            --continue-at - \
            "https://$url" \
            -o "$output.part"; then

            transfer_ok=true
            break
        else
            rc=$?
            echo "Download interrupted (curl exit $rc)" >&2

            if [[ "$attempt" -lt 8 ]]; then
                echo "Retrying in 15 seconds..."
                sleep 15
            fi
        fi

    done

    echo "Verifying MD5 checksum..."

    if [[ -f "$output.part" ]] &&
        printf '%s  %s\n' "$checksum" "$output.part" | md5sum -c; then

        mv "$output.part" "$output"
        echo "Successfully verified: $filename"

    else
        if [[ "$transfer_ok" == true ]]; then
            mv "$output.part" "$output.bad.$(date +%s)"
        fi

        echo "Download incomplete or checksum invalid" >&2
        exit 1
    fi

done

echo "=== Download completed successfully ==="
du -sh "$OUTPUT_DIR"

