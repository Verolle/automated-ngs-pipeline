#!/usr/bin/env bash

#SBATCH --job-name=ngs_array
#SBATCH --partition=local
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem=4G
#SBATCH --time=00:45:00
#SBATCH --array=0-3%1
#SBATCH --output=logs/ngs_array_%A_%a.out
#SBATCH --error=logs/ngs_array_%A_%a.err

set -euo pipefail

cd "$SLURM_SUBMIT_DIR"

# Read selected sequencing runs
mapfile -t RUNS < data/metadata/selected_runs.txt

# Select run based on Slurm array index
RUN="${RUNS[$SLURM_ARRAY_TASK_ID]}"

echo "=== NGS pipeline ==="
echo "Job ID: $SLURM_JOB_ID"
echo "Array Job ID: $SLURM_ARRAY_JOB_ID"
echo "Array Task ID: $SLURM_ARRAY_TASK_ID"
echo "Run accession: $RUN"
echo "Start: $(date)"

# Step 1: Download and verify FASTQ files
echo "=== FASTQ download ==="

bash scripts/ena/download_fastq.sh "$RUN"

# Step 2: Quality control and preprocessing
echo "=== Quality control ==="

bash scripts/qc/quality_control.sh \
    "$RUN" "$SLURM_CPUS_PER_TASK"

echo "End: $(date)"
echo "Pipeline completed successfully: $RUN"

