/*
 * Prepare genome/transcriptome before alignment
 */

include { GET_CHROM_SIZES  } from '../../../modules/local/get_chrom_sizes/main'
include { GTF2BED          } from '../../../modules/local/gtf2bed/main'
include { SAMTOOLS_FAIDX   } from '../../../modules/nf-core/samtools/faidx/main'

workflow PREPARE_GENOME {
    take:
    ch_fastq

    main:
    // Get unique list of all fasta files
    ch_fastq
        .filter { row -> row[2] }
        .map { row -> [ row[2], row[5].toString() ] }  // [ fasta, annotation_str ]
        .unique()
        .set { ch_fastq_sizes }

    /*
     * Make chromosome sizes file
     */
    GET_CHROM_SIZES ( ch_fastq_sizes )
    ch_chrom_sizes = GET_CHROM_SIZES.out.sizes
    samtools_version = GET_CHROM_SIZES.out.versions

    // Get unique list of all gtf files
    ch_fastq
        .filter { row -> row[3] }
        .map { row -> [ row[3], row[5] ] }  // [ gtf, annotation_str ]
        .unique()
        .set { ch_fastq_gtf }

    /*
     * Convert GTF to BED12
     */
    GTF2BED ( ch_fastq_gtf )
    ch_gtf_bed = GTF2BED.out.gtf_bed
    gtf2bed_version = GTF2BED.out.versions

    ch_chrom_sizes
        .join(ch_gtf_bed, by: 1, remainder:true)
        .map { row -> [ row[1], row[2], row[0] ] }
        .combine(ch_fastq)
        .flatten()
        .collate(9)
        .map { row -> [ row[5], row[0], row[6], row[1], row[7], row[8] ]} // [ fasta, sizes, gtf, bed, is_transcripts, annotation_str ]
        .unique()
        .set { ch_fasta_index }

    /*
     * Convert GTF to BED12
     */
    ch_fastq
        .filter { row -> row[2] }
        .map { row -> [ row[0], row[2] ] }  // [ gtf, annotation_str ]
        .unique()
        .set { ch_fasta }

    SAMTOOLS_FAIDX ( ch_fasta )
    ch_fai = SAMTOOLS_FAIDX.out.fai

    emit:
    ch_fasta       = ch_fasta
    ch_fai         = ch_fai
    ch_fasta_index = ch_fasta_index
    ch_gtf_bed     = ch_gtf_bed
    samtools_version = samtools_version
    gtf2bed_version  = gtf2bed_version
}
