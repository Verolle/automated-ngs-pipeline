#!/usr/bin/env bash

#SBATCH --job-name=fastq_download
#SBATCH --partition=local
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=512M
#SBATCH --time=00:20:00
#SBATCH --output=logs/fastq_download_%j.out
#SBATCH --error=logs/fastq_download_%j.err

set -euo pipefail

cd "$SLURM_SUBMIT_DIR"

RUN="${1:?Please provide a run accession}"

echo "Job ID: $SLURM_JOB_ID"
echo "Run accession: $RUN"
echo "Start: $(date)"

bash scripts/ena/download_fastq.sh "$RUN"

echo "End: $(date)"
echo "FASTQ download completed successfully."
