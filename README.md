# Automated NGS Pipeline with Linux, Bash and Slurm

## Project Overview

A reproducible bioinformatics workflow for automated
RNA-seq data retrieval, FASTQ integrity verification,
quality control and read preprocessing.

The project demonstrates workflow automation,
resource scheduling, job monitoring and troubleshooting
using a local single-node Slurm cluster under WSL2.

## Technologies

- Linux (Ubuntu 24.04, WSL2)
- Python, pandas, requests
- Bash, awk, curl
- Slurm 23.11.4
- ENA Portal API
- FastQC 0.12.1
- fastp 0.23.4
- MultiQC (planned reporting step)
- Git and GitHub

## Workflow

1. Retrieve RNA-seq metadata from ENA.
2. Filter sequencing runs by technical criteria.
3. Identify candidate tissues and small test datasets.
4. Download paired-end FASTQ files.
5. Verify file integrity using MD5 checksums.
6. Perform raw-read quality control with FastQC.
7. Perform adapter trimming and filtering with fastp.
8. Perform post-processing quality control.
9. Aggregate quality reports with MultiQC.

## Workflow Automation

- Slurm batch jobs
- CPU and memory requests
- Job dependencies (afterok)
- Job arrays for multiple sequencing runs
- Standard output and error logging
- Resumable downloads and retry handling
- Skipping existing, verified FASTQ files

## Experimental Dataset

Organism: Arabidopsis thaliana

| Run accession | Tissue keyword | FASTQ size |
|---|---|---:|
| DRR998047 | Root | 61.95 MB |
| DRR541588 | Flower | 271.21 MB |
| DRR998055 | Root | 410.30 MB |
| DRR998057 | Root | 464.12 MB |

These datasets are used for technical workflow testing,
not biological differential expression analysis.

## Initial Results

- Retrieved RNA-seq runs: 1,000
- Paired-end Illumina runs with FASTQ links: 473
- Tissue candidates: 345
- Small datasets selected: 4
- Fully processed RNA-seq runs: 4/4
- Successful FASTQ integrity verification
- Raw and processed read quality control
- Successful MultiQC report generation

## Troubleshooting

During workflow execution, several issues were identified:

- Missing quality control script
- SSL connection timeouts
- Interrupted FASTQ downloads

Solutions included script validation, increased connection
timeouts, retry handling, resumable downloads and
checksum verification.

## Execution

Run commands from the repository root.

Create the Python environment:

    python3 -m venv .venv
    source .venv/bin/activate
    pip install -r requirements.txt

Create the log directory:

    mkdir -p logs

Retrieve metadata:

    sbatch slurm/slurm_query_ena.sh

After successful metadata retrieval, submit the job array:

    sbatch slurm/slurm_ngs_array.sh

A configured Slurm installation, FastQC and fastp are required.

ENA metadata may change between queries. The selected runs
must be available in the generated metadata table.

## Project Status

### Completed

- ENA metadata retrieval and filtering
- Automated FASTQ downloads and MD5 integrity checks
- Local single-node Slurm cluster configuration
- Slurm job dependencies and job arrays
- Network error handling and download recovery
- Quality control and preprocessing of all four RNA-seq runs
- MultiQC report generation

### Planned Extensions

- Refresh-mode validation
- Separate DNA alignment and variant calling workflow
- Extended technical documentation


Raw and processed sequencing files are excluded
from version control.


## Central Workflow Orchestration

The workflow supports three execution modes:

- `bash run_pipeline.sh --smoke`
- `bash run_pipeline.sh --baseline`
- `bash run_pipeline.sh --refresh`

Features:

- Automated run selection and validation
- Isolated execution directories
- Reuse of existing FASTQ files
- Automated Slurm job submission
- Job dependencies and resource management

### Baseline Validation

The complete baseline workflow was successfully
validated on December 14, 2026.

- NGS array job: 15
- Successfully processed runs: 4/4
- MultiQC job: 16
- MultiQC reporting: successful

Execution logs are available in
`results/validation/baseline/`.

The refresh mode is implemented but has not yet
been validated in a complete execution.


## Data Source

European Nucleotide Archive (ENA)
https://www.ebi.ac.uk/ena/browser/home

