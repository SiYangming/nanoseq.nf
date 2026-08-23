/*
 * FastQ QC with NanoPlot and fastqc
 */

include { NANOPLOT     } from '../../../modules/nf-core/nanoplot/main'
include { FASTQC       } from '../../../modules/nf-core/fastqc/main'

workflow QCFASTQ_NANOPLOT_FASTQC {
    take:
    ch_fastq
    skip_nanoplot
    skip_fastqc

    main:
    ch_fastq
        .map { row -> [ row[0], row[1] ] }
        .set { ch_fastq }

    /*
     * FastQ QC using NanoPlot
     */
    nanoplot_png     = channel.empty()
    nanoplot_html    = channel.empty()
    nanoplot_txt     = channel.empty()
    nanoplot_log     = channel.empty()
    nanoplot_version = channel.empty()
    if (!skip_nanoplot){
        NANOPLOT ( ch_fastq )
        //nanoplot_png     = NANOPLOT.out.png
        nanoplot_html    = NANOPLOT.out.html
        nanoplot_txt     = NANOPLOT.out.txt
        nanoplot_log     = NANOPLOT.out.log
        nanoplot_version = NANOPLOT.out.versions
    }

    /*
     * FastQ QC using FASTQC
     */
    fastqc_zip     = channel.empty()
    fastqc_html    = channel.empty()
    fastqc_multiqc = channel.empty()
    fastqc_version = channel.empty()
    if (!skip_fastqc){
        FASTQC ( ch_fastq )
        fastqc_zip     = FASTQC.out.zip
        fastqc_html    = FASTQC.out.html
        fastqc_zip
            .map { row -> [ row[1] ] }
            .set { fastqc_zip_only }
        fastqc_html
            .map { row -> [ row[1] ] }
            .set { fastqc_html_only }
        fastqc_multiqc = fastqc_multiqc.mix( fastqc_zip_only, fastqc_html_only )
//       fastqc_version = FASTQC.out.versions
    }

    emit:
    nanoplot_png     = nanoplot_png
    nanoplot_html    = nanoplot_html
    nanoplot_txt     = nanoplot_txt
    nanoplot_log     = nanoplot_log
    nanoplot_version = nanoplot_version

    fastqc_zip     = fastqc_zip
    fastqc_html    = fastqc_html
    fastqc_version = fastqc_version
    fastqc_multiqc = fastqc_multiqc
}
