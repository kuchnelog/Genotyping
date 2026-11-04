#!/bin/bash
#SBATCH --job-name=qc_nf
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=04:00:00
#SBATCH --output=nextflow_%j.log

module load nextflow

nextflow run main.nf -resume

