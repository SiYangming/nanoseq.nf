/*
 * Sort and index a BAM file
 */

include { SAMTOOLS_SORT  } from '../../../modules/nf-core/samtools/sort/main'
include { SAMTOOLS_INDEX } from '../../../modules/nf-core/samtools/index/main'

workflow SAMTOOLS_SORT_INDEX {
    take:
    ch_bam // channel: [ val(meta), [ bam ] ]

    main:
    SAMTOOLS_SORT ( ch_bam )
    SAMTOOLS_INDEX ( SAMTOOLS_SORT.out.bam )

    emit:
    bam_bai  = SAMTOOLS_SORT.out.bam.join(SAMTOOLS_INDEX.out.bai, by: [0]) // [meta, sorted.bam, bai]
    versions = SAMTOOLS_SORT.out.versions.mix(SAMTOOLS_INDEX.out.versions)
}
