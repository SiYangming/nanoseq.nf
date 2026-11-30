process FLAIR_COMBINE {
    tag "$meta.id"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/flair:3.0.1--pyhdfd78af_0' :
        'quay.io/biocontainers/flair:3.0.1--pyhdfd78af_0' }"

    input:
    tuple val(meta), path(manifest), path(input_files)

    output:
    tuple val(meta), path("*.bed"), emit: bed
    tuple val(meta), path("*.fa") , emit: fasta, optional: true
    tuple val("${task.process}"), val('flair'), eval("flair --version | sed 's/flair //'"), topic: versions, emit: versions_flair

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    flair combine \\
        -m $manifest \\
        -o ${prefix}.combined.bed \\
        $args
    """
}
