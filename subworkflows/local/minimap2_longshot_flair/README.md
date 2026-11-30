# minimap2_longshot_flair

A subworkflow to call variants with Longshot and run Flair variants for isoform-level variant calling, supporting reuse of a pre-computed genome BAM.

## Introduction

This subworkflow implements the pipeline logic corresponding to:
1. (Optional) Align reads to reference genome using `minimap2` — only when no pre-computed genome BAM is provided.
2. Align reads to the transcriptome (isoforms fasta) using `minimap2`.
3. Call SNVs using `longshot` on the genome BAM.
4. Create a manifest file linking the transcriptome BAM and VCF.
5. Call variants/isoforms using `flair variants`.

## Usage

```groovy
include { MINIMAP2_LONGSHOT_FLAIR } from '../subworkflows/local/minimap2_longshot_flair/main'

workflow {
    // Define inputs
    ch_reads = ...              // [ [meta], reads ]
    ch_genome = ...             // [ [meta], fasta, fai ]
    ch_isoforms_fa = ...        // [ [meta], fasta ]
    ch_isoforms_bed = ...       // [ [meta], bed ]
    ch_gtf = ...                // [ gtf ]
    ch_genome_bam = ...         // [ [meta], bam, bai ] or Channel.empty()

    MINIMAP2_LONGSHOT_FLAIR (
        ch_reads,
        ch_genome,
        ch_isoforms_fa,
        ch_isoforms_bed,
        ch_gtf,
        ch_genome_bam
    )
}
```

## Inputs

* `ch_reads`: Channel containing read files.
* `ch_genome`: Channel containing reference genome and index.
* `ch_isoforms_fa`: Channel containing isoforms FASTA.
* `ch_isoforms_bed`: Channel containing isoforms BED.
* `ch_gtf`: Channel containing GTF annotation.
* `ch_genome_bam`: **Optional** channel containing a pre-computed genome-aligned BAM (with index). Pass `Channel.empty()` to run `minimap2` internally.

## BAM reuse behaviour

* If `ch_genome_bam` is not empty, the provided BAM is reused directly for `longshot` (no minimap2 genome alignment is performed).
* If `ch_genome_bam` is `Channel.empty()`, reads are aligned to the genome with `minimap2` inside this subworkflow.

## Outputs

* `variants`: VCF file containing called variants from Flair.
* `versions`: File containing software versions.

## Tests

Run the test suite:

```bash
nf-test test subworkflows/minimap2_longshot_flair/tests/main.nf.test
```
