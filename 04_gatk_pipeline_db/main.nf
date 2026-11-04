nextflow.enable.dsl=2


/*
============================================================
INPUT : SAMPLE MAP
============================================================
*/

Channel
    .value(file(params.sample_map))
    .set { sample_map_ch }


/*
============================================================
INPUT : INTERVALS
Un fichier .intervals par chromosome
============================================================
*/

Channel
    .fromPath("${params.intervals_dir}/*.intervals", checkIfExists: true)
    .map { interval_file ->

        def chrom = interval_file.baseName

        tuple(chrom, interval_file)
    }
    .set { intervals_ch }


/*
============================================================
GENOMICS DB IMPORT
Un GenomicsDB par chromosome
============================================================
*/

process GENOMICS_DB_IMPORT {

    tag "${chrom}"

    container params.gatk_container

    cpus 16
    memory '120 GB'
    time '128h'

    /*
    Maximum 4 chromosomes simultanément
    pour éviter de saturer le cluster
    */
    maxForks 1

    input:
    tuple val(chrom), path(interval_file)
    path sample_map

    output:
    tuple val(chrom),
          path("genomicsdb_${chrom}"),
          path(interval_file)

    script:
    """
    mkdir -p tmp

    echo "======================================="
    echo "Chromosome : ${chrom}"
    echo "Intervals  : ${interval_file}"
    echo "Sample map : ${sample_map}"
    echo "======================================="

    gatk --java-options "-Xmx64g \
        -Djava.io.tmpdir=\$PWD/tmp \
        -XX:+UseG1GC" \
        GenomicsDBImport \
        --genomicsdb-workspace-path genomicsdb_${chrom} \
        --sample-name-map ${sample_map} \
        --batch-size 50 \
        --reader-threads 4 \
        -L ${interval_file}
    """
}


/*
============================================================
GENOTYPE GVCFS
Un VCF par chromosome
============================================================
*/

process GENOTYPE_GVCFS {

    tag "${chrom}"

    publishDir "${params.outdir}/vcf", mode: 'copy'

    container params.gatk_container

    cpus 8
    memory '96 GB'
    time '120h'

    maxForks 1

    input:
    tuple val(chrom),
          path(db),
          path(interval_file)

    output:
    tuple val(chrom),
          path("cohort.${chrom}.vcf.gz"),
          path("cohort.${chrom}.vcf.gz.tbi")

    script:
    """
    gatk --java-options "-Xmx48g" \
        GenotypeGVCFs \
        -R ${params.reference} \
        -V gendb://${db} \
        -L ${interval_file} \
        -O cohort.${chrom}.vcf.gz
    """
}


/*
============================================================
WORKFLOW
============================================================
*/

workflow {

    db_ch = GENOMICS_DB_IMPORT(
        intervals_ch,
        sample_map_ch
    )

    GENOTYPE_GVCFS(db_ch)
}
