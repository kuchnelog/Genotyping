nextflow.enable.dsl=2

// ------------------------
// Parameters
// ------------------------
params {
    reads    = "/GENARK/TRANSCRIPTOMICS/HYBRIDS_PROJECT/Foie_concat/*_R{1,2}.fq.gz"
    outdir   = "/GENARK/RESULTS/Hybrids_HTB_RNA_structure/Foie/qc/"

    fastqc_container  = "/home/obulavka/containers/fastqc.sif"
    fastp_container   = "/home/obulavka/containers/fastp.sif"
    multiqc_container = "/home/obulavka/containers/multiqc.sif"
}

// ------------------------
// Channels
// ------------------------
Channel
    .fromFilePairs(params.reads, flat: false)
    .set { read_pairs }

// =======================================================
// ===================== PROCESSES =======================
// =======================================================

process FASTQC_PRE {

    tag "$sample_id"
    publishDir "${params.outdir}/fastqc_pre", mode: 'copy'

    input:
    tuple val(sample_id), path(reads)

    output:
    tuple val(sample_id), path("*_fastqc.*")

    container params.fastqc_container

    script:
    """
    /usr/local/bin/fastqc ${reads[0]} ${reads[1]}
    """
}

process FASTP {

    tag "$sample_id"
    publishDir "${params.outdir}/fastp", mode: 'copy'

    cpus 8

    input:
    tuple val(sample_id), path(reads)

    output:
    tuple val(sample_id),
          path("${sample_id}_1.trim.fq.gz"),
          path("${sample_id}_2.trim.fq.gz")

    container params.fastp_container

    script:
    """
    fastp \
      -i ${reads[0]} \
      -I ${reads[1]} \
      -o ${sample_id}_1.trim.fq.gz \
      -O ${sample_id}_2.trim.fq.gz \
      --adapter_sequence AGATCGGAAGAGCG \
      --adapter_sequence_r2 AGATCGGAAGAGCG \
      --trim_poly_g \
      --poly_g_min_len 10 \
      --trim_poly_x \
      --cut_right \
      --cut_right_window_size 4 \
      --cut_right_mean_quality 20 \
      -q 20 \
      -u 30 \
      -l 50 \
      -w ${task.cpus} \
      --html ${sample_id}.html \
      --json ${sample_id}.json
    """
}


process FASTQC_POST {

    tag "$sample_id"
    publishDir "${params.outdir}/fastqc_post", mode: 'copy'

    input:
    tuple val(sample_id), path(read1), path(read2)

    output:
    tuple val(sample_id), path("*_fastqc.*")

    container params.fastqc_container

    script:
    """
    /usr/local/bin/fastqc ${read1} ${read2}
    """
}


process MULTIQC_PRE {

    tag "multiqc_pre"
    publishDir "${params.outdir}/multiqc_pre", mode: 'copy'

    input:
    path fastqc_files

    output:
    path "multiqc_report.html"

    container params.multiqc_container

    script:
    """
    multiqc ${fastqc_files} -o .
    """
}


process MULTIQC_POST {

    tag "multiqc_post"
    publishDir "${params.outdir}/multiqc_post", mode: 'copy'

    input:
    path fastqc_files

    output:
    path "multiqc_report.html"

    container params.multiqc_container

    script:
    """
    multiqc ${fastqc_files} -o .
    """
}

// =======================================================
// ====================== WORKFLOW =======================
// =======================================================

workflow {

    // 1 FastQC avant trimming
    fastqc_pre = FASTQC_PRE(read_pairs)

    // 2 Attendre tous les résultats FastQC
    pre_reports = fastqc_pre
        .map { sample_id, files -> files }
        .flatten()
        .collect()

    MULTIQC_PRE(pre_reports)

    // 3 Trimming
    trimmed = FASTP(read_pairs)

    // 4 FastQC après trimming
    fastqc_post = FASTQC_POST(trimmed)

    // 5 Attendre tous les résultats FastQC post
    post_reports = fastqc_post
        .map { sample_id, files -> files }
        .flatten()
        .collect()

    MULTIQC_POST(post_reports)
}
