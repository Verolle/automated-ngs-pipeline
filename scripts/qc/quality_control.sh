#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RUN="${1:?Please provide a run accession}"
THREADS="${2:-2}"

INPUT="$ROOT/data/raw/$RUN"
CLEAN="$ROOT/data/processed/$RUN"
QC="$ROOT/results/qc/$RUN"

mkdir -p "$CLEAN" "$QC/raw" "$QC/clean" "$QC/fastp"

R1="$INPUT/${RUN}_1.fastq.gz"
R2="$INPUT/${RUN}_2.fastq.gz"

CLEAN_R1="$CLEAN/${RUN}_1_clean.fastq.gz"
CLEAN_R2="$CLEAN/${RUN}_2_clean.fastq.gz"

# Validate input files
for file in "$R1" "$R2"; do
    if [[ ! -s "$file" ]]; then
        echo "Missing or empty input: $file" >&2
        exit 1
    fi
done

echo "=== Quality control: $RUN ==="
echo "Start: $(date)"

# Step 1: FastQC on raw reads
echo "Step 1: Raw read quality control"

fastqc \
    --threads "$THREADS" \
    --outdir "$QC/raw" \
    "$R1" "$R2"

# Step 2: Preprocessing with fastp
echo "Step 2: Read preprocessing"

fastp \
    --in1 "$R1" \
    --in2 "$R2" \
    --out1 "$CLEAN_R1" \
    --out2 "$CLEAN_R2" \
    --detect_adapter_for_pe \
    --thread "$THREADS" \
    --html "$QC/fastp/${RUN}_fastp.html" \
    --json "$QC/fastp/${RUN}_fastp.json"

# Step 3: FastQC on processed reads
echo "Step 3: Clean read quality control"

fastqc \
    --threads "$THREADS" \
    --outdir "$QC/clean" \
    "$CLEAN_R1" "$CLEAN_R2"

echo "End: $(date)"
echo "Quality control completed successfully."
