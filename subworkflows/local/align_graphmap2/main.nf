/*
 * Alignment with GRAPHMAP2
 */

include { GRAPHMAP2_INDEX } from '../../../modules/nf-core/graphmap2/index/main'
include { GRAPHMAP2_ALIGN } from '../../../modules/nf-core/graphmap2/align/main'

workflow ALIGN_GRAPHMAP2 {
    take:
    ch_fasta_index // channel: [ fasta, sizes, gtf, bed, is_transcripts, annotation_str ]
    ch_fastq       // channel: [ meta, fastq, fasta, gtf, is_transcripts, annotation_str ]

    main:
    /*
     * Create genome/transcriptome index
     */
    ch_fasta_index
        .map { fasta, sizes, gtf, bed, is_transcripts, annotation_str ->
            [ fasta.name, fasta, gtf, is_transcripts ]
        }
        .unique()
        .set { ch_ref_meta } // [key, fasta, gtf, is_transcripts]
    GRAPHMAP2_INDEX ( ch_ref_meta.map { it -> it[1] } )
    graphmap2_version = GRAPHMAP2_INDEX.out.versions

    // Pair each gmidx with its reference fasta / gtf / is_transcripts
    ch_ref = ch_ref_meta.join(
        GRAPHMAP2_INDEX.out.index.map { gmidx -> [ gmidx.name.replace('.gmidx',''), gmidx ] }
    ) // [key, fasta, gtf, is_transcripts, gmidx]

    /*
     * Map reads with GRAPHMAP2
     * meta is enriched with is_transcripts / gtf for per-reference ext.args,
     * then stripped back to the original [id] map in the emit.
     */
    ch_ref
        .combine(ch_fastq)
        .map { it -> [ it[5] + [ is_transcripts: it[3], gtf: it[2] ], it[6], it[1], it[4] ] }
        .set { ch_align_input } // [meta, reads, fasta, gmidx] (combine flattens tuples)

    GRAPHMAP2_ALIGN (
        ch_align_input.map { it -> [ it[0], it[1] ] },
        ch_align_input.map { it -> it[2] },
        ch_align_input.map { it -> it[3] }
    )

    ch_align_sam = ch_fastq
        .map { meta, fastq, fasta, gtf, is_transcripts, annotation_str -> [ fasta, meta ] }
        .join( ch_fasta_index.map { fasta, sizes, gtf, bed, is_transcripts, annotation_str -> [ fasta, sizes, is_transcripts ] } )
        .map { fasta, meta, sizes, is_transcripts -> [ meta, sizes, is_transcripts ] }
        .join( GRAPHMAP2_ALIGN.out.sam.map { meta, sam -> [ meta.findAll { k, v -> k == 'id' }, sam ] } ) // [meta, sizes, is_transcripts, sam]

    emit:
    ch_index         = ch_ref
    graphmap2_version = graphmap2_version
    ch_align_sam     = ch_align_sam
}
