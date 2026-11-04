#!/bin/bash
#SBATCH --job-name=gatk_db
#SBATCH --output=nextflow.out
#SBATCH --error=nextflow.err
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G
#SBATCH --time=48:00:00
#SBATCH --partition=seq

set -euo pipefail

module load nextflow

cd /GENARK/PIPELINES/gatk_pipeline_db

mkdir -p logs

nextflow run main.nf -resume
