/*
 * Structural variant calling
 */

include { SNIFFLES       } from '../../../modules/nf-core/sniffles/main'
include { CUTESV         } from '../../../modules/nf-core/cutesv/main'
include { BCFTOOLS_SORT as CUTESV_SORT_VCF      } from '../../../modules/nf-core/bcftools/sort/main'
include { TABIX_BGZIP as CUTESV_BGZIP_VCF       } from '../../../modules/nf-core/tabix/bgzip/main'
include { TABIX_TABIX as CUTESV_TABIX_VCF       } from '../../../modules/nf-core/tabix/tabix/main'


workflow STRUCTURAL_VARIANT_CALLING {

    take:
    ch_view_sortbam // [meta, sizes, is_transcripts, bam, bai]
    ch_fasta        // channel of fasta paths
    _ch_fai

    main:
    ch_sv_calls_vcf     = channel.empty()
    ch_sv_calls_tbi     = channel.empty()
    ch_versions         = channel.empty()

    /*
     * Call structural variants with sniffles
     */
    if (params.structural_variant_caller == 'sniffles') {

        /*
         * Call structural variants with sniffles (outputs indexed vcf.gz)
         */
        SNIFFLES(
            ch_view_sortbam.map { it -> [ it[0], it[3], it[4] ] },
            ch_fasta.map { it -> [ [id: 'ref'], it ] },
            [ [:], [] ], // tandem_file
            true,        // vcf_output
            false        // snf_output
        )
        ch_sv_calls_vcf = SNIFFLES.out.vcf
        ch_sv_calls_tbi = SNIFFLES.out.tbi
        ch_versions = ch_versions.mix(SNIFFLES.out.versions)

    } else if (params.structural_variant_caller == 'cutesv') {

        /*
        * Call structural variants with cutesv
        */
        CUTESV(
            ch_view_sortbam.map { it -> [ it[0], it[3], it[4] ] },
            ch_fasta.map { it -> [ [id: 'ref'], it ] }
        )
        ch_versions = ch_versions.mix(CUTESV.out.versions)

        /*
         * Sort structural variants with bcftools
         */
        CUTESV_SORT_VCF( CUTESV.out.vcf )
        ch_sv_calls_vcf = CUTESV_SORT_VCF.out.vcf
        ch_versions = ch_versions.mix(CUTESV_SORT_VCF.out.versions)

        /*
         * Zip cutesv vcf.gz
         */
        CUTESV_TABIX_VCF( ch_sv_calls_vcf )
        ch_sv_calls_tbi  = CUTESV_TABIX_VCF.out.tbi
        ch_versions = ch_versions.mix(CUTESV_TABIX_VCF.out.versions)
    }

    emit:
    ch_sv_calls_vcf = ch_sv_calls_vcf
    ch_sv_calls_tbi = ch_sv_calls_tbi
    ch_versions     = ch_versions
}
