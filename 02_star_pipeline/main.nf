nextflow.enable.dsl=2

// ------------------------
// Channels
// ------------------------
Channel
    .fromFilePairs(params.reads, flat: false)
    .set { read_pairs }

// ------------------------
// Process: STAR alignment
// ------------------------
process STAR_ALIGN {

    tag "$sample_id"
    publishDir "${params.outdir}", mode: 'copy'

    container params.star_container
    cpus params.threads

    input:
    tuple val(sample_id), path(reads)

    output:
    tuple val(sample_id),
          path("${sample_id}.Aligned.sortedByCoord.out.bam"),
          path("${sample_id}.Log.final.out")

    script:
    """
    STAR \
        --runThreadN ${task.cpus} \
        --genomeDir ${params.star_index} \
        --readFilesIn ${reads[0]} ${reads[1]} \
        --readFilesCommand zcat \
        --outFileNamePrefix ${sample_id}. \
        --outSAMtype BAM SortedByCoordinate \
        --outSAMattributes NH HI AS nM MD \
        --twopassMode Basic \
        --limitBAMsortRAM 50000000000
    """
}

// ------------------------
// Process: Flagstat
// ------------------------
process FLAGSTAT_GLOBAL {

    tag "flagstat_global"
    publishDir "${params.outdir}", mode: 'copy'

    container params.container
    cpus 1

    input:
    path bams

    output:
    path "ALL.flagstat.summary.txt"

    script:
    """
    for bam in ${bams}; do
        echo "===== \$bam =====" >> ALL.flagstat.summary.txt
        samtools flagstat \$bam >> ALL.flagstat.summary.txt
        echo "" >> ALL.flagstat.summary.txt
    done
    """
}

// ------------------------
// Workflow
// ------------------------
workflow {

    aligned = STAR_ALIGN(read_pairs)

    all_bams = aligned
        .map { sample_id, bam, log -> bam }
        .collect()

    FLAGSTAT_GLOBAL(all_bams)
}
