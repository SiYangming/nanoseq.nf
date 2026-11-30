process FLAIR_IDENTIFYGENEISOFORM {
    tag "$meta.id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/flair:3.0.1--pyhdfd78af_0' :
        'quay.io/biocontainers/flair:3.0.1--pyhdfd78af_0' }"

    input:
    tuple val(meta), path(bed)
    tuple val(meta2), path(gtf)

    output:
    tuple val(meta), path("${prefix}.annotated.bed"), emit: annotated_bed
    tuple val("${task.process}"), val('flair'), eval("flair --version | sed 's/flair //'"), topic: versions, emit: versions_flair

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    identify_gene_isoform \\
        ${bed} \\
        ${gtf} \\
        ${prefix}.annotated.bed \\
        $args

    # identify_gene_isoform drops the trailing commas in the blockSizes/blockStarts
    # columns; restore them so downstream FLAIR scripts (collapse) can parse the BED12.
    awk -F'\\t' 'BEGIN{OFS="\\t"} { if (\$11 !~ /,\$/) \$11=\$11","; if (\$12 !~ /,\$/) \$12=\$12","; print }' \\
        ${prefix}.annotated.bed > ${prefix}.annotated.bed.tmp \\
        && mv ${prefix}.annotated.bed.tmp ${prefix}.annotated.bed
    """
}
