#!/usr/bin/env bash

#SBATCH --job-name=ena_query
#SBATCH --partition=local
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=1G
#SBATCH --time=00:10:00
#SBATCH --output=logs/ena_query_%j.out
#SBATCH --error=logs/ena_query_%j.err

set -euo pipefail

cd "$SLURM_SUBMIT_DIR"

echo "Job ID: $SLURM_JOB_ID"
echo "Start: $(date)"

.venv/bin/python scripts/ena/query_ena.py

if [[ "${1:-}" == "--select" ]]; then
    .venv/bin/python scripts/ena/select_runs.py --refresh
fi

echo "End: $(date)"
echo "ENA query completed successfully."
