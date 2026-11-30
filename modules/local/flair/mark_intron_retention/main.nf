process FLAIR_MARKINTRONRETENTION {
    tag "$meta.id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/flair:3.0.1--pyhdfd78af_0' :
        'quay.io/biocontainers/flair:3.0.1--pyhdfd78af_0' }"

    input:
    tuple val(meta), path(bed)

    output:
    tuple val(meta), path("*_isoforms.bed"), emit: isoforms_bed
    tuple val(meta), path("*_introns.txt") , emit: introns_txt
    path "versions.yml"                    , emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    python3 -m flair.mark_intron_retention \\
        $bed \\
        ${prefix}_isoforms.bed \\
        ${prefix}_introns.txt
    # sort the intron list for deterministic output (the script iterates over a set)
    sort -o ${prefix}_introns.txt ${prefix}_introns.txt

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        flair: \$(flair --version | sed 's/flair //')
    END_VERSIONS
    """
}
