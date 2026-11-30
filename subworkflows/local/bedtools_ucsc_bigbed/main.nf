/*
 * Convert BAM to BigBed
 *
 * Uses the official nf-core modules (bedtools/bamtobed, bedtools/sort, ucsc/bedtobigbed).
 * The BEDTOOLS_BAMTOBED process is aliased so that its ext.args ('-bed12 -cigar') do not
 * clash with the flair_bam2bed_identify_collapse subworkflow, which uses the same module with '-bed12'.
 */

include { BEDTOOLS_BAMTOBED as BEDTOOLS_BAMTOBED_BB } from '../../../modules/nf-core/bedtools/bamtobed/main'
include { BEDTOOLS_SORT                             } from '../../../modules/nf-core/bedtools/sort/main'
include { UCSC_BEDTOBIGBED                          } from '../../../modules/nf-core/ucsc/bedtobigbed/main'

workflow BEDTOOLS_UCSC_BIGBED {
    take:
    ch_sortbam // channel: [ val(meta), sizes, is_transcripts, bam, bai ]

    main:
    /*
     * Convert BAM to BED12
     */
    BEDTOOLS_BAMTOBED_BB ( ch_sortbam.map { meta, sizes, is_transcripts, bam, bai -> [ meta, bam ] } )
    ch_bed = BEDTOOLS_BAMTOBED_BB.out.bed

    /*
     * bedToBigBed requires the input BED to be sorted by chrom/start
     */
    BEDTOOLS_SORT ( ch_bed, [] )
    ch_sorted_bed = BEDTOOLS_SORT.out.sorted

    /*
     * Convert sorted BED12 to BigBED
     * Keep sizes keyed with the sorted BED (joined by meta) so the two input
     * channels of UCSC_BEDTOBIGBED pair deterministically.
     */
    ch_bigbed_input = ch_sortbam
        .map { meta, sizes, is_transcripts, bam, bai -> [ meta, sizes ] }
        .join(ch_sorted_bed)                    // [meta, sizes, bed]
    UCSC_BEDTOBIGBED (
        ch_bigbed_input.map { meta, sizes, bed -> [ meta, bed ] },
        ch_bigbed_input.map { meta, sizes, bed -> sizes },
        []
    )
    ch_bigbed = UCSC_BEDTOBIGBED.out.bigbed

    // BEDTOOLS_BAMTOBED_BB emits a topic-style versions tuple (used by the flair_bam2bed_identify_collapse
    // subworkflow); the main workflow expects path-style versions.yml files, so the bedtools
    // version is taken from BEDTOOLS_SORT (same tool, path-style emit) instead.
    bedtools_version      = BEDTOOLS_SORT.out.versions
    bed12tobigbed_version = UCSC_BEDTOBIGBED.out.versions

    emit:
    bedtools_version      = bedtools_version
    ch_bigbed             = ch_bigbed
    bed12tobigbed_version = bed12tobigbed_version
}
