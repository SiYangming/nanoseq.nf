/*
 * Convert BAM to BigWig
 *
 * Uses the official nf-core modules (bedtools/genomecov, ucsc/bedgraphtobigwig).
 * The BEDTOOLS_GENOMECOV process is aliased so that its ext.args ('-split -bg') do not
 * clash with other uses of the same module.
 */

include { BEDTOOLS_GENOMECOV as BEDTOOLS_GENOMECOV_BW } from '../../../modules/nf-core/bedtools/genomecov/main'
include { UCSC_BEDGRAPHTOBIGWIG                      } from '../../../modules/nf-core/ucsc/bedgraphtobigwig/main'

workflow BEDTOOLS_UCSC_BIGWIG {
    take:
    ch_sortbam // channel: [ val(meta), sizes, is_transcripts, bam, bai ]

    main:
    /*
     * Convert BAM to BEDGraph (-split -bg via ext.args; sorted internally)
     */
    ch_genomecov_input = ch_sortbam.map { meta, sizes, is_transcripts, bam, bai -> [ meta, bam, 1 ] }
    ch_genomecov_sizes = ch_sortbam.map { meta, sizes, is_transcripts, bam, bai -> sizes }
    BEDTOOLS_GENOMECOV_BW ( ch_genomecov_input, ch_genomecov_sizes, 'bedGraph', true )
    ch_bedgraph = BEDTOOLS_GENOMECOV_BW.out.genomecov

    /*
     * Convert BEDGraph to BigWig
     * Keep sizes keyed with the BEDGraph (joined by meta) so the two input
     * channels of UCSC_BEDGRAPHTOBIGWIG pair deterministically.
     */
    ch_bigwig_input = ch_sortbam
        .map { meta, sizes, is_transcripts, bam, bai -> [ meta, sizes ] }
        .join(ch_bedgraph)                          // [meta, sizes, bedgraph]
    UCSC_BEDGRAPHTOBIGWIG (
        ch_bigwig_input.map { meta, sizes, bedgraph -> [ meta, bedgraph ] },
        ch_bigwig_input.map { meta, sizes, bedgraph -> sizes }
    )
    ch_bigwig = UCSC_BEDGRAPHTOBIGWIG.out.bigwig

    bedtools_version         = BEDTOOLS_GENOMECOV_BW.out.versions
    bedgraphtobigwig_version = UCSC_BEDGRAPHTOBIGWIG.out.versions

    emit:
    ch_bigwig                = ch_bigwig
    bedtools_version         = bedtools_version
    bedgraphtobigwig_version = bedgraphtobigwig_version
}
