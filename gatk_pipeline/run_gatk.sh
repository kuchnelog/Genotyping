#!/bin/bash
#SBATCH --job-name=nextflow_gatk
#SBATCH --output=nextflow.out
#SBATCH --error=nextflow.err
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G
#SBATCH --time=24:00:00

set -e
module load nextflow
# Aller dans le projet
#nextflow clean -f
# (optionnel) log
echo "START Nextflow pipeline"

# Lancer Nextflow
nextflow run main.nf -resume

echo "DONE"
