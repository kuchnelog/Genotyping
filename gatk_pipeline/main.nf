nextflow.enable.dsl=2

/*
========================================================
INPUT
========================================================
*/

Channel
    .fromPath("${params.bam_dir}/*.bam")
    .map { bam ->
        def sample = bam.baseName.replace(".Aligned.sortedByCoord.out","")
        tuple(sample, bam)
    }
    .set { bam_ch }


/*
========================================================
ADD READ GROUPS
========================================================
*/

process ADD_READGROUPS {

    tag "$sample"
    publishDir "${params.outdir}/01_readgroups", mode: 'copy'

    container params.gatk_container

    cpus 4
    memory '16 GB'
    time '12h'

    input:
    tuple val(sample), path(bam)

    output:
    tuple val(sample), path("${sample}.rg.bam")

    script:
    """
    gatk AddOrReplaceReadGroups \
        -I ${bam} \
        -O ${sample}.rg.bam \
        -RGID ${sample} \
        -RGLB lib1 \
        -RGPL ILLUMINA \
        -RGPU unit1 \
        -RGSM ${sample}
    """
}


/*
========================================================
MARK DUPLICATES
========================================================
*/

process MARK_DUPLICATES {

    tag "$sample"
    publishDir "${params.outdir}/02_markduplicates", mode: 'copy'

    container params.gatk_container

    cpus 4
    memory '24 GB'
    time '24h'

    input:
    tuple val(sample), path(bam)

    output:
    tuple val(sample), path("${sample}.markdup.bam")

    script:
    """
    gatk MarkDuplicates \
        -I ${bam} \
        -O ${sample}.markdup.bam \
        -M ${sample}.metrics.txt \
        --CREATE_INDEX true
    """
}


/*
========================================================
SPLIT N CIGAR (NO FILTERING BEFORE THIS)
========================================================
*/

process SPLIT_N_CIGAR {

    tag "$sample"
    publishDir "${params.outdir}/03_splitncigar", mode: 'copy'

    container params.gatk_container

    cpus 4
    memory '24 GB'
    time '24h'

    input:
    tuple val(sample), path(bam)

    output:
    tuple val(sample), path("${sample}.split.bam")

    script:
    """
    gatk SplitNCigarReads \
        -R ${params.reference} \
        -I ${bam} \
        -O ${sample}.split.bam
    """
}


/*
========================================================
HAPLOTYPE CALLER
========================================================
*/

process HAPLOTYPE_CALLER {

    tag "$sample"
    publishDir "${params.outdir}/04_gvcf", mode: 'copy'

    container params.gatk_container

    cpus 4
    memory '32 GB'
    time '48h'

    input:
    tuple val(sample), path(bam)

    output:
    tuple val(sample),
          path("${sample}.g.vcf.gz"),
          path("${sample}.g.vcf.gz.tbi")
    

    script:
    """
    gatk HaplotypeCaller \
        -R ${params.reference} \
        -I ${bam} \
        -O ${sample}.g.vcf.gz \
        -ERC GVCF \
        --dont-use-soft-clipped-bases \
        --create-output-variant-index true
    """
}


/*
========================================================
WORKFLOW
========================================================
*/

workflow {

    rg_ch      = ADD_READGROUPS(bam_ch)
    markdup_ch = MARK_DUPLICATES(rg_ch)

    split_ch   = SPLIT_N_CIGAR(markdup_ch)

    HAPLOTYPE_CALLER(split_ch)
}
