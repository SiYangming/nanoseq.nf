/*
 * Alignment with MINIMAP2
 */

include { MINIMAP2_INDEX } from '../../../modules/nf-core/minimap2/index/main'
include { MINIMAP2_ALIGN } from '../../../modules/nf-core/minimap2/align/main'

workflow ALIGN_MINIMAP2 {
    take:
    ch_fasta_index // channel: [ fasta, sizes, gtf, bed, is_transcripts, annotation_str ]
    ch_fastq       // channel: [ meta, fastq, fasta, gtf, is_transcripts, annotation_str ]

    main:
    /*
     * Create genome/transcriptome index
     */
    ch_fasta_index
        .map { fasta, sizes, gtf, bed, is_transcripts, annotation_str ->
            [ [ id: fasta.baseName, is_transcripts: is_transcripts, bed: bed ], fasta ]
        }
        .unique()
        .set { ch_index_input }
    MINIMAP2_INDEX ( ch_index_input )
    ch_index         = MINIMAP2_INDEX.out.index // [meta, mmi]
    minimap2_version = MINIMAP2_INDEX.out.versions

    /*
     * Map reads with MINIMAP2
     * bam_format=true -> minimap2 -a | samtools sort, outputs sorted BAM + index
     * meta2 carries is_transcripts / bed for per-reference ext.args
     */
    ch_index
        .combine(ch_fastq)
        .map { it -> [ it[2], it[3], it[0], it[1] ] } // [meta, reads, meta2, mmi] (combine flattens tuples)
        .set { ch_align_input }

    MINIMAP2_ALIGN (
        ch_align_input.map { it -> [ it[0], it[1] ] }, // [meta, reads]
        ch_align_input.map { it -> [ it[2], it[3] ] }, // [meta2, mmi]
        true,  // bam_format
        'bai', // bam_index_extension
        false, // cigar_paf_format
        false  // cigar_bam
    )
    ch_align_bam = ch_fastq
        .map { meta, fastq, fasta, gtf, is_transcripts, annotation_str -> [ fasta, meta ] }
        .join( ch_fasta_index.map { fasta, sizes, gtf, bed, is_transcripts, annotation_str -> [ fasta, sizes, is_transcripts ] } )
        .map { fasta, meta, sizes, is_transcripts -> [ meta, sizes, is_transcripts ] }
        .join( MINIMAP2_ALIGN.out.bam.join(MINIMAP2_ALIGN.out.index) ) // [meta, sizes, is_transcripts, bam, bai]

    emit:
    ch_index         = ch_index
    minimap2_version = minimap2_version.mix(MINIMAP2_ALIGN.out.versions)
    ch_align_bam     = ch_align_bam
}
