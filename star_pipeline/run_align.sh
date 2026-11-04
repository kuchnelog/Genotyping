#!/bin/bash
#SBATCH --job-name=nextflow_star
#SBATCH --cpus-per-task=8
#SBATCH --mem=64G
#SBATCH --time=72:00:00
#SBATCH --exclude=node59
#SBATCH --output=nextflow_star_%j.log

set -euo pipefail

module load nextflow

cd "$SLURM_SUBMIT_DIR"

nextflow run main.nf 
