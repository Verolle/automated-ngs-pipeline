#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

MODE="${1:---baseline}"

case "$MODE" in
    --smoke|--baseline|--refresh) ;;
    *)
        echo "Usage: $0 --smoke|--baseline|--refresh"
        exit 1
        ;;
esac

for cmd in sbatch fastqc fastp; do
    command -v "$cmd" >/dev/null
done

test -x .venv/bin/python
test -x .venv/bin/multiqc

# Create an isolated working directory
mkdir -p runs

WORK=$(mktemp -d "$ROOT/runs/${MODE#--}_XXXXXXXX")

mkdir -p "$WORK"/{logs,data/metadata,data/raw}

cp -r scripts slurm "$WORK/"
ln -s "$ROOT/.venv" "$WORK/.venv"

# Reuse existing raw FASTQ files without copying them
for file in "$ROOT"/data/raw/*/*.fastq.gz; do
    [[ -f "$file" ]] || continue

    run=$(basename "$(dirname "$file")")

    mkdir -p "$WORK/data/raw/$run"
    ln -s "$file" "$WORK/data/raw/$run/"
done

if [[ "$MODE" != "--refresh" ]]; then
    cp data/metadata/ena_*.tsv "$WORK/data/metadata/"
    cp data/metadata/selected_runs.txt "$WORK/data/metadata/"
fi

cd "$WORK"

echo "Mode: $MODE"
echo "Run directory: $WORK"

ARRAY_OPTIONS=()
DEPENDENCY=()

# Metadata retrieval or baseline validation
if [[ "$MODE" == "--refresh" ]]; then

    QUERY_JOB=$(sbatch --parsable \
        slurm/slurm_query_ena.sh --select)

    QUERY_JOB="${QUERY_JOB%%;*}"

    DEPENDENCY=(--dependency=afterok:"$QUERY_JOB")

    echo "ENA query job: $QUERY_JOB"

else

    .venv/bin/python scripts/ena/select_runs.py --baseline

fi

# Smoke test: process only the first run
if [[ "$MODE" == "--smoke" ]]; then
    ARRAY_OPTIONS=(--array=0)
fi

# Submit NGS processing
ARRAY_JOB=$(sbatch --parsable \
    --kill-on-invalid-dep=yes \
    "${DEPENDENCY[@]}" \
    "${ARRAY_OPTIONS[@]}" \
    slurm/slurm_ngs_array.sh)

ARRAY_JOB="${ARRAY_JOB%%;*}"

echo "NGS array job: $ARRAY_JOB"

# Submit MultiQC after successful processing
MULTIQC_JOB=$(sbatch --parsable \
    --kill-on-invalid-dep=yes \
    --dependency=afterok:"$ARRAY_JOB" \
    slurm/slurm_multiqc.sh)

MULTIQC_JOB="${MULTIQC_JOB%%;*}"

echo "MultiQC job: $MULTIQC_JOB"

printf 'ARRAY_JOB=%s\nMULTIQC_JOB=%s\n' \
    "$ARRAY_JOB" "$MULTIQC_JOB" > job_ids.txt

echo "All pipeline jobs submitted successfully."

squeue -u "$USER"

