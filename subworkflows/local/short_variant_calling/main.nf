/*
 * Short variant calling test
 */

include { MEDAKA_VARIANT                        } from '../../../modules/local/medaka/variant/main'
include { TABIX_BGZIP as MEDAKA_BGZIP_VCF       } from '../../../modules/nf-core/tabix/bgzip/main'
include { TABIX_TABIX as MEDAKA_TABIX_VCF       } from '../../../modules/nf-core/tabix/tabix/main'
include { DEEPVARIANT_RUNDEEPVARIANT            } from '../../../modules/nf-core/deepvariant/rundeepvariant/main'
include { PEPPER_MARGIN_DEEPVARIANT             } from '../../../modules/local/pepper_margin_deepvariant/main'

workflow SHORT_VARIANT_CALLING {

    take:
    ch_view_sortbam // [meta, sizes, is_transcripts, bam, bai]
    ch_fasta        // channel of fasta paths
    ch_fai          // channel of fai paths

    main:
    ch_short_calls_vcf              = channel.empty()
    ch_short_calls_vcf_tbi          = channel.empty()
    ch_short_calls_gvcf             = channel.empty()
    ch_short_calls_gvcf_tbi         = channel.empty()
    ch_versions                     = channel.empty()

    /*
     * Call short variants
     */
    if (params.variant_caller == 'medaka') {

        /*
         * Call short variants with medaka
         */
        MEDAKA_VARIANT( ch_view_sortbam, ch_fasta )
        ch_versions = ch_versions.mix(MEDAKA_VARIANT.out.versions)

        /*
         * Zip medaka vcf
         */
        MEDAKA_BGZIP_VCF( MEDAKA_VARIANT.out.vcf )
        ch_short_calls_vcf  = MEDAKA_BGZIP_VCF.out.output
        ch_versions = ch_versions.mix(MEDAKA_BGZIP_VCF.out.versions)

        /*
         * Index medaka vcf.gz
         */
        MEDAKA_TABIX_VCF( ch_short_calls_vcf )
        ch_short_calls_vcf_tbi  = MEDAKA_TABIX_VCF.out.tbi
        ch_versions = ch_versions.mix(MEDAKA_TABIX_VCF.out.versions)

    } else if (params.variant_caller == 'deepvariant') {

        /*
         * Call variants with deepvariant (outputs vcf/gvcf already indexed)
         */
        DEEPVARIANT_RUNDEEPVARIANT(
            ch_view_sortbam.map { it -> [ it[0], it[3], it[4], [] ] },
            ch_fasta.map { it -> [ [id: 'ref'], it ] },
            ch_fai.map   { it -> [ [id: 'ref'], it ] },
            [ [:], [] ], // gzi
            [ [:], [] ]  // par_bed
        )
        ch_short_calls_vcf      = DEEPVARIANT_RUNDEEPVARIANT.out.vcf
        ch_short_calls_vcf_tbi  = DEEPVARIANT_RUNDEEPVARIANT.out.vcf_index
        ch_short_calls_gvcf     = DEEPVARIANT_RUNDEEPVARIANT.out.gvcf
        ch_short_calls_gvcf_tbi = DEEPVARIANT_RUNDEEPVARIANT.out.gvcf_index
        ch_versions = ch_versions.mix(DEEPVARIANT_RUNDEEPVARIANT.out.versions)

    } else {

        /*
         * Call variants with pepper_margin_deepvariant (automatic zip + index, docker + singularity only)
         */
        PEPPER_MARGIN_DEEPVARIANT( ch_view_sortbam, ch_fasta, ch_fai )
        ch_short_calls_vcf = PEPPER_MARGIN_DEEPVARIANT.out.vcf
        ch_short_calls_vcf_tbi = PEPPER_MARGIN_DEEPVARIANT.out.tbi
        ch_versions = ch_versions.mix(PEPPER_MARGIN_DEEPVARIANT.out.versions)
    }

    emit:
    ch_short_calls_vcf
    ch_short_calls_vcf_tbi
    ch_short_calls_gvcf
    ch_short_calls_gvcf_tbi
    ch_versions
}
