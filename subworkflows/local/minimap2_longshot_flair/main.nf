//
// Subworkflow to call variants using Longshot and run Flair variants
//

include { MINIMAP2_ALIGN as MINIMAP2_ALIGN_GENOME } from '../../../modules/nf-core/minimap2/align/main'
include { MINIMAP2_ALIGN as MINIMAP2_ALIGN_TRANSCRIPTOME } from '../../../modules/nf-core/minimap2/align/main'
include { LONGSHOT }       from '../../../modules/local/longshot/main'
include { FLAIR_VARIANTS } from '../../../modules/local/flair/variants/main'
include { SAMTOOLS_FAIDX } from '../../../modules/nf-core/samtools/faidx/main'

workflow MINIMAP2_LONGSHOT_FLAIR {
    take:
    ch_reads         // channel: [ val(meta), [ reads ] ]
    ch_genome        // channel: [ val(meta), fasta, fai ]
    ch_isoforms_fa   // channel: [ val(meta), fasta ]
    ch_isoforms_bed  // channel: [ val(meta), bed ]
    ch_gtf           // channel: [ gtf ]
    ch_genome_bam    // channel: [ val(meta), bam, bai ] (optional; pass Channel.empty() to run minimap2 internally)

    main:
    ch_versions = channel.empty()

    //
    // 0. Filter Isoforms Fasta to match BED
    //
    ch_filter_input = ch_isoforms_fa.join(ch_isoforms_bed) // [meta, fa, bed]

    FILTER_FASTA (
        ch_filter_input
    )
    ch_filtered_isoforms_fa = FILTER_FASTA.out.fasta // [meta, filtered_fa]
    ch_versions = ch_versions.mix(FILTER_FASTA.out.versions)

    //
    // 1. Align reads to transcriptome (for Flair Variants)
    //
    // Keyed join is required here: each sample's reads must be aligned against its own
    // reconstructed isoforms. Passing two independent tuple channels would pair them by
    // emission order (not by meta key), which can cross-align samples.
    ch_tx_align_input = ch_reads.join(ch_filtered_isoforms_fa) // [meta, reads, fa]
    MINIMAP2_ALIGN_TRANSCRIPTOME (
        ch_tx_align_input.map { meta, reads, fa -> [meta, reads] },
        ch_tx_align_input.map { meta, reads, fa -> [meta, fa] },
        true, // bam_format
        'bai', // bam_index_extension
        false, // cigar_paf_format
        false  // cigar_bam
    )
    ch_versions = ch_versions.mix(MINIMAP2_ALIGN_TRANSCRIPTOME.out.versions)

    //
    // 2. Index isoforms fasta
    //
    SAMTOOLS_FAIDX (
        ch_filtered_isoforms_fa
    )
    // ch_versions = ch_versions.mix(SAMTOOLS_FAIDX.out.versions)


    //
    // 3. Call variants with Longshot
    //
    // Reuse the provided genome BAM if available (ch_genome_bam not empty),
    // otherwise align the reads to the genome with minimap2.
    // Note: channel-level gating (no if/else on channel values) so it works
    // with the strict syntax parser used by Nextflow 26.
    ch_align_gate = ch_genome_bam.ifEmpty('align')

    // Align reads to the genome only when no pre-computed BAM was provided
    MINIMAP2_ALIGN_GENOME (
        ch_reads.combine(ch_align_gate.filter { it -> it == 'align' }).map { it -> it[0..1] },
        ch_genome.map { pair -> [pair[0], pair[1]] }, // [meta, fasta]
        true, // bam_format
        'bai', // bam_index_extension
        false, // cigar_paf_format
        false  // cigar_bam
    )
    ch_versions = ch_versions.mix(MINIMAP2_ALIGN_GENOME.out.versions)

    // Use provided BAM when available, otherwise the freshly aligned BAM
    ch_longshot_input = ch_genome_bam.mix(MINIMAP2_ALIGN_GENOME.out.bam.join(MINIMAP2_ALIGN_GENOME.out.index))

    LONGSHOT (
        ch_longshot_input,
        ch_genome,
        "" // region
    )
    ch_versions = ch_versions.mix(LONGSHOT.out.versions)

    //
    // 4. Create manifest for Flair
    //
    // Using the aligned BAM from MINIMAP2_TRANSCRIPTOME as the BAM input for Flair
    // Need BAM (transcriptome), and VCF (genome).
    ch_transcriptome_bam = MINIMAP2_ALIGN_TRANSCRIPTOME.out.bam.join(MINIMAP2_ALIGN_TRANSCRIPTOME.out.index)
    ch_manifest_input = ch_transcriptome_bam.join(LONGSHOT.out.vcf)
    
    CREATE_MANIFEST ( ch_manifest_input.map { meta, bam, _bai, vcf -> [meta, bam, vcf] } )
    // No versions for CREATE_MANIFEST as it's a local helper

    //
    // 5. Run Flair variants
    //
    // Join all inputs: manifest, bam, bai, vcf, bed, fa (with index)
    ch_isoforms_fa_with_index = ch_filtered_isoforms_fa
        .join(SAMTOOLS_FAIDX.out.fai)
        .map { meta, fa, fai -> [ meta, [fa, fai] ] }

    ch_flair_inputs = CREATE_MANIFEST.out.manifest
        .join(ch_manifest_input) // [meta, manifest, bam, bai, vcf]
        .join(ch_isoforms_bed)   // [meta, manifest, bam, bai, vcf, bed]
        .join(ch_isoforms_fa_with_index)    // [meta, manifest, bam, bai, vcf, bed, [fa, fai]]
        .map { meta, manifest, bam, bai, vcf, bed, fa_list ->
            [ meta, manifest, [bam, bai, vcf], bed, fa_list ]
        }

    FLAIR_VARIANTS (
        ch_flair_inputs,
        ch_genome.map { pair -> pair[1] }.first(), // shared reference -> single value channel (broadcast)
        ch_genome.map { pair -> pair[2] }.first(),
        ch_gtf.first()
    )
    ch_versions = ch_versions.mix(FLAIR_VARIANTS.out.versions)

    emit:
    variants = FLAIR_VARIANTS.out.variants
    versions = ch_versions
}

process CREATE_MANIFEST {
    tag "$meta.id"
    label 'process_single'
    executor 'local'

    conda "conda-forge::coreutils=9.5"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/ubuntu:24.04' :
        'quay.io/biocontainers/ubuntu:24.04' }"

    input:
    tuple val(meta), path(bam), path(vcf)
    
    output:
    tuple val(meta), path("*.tsv"), emit: manifest
    
    script:
    """
    echo "${meta.id}\t${bam}\t${vcf}" > ${meta.id}.manifest.tsv
    """
}

process FILTER_FASTA {
    tag "$meta.id"
    label 'process_low'
    
    conda "bioconda::samtools=1.17"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/samtools:1.17--h00cdaf9_0' :
        'biocontainers/samtools:1.17--h00cdaf9_0' }"

    input:
    tuple val(meta), path(fasta), path(bed)

    output:
    tuple val(meta), path("*.filtered.fa"), emit: fasta
    path "versions.yml"                   , emit: versions

    script:
    """
    # Extract isoform IDs from BED (column 4)
    awk '{print \$4}' ${bed} | sort | uniq > ids.txt
    
    # Filter FASTA
    awk 'NR==FNR{ids[\$1]; next} /^>/{header=substr(\$1,2); keep=(header in ids)} keep' ids.txt ${fasta} > ${meta.id}.filtered.fa
    
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        awk: \$(awk --version | head -n 1 | sed 's/GNU Awk //; s/, API.*//')
    END_VERSIONS
    """
}
