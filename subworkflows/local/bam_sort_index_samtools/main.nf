/*
 * Sort, index BAM file and run samtools stats, flagstat and idxstats
 */

include { SAMTOOLS_VIEW        } from '../../../modules/nf-core/samtools/view/main'
include { SAMTOOLS_SORT_INDEX  } from '../samtools_sort_index/main'
include { BAM_STATS_SAMTOOLS   } from '../../nf-core/bam_stats_samtools/main'

workflow BAM_SORT_INDEX_SAMTOOLS {
    take:
    ch_sam // channel: [ meta, sizes, is_transcripts, sam ] OR [ meta, sizes, is_transcripts, bam, bai ]
    call_variants
    ch_fasta
    sorted_bam_input // val: true when input is already a sorted + indexed BAM (minimap2)

    main:
    if ( sorted_bam_input ) {
        // minimap2 already outputs a sorted + indexed BAM -> use as-is
        ch_view_sortbam = ch_sam.map { it -> [ it[0], it[1], it[2], it[3], it[4] ] }
    } else {
        /*
         * Sam to bam conversion
         */
        SAMTOOLS_VIEW ( ch_sam.map { it -> [ it[0], it[3], [] ] }, [ [:], [], [] ], [ [:], [] ], [ [:], [] ], '' )

        /*
         * SUBWORKFLOW: Sort and index the converted BAM
         */
        SAMTOOLS_SORT_INDEX ( SAMTOOLS_VIEW.out.bam )
        ch_view_sortbam = ch_sam
            .map { it -> [ it[0], it[1], it[2] ] }
            .join( SAMTOOLS_SORT_INDEX.out.bam_bai ) // [meta, sizes, is_transcripts, bam, bai]
    }

    /*
     * SUBWORKFLOW: Create stats using samtools
     */
    BAM_STATS_SAMTOOLS ( ch_view_sortbam.map { it -> [ it[0], it[3], it[4] ] }, ch_fasta )
    BAM_STATS_SAMTOOLS.out.stats
        .join ( BAM_STATS_SAMTOOLS.out.idxstats )
        .join ( BAM_STATS_SAMTOOLS.out.flagstat )
        .map  { row -> [ row[1], row[2], row[3] ] }
        .set  { sortbam_stats_multiqc }

    if ( sorted_bam_input ) {
        samtools_versions = BAM_STATS_SAMTOOLS.out.versions
    } else {
        samtools_versions = SAMTOOLS_VIEW.out.versions
            .mix(SAMTOOLS_SORT_INDEX.out.versions)
            .mix(BAM_STATS_SAMTOOLS.out.versions)
    }

    emit:
    sortbam            = ch_view_sortbam
    sortbam_stats_multiqc = sortbam_stats_multiqc
    samtools_versions  = samtools_versions
}
