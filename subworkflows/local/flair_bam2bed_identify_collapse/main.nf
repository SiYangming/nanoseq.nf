//
// FLAIR isoform-collapse backend from a genome-aligned BAM
//
// Implements the classic FLAIR collapse backend:
//   1. BEDTOOLS_BAMTOBED          : genome-aligned BAM  -> BED12
//   2. FLAIR_IDENTIFYGENEISOFORM  : BED12 + GTF         -> annotated BED12 (isoform
//                                   names renamed to gene/transcript ids, or to the
//                                   chromosome position when no annotation matches)
//   3. FLAIR_COLLAPSE             : annotated BED12 + genome + GTF + reads
//                                   -> collapsed consensus isoforms (BED/GTF/FA)
//

include { BEDTOOLS_BAMTOBED         } from '../../../modules/nf-core/bedtools/bamtobed/main'
include { FLAIR_IDENTIFYGENEISOFORM } from '../../../modules/local/flair/identify_gene_isoform/main'
include { FLAIR_COLLAPSE            } from '../../../modules/local/flair/collapse/main'

workflow FLAIR_BAM2BED_IDENTIFY_COLLAPSE {

    take:
    ch_bam      // channel: [ val(meta), bam, bai ] genome-aligned
    ch_genome   // channel: [ val(meta), genome ]
    ch_gtf      // channel: [ val(meta), gtf ]
    ch_reads    // channel: [ val(meta), reads ]

    main:
    ch_versions = channel.empty()

    /*
     * 1. BAM -> BED12
     */
    BEDTOOLS_BAMTOBED ( ch_bam.map { meta, bam, bai -> [ meta, bam ] } )
    ch_versions = ch_versions.mix(BEDTOOLS_BAMTOBED.out.versions_bedtools)

    /*
     * 2. BED12 + GTF -> annotated BED12
     */
    FLAIR_IDENTIFYGENEISOFORM ( BEDTOOLS_BAMTOBED.out.bed, ch_gtf )
    ch_versions = ch_versions.mix(FLAIR_IDENTIFYGENEISOFORM.out.versions_flair)

    /*
     * 3. annotated BED12 -> collapsed consensus isoforms
     */
    FLAIR_COLLAPSE ( ch_reads, FLAIR_IDENTIFYGENEISOFORM.out.annotated_bed, ch_genome, ch_gtf )
    ch_versions = ch_versions.mix(FLAIR_COLLAPSE.out.versions_flair)

    emit:
    isoforms_bed = FLAIR_COLLAPSE.out.isoforms_bed   // channel: [ val(meta), bed ]
    isoforms_gtf = FLAIR_COLLAPSE.out.isoforms_gtf   // channel: [ val(meta), gtf ]
    isoforms_fa  = FLAIR_COLLAPSE.out.isoforms_fa    // channel: [ val(meta), fasta ]
    versions     = ch_versions                       // channel: [ path(versions.yml) ]
}
