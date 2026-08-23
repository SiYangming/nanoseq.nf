/*
 * Transcript Reconstruction and Quantification with FLAIR
 *
 * FLAIR_TRANSCRIPTOME : reconstruct isoforms directly from genome-aligned BAM (per sample)
 * FLAIR_COMBINE       : merge the per-sample isoform sets into one combined transcriptome
 * FLAIR_QUANTIFY      : quantify isoform expression per sample against the combined isoforms
 */

include { FLAIR_TRANSCRIPTOME } from '../../../modules/local/flair/transcriptome/main'
include { FLAIR_COMBINE       } from '../../../modules/local/flair/combine/main'
include { FLAIR_QUANTIFY      } from '../../../modules/local/flair/quantify/main'

workflow QUANTIFY_FLAIR {

    take:
    ch_bam        // channel: [ val(meta), bam, bai ] genome-aligned
    ch_fasta      // channel: [ val(meta), fasta ]
    ch_gtf        // channel: [ val(meta), gtf ]
    ch_reads      // channel: [ val(meta), reads ]

    main:
    ch_versions = channel.empty()

    /*
     * 1. Reconstruct isoforms from genome-aligned BAM
     * The shared reference (fasta/gtf) is passed as a single-emission value channel (first())
     * so that it is broadcast to every per-sample BAM (avoids meta-keyed channel joining,
     * and avoids name collisions when the same reference appears once per sample).
     */
    FLAIR_TRANSCRIPTOME (
        ch_bam,
        ch_fasta.map { it -> it[1] }.first(),
        ch_gtf.map { it -> it[1] }.first()
    )
    ch_versions = ch_versions.mix(FLAIR_TRANSCRIPTOME.out.versions_flair)

    /*
     * 2. Combine per-sample isoforms into one combined transcriptome
     */
    ch_combine_data = FLAIR_TRANSCRIPTOME.out.isoforms_bed
        .join(FLAIR_TRANSCRIPTOME.out.isoforms_fa)       // [meta, bed, fa]
        .collect()                                        // NOTE: collect() flattens tuples -> [meta,bed,fa,...]
        .map { flat -> flat.collate(3).collect { t -> [ t[0], t[1], t[2] ] } } // rebuild [meta, bed, fa]

    ch_combine_files = ch_combine_data
        .map { samples -> samples.collect { s -> [ s[1], s[2] ] }.flatten() } // [bed1, fa1, ...]

    CREATE_COMBINE_MANIFEST ( ch_combine_data.map { samples -> [ [id:'combined'], samples ] } )

    ch_combine_input = CREATE_COMBINE_MANIFEST.out.manifest
        .map { m_meta, manifest -> [ [id:'combined'], manifest ] } // [meta, manifest]
        .join(ch_combine_files.map { files -> [ [id:'combined'], files ] }) // [meta, manifest, files]
        .map { meta, manifest, files -> [ meta, manifest, files ] }

    FLAIR_COMBINE ( ch_combine_input )
    ch_versions = ch_versions.mix(FLAIR_COMBINE.out.versions_flair)

    /*
     * 3. Create per-sample reads manifest for flair quantify
     */
    CREATE_READS_MANIFEST ( ch_reads )
    ch_manifest = CREATE_READS_MANIFEST.out.manifest.join(ch_reads) // [meta, manifest, reads]

    /*
     * 4. Quantify isoform expression per sample against the COMBINED isoforms
     */
    ch_quantify_input = ch_manifest
        .combine(FLAIR_COMBINE.out.bed.map  { it -> it[1] }) // [meta, manifest, reads, bed]
        .combine(FLAIR_COMBINE.out.fasta.map { it -> it[1] }) // [meta, manifest, reads, bed, fa]
        .map { meta, manifest, reads, bed, fa -> [ meta, manifest, reads, fa, bed ] }

    FLAIR_QUANTIFY ( ch_quantify_input )
    ch_versions = ch_versions.mix(FLAIR_QUANTIFY.out.versions_flair)

    emit:
    isoforms_bed      = FLAIR_TRANSCRIPTOME.out.isoforms_bed   // [ meta, bed ]  per-sample
    isoforms_gtf      = FLAIR_TRANSCRIPTOME.out.isoforms_gtf   // [ meta, gtf ]  per-sample
    isoforms_fa       = FLAIR_TRANSCRIPTOME.out.isoforms_fa    // [ meta, fasta ] per-sample
    combined_bed      = FLAIR_COMBINE.out.bed                  // [ meta, bed ]
    combined_fa       = FLAIR_COMBINE.out.fasta                // [ meta, fasta ]
    transcript_counts = FLAIR_QUANTIFY.out.counts              // [ meta, counts.tsv ]
    transcript_tpm    = FLAIR_QUANTIFY.out.tpm                 // [ meta, tpm.tsv ]
    versions          = ch_versions
}

process CREATE_READS_MANIFEST {
    tag "$meta.id"
    label 'process_single'
    executor 'local'

    conda "conda-forge::coreutils=9.5"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/ubuntu:24.04' :
        'quay.io/biocontainers/ubuntu:24.04' }"

    input:
    tuple val(meta), path(reads)

    output:
    tuple val(meta), path("*.manifest.tsv"), emit: manifest

    script:
    // FLAIR requires that the id/condition/batch fields do not contain underscores
    def sample_id = meta.id.replaceAll('_', '-')
    """
    echo "${sample_id}\t${sample_id}\t0\t${reads}" > ${meta.id}.manifest.tsv
    """
}

process CREATE_COMBINE_MANIFEST {
    tag "$meta.id"
    label 'process_single'
    executor 'local'

    conda "conda-forge::coreutils=9.5"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/ubuntu:24.04' :
        'quay.io/biocontainers/ubuntu:24.04' }"

    input:
    tuple val(meta), val(samples) // samples: list of [ meta, bed, fa ]

    output:
    tuple val(meta), path("*.combine.manifest.tsv"), emit: manifest

    script:
    // One line per sample: sample  isoform  path/to/isoforms.bed  path/to/isoforms.fa
    // File names are staged basenames (the module stages them via path(input_files)).
    // NOTE: use printf instead of a heredoc - Nextflow indents the script block, which
    // would prevent the heredoc terminator from matching at column 0 and pollute the file.
    def manifest_lines = samples.collect { s ->
        def sample_id = s[0].id.replaceAll('_', '-')
        def bed_name  = s[1].getName()
        def fa_name   = s[2].getName()
        "${sample_id}\tisoform\t${bed_name}\t${fa_name}"
    }.join('\n')
    """
    printf '%s\\n' "${manifest_lines}" > ${meta.id}.combine.manifest.tsv
    """
}
