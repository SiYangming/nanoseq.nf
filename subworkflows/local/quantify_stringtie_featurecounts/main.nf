/*
 * Transcript Discovery and Quantification with StringTie2 and FeatureCounts
 */

include { STRINGTIE_STRINGTIE    } from '../../../modules/nf-core/stringtie/stringtie/main'
include { STRINGTIE_MERGE       } from '../../../modules/nf-core/stringtie/merge/main'
include { SUBREAD_FEATURECOUNTS as SUBREAD_FEATURECOUNTS_GENE       } from '../../../modules/nf-core/subread/featurecounts/main'
include { SUBREAD_FEATURECOUNTS as SUBREAD_FEATURECOUNTS_TRANSCRIPT } from '../../../modules/nf-core/subread/featurecounts/main'

workflow QUANTIFY_STRINGTIE_FEATURECOUNTS {
    take:
    ch_sample
    ch_sortbam

    main:

    ch_sample
        .map  { row -> [ row[0], row[2], row[3] ] }
        .join ( ch_sortbam )
        .set  { ch_sample }

    ch_annotation_gtf = ch_sample.map { meta, fasta, gtf, bam -> gtf }.unique()

    /*
     * Novel isoform detection with StringTie (long-read mode, -L via ext.args)
     */
    STRINGTIE_STRINGTIE ( ch_sample.map { meta, fasta, gtf, bam -> [ meta, bam ] }, ch_annotation_gtf )
    ch_stringtie_gtf   = STRINGTIE_STRINGTIE.out.transcript_gtf
    stringtie2_version = STRINGTIE_STRINGTIE.out.versions

    /*
     * Merge isoforms across samples called by StringTie
     */
    STRINGTIE_MERGE ( ch_stringtie_gtf.map { meta, gtf -> gtf }.collect(), ch_annotation_gtf )
    ch_stringtie_merged_gtf = STRINGTIE_MERGE.out.gtf

    /*
     * Gene and transcript quantification with featureCounts (two runs)
     */
    ch_fc_input = ch_annotation_gtf
        .combine( ch_sample.map { meta, fasta, gtf, bam -> bam }.collect() )
        .map { gtf, bams -> [ [ id: 'stringtie', single_end: true, strandedness: 'unstranded' ], bams, gtf ] } // [meta, bams, annotation]

    SUBREAD_FEATURECOUNTS_GENE ( ch_fc_input )
    SUBREAD_FEATURECOUNTS_TRANSCRIPT ( ch_fc_input )
    ch_gene_counts                   = SUBREAD_FEATURECOUNTS_GENE.out.counts
    ch_transcript_counts             = SUBREAD_FEATURECOUNTS_TRANSCRIPT.out.counts
    featurecounts_gene_multiqc       = SUBREAD_FEATURECOUNTS_GENE.out.summary
    featurecounts_transcript_multiqc = SUBREAD_FEATURECOUNTS_TRANSCRIPT.out.summary
    featurecounts_version            = SUBREAD_FEATURECOUNTS_GENE.out.versions.mix(SUBREAD_FEATURECOUNTS_TRANSCRIPT.out.versions)

    emit:
    ch_stringtie_gtf   = ch_stringtie_gtf
    ch_stringtie_merged_gtf = ch_stringtie_merged_gtf
    ch_gene_counts     = ch_gene_counts
    ch_transcript_counts = ch_transcript_counts
    featurecounts_gene_multiqc = featurecounts_gene_multiqc
    featurecounts_transcript_multiqc = featurecounts_transcript_multiqc
    stringtie2_version = stringtie2_version
    featurecounts_version = featurecounts_version
}
