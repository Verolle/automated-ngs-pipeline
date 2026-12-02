#!/usr/bin/env bash

#SBATCH --job-name=multiqc
#SBATCH --partition=local
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=2G
#SBATCH --time=00:10:00
#SBATCH --output=logs/multiqc_%j.out
#SBATCH --error=logs/multiqc_%j.err

set -euo pipefail

cd "$SLURM_SUBMIT_DIR"

echo "Job ID: $SLURM_JOB_ID"
echo "Start: $(date)"

mkdir -p results/multiqc

.venv/bin/multiqc results/qc/ \
    --outdir results/multiqc/ \
    --filename multiqc_report.html \
    --force

echo "End: $(date)"
echo "MultiQC completed successfully."
