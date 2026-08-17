# nf-core/nanoseq: Changelog

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## 3.1.1dev - [2026-08-17]

### `Added`

- **Server profile**: 新增 `server` profile 加载 `conf/server.config`（仿照 `circdna.nf` 构建），含 `local` executor（96 CPUs / 400 GB）、17 物种 `genomes` map（fasta + gtf，基于 PublicDB/reference）、Docker 引擎与 per-process 资源覆盖；`input`/`outdir` 通过命令行指定。

### `Fixed`

- **Lint 修复（70 errors + 103 warnings → 0）**:
  - 修复 `flair_pipeline` / `minimap2_longshot_flair` 的 include 路径（`../../` → `../../../`，文件位于 `subworkflows/local/<name>/` 子目录）
  - 重构 `workflows/nanoseq.nf`：顶层语句（参数校验、channel 初始化、`for` 循环、`onComplete`）全部移入 `workflow NANOSEQ` 块内；`for` 改 `each`；`isOffline()` 改用 `workflow.profile.contains('offline')`
  - `main.nf`：`WorkflowMain.initialise` 移入 `workflow NFCORE_NANOSEQ` 块
  - 模块修复：`pepper_margin_deepvariant` 顶层 `if/else` container 改三元表达式；`deepvariant` 的 conda 检查移入 script 块；删除 `jaffal`/`m6anet_inference` 非法的 `echo true` 指令；`short_variant_calling` 中非法的 `mix(version = ...)` 具名参数写法
  - 全流程 `Channel` → `channel`、隐式闭包 `it` 显式化、未用变量删除、多 emit 改具名形式（`name = value`）
- **Nextflow 26 配置兼容性**: 移除 `conf/modules.config` 中的顶层 `if` 混用（改为 `process {}` 内无条件 withName + `publishDir.enabled` 控制）、`nextflow.config` 中的顶层 `def check_max` / `def trace_timestamp` 函数定义（改用 `params.trace_report_suffix` 与内联闭包）、`igenomes` 条件 includeConfig（新增 `conf/igenomes_ignored.config`），使 `nextflow config` 在 Nextflow >=26 下可正常解析。
- **GPU 配置**: `deepvariant_gpu` 相关 `docker/singularity.runOptions` 从 `base.config` 顶层 `if` 迁移至新增的 `gpu` profile（`-profile gpu,docker`），保持 Nextflow 26 语法兼容。

## 3.1.1dev - [2026-08-16]

### `Added`

- **flair 模块整合**: 从 `bio.nf` 迁移 17 个 FLAIR 子模块（align/bam2bed/bed2sequence/collapse/combine/correct/diff_iso_usage/diffexp/diffsplice/fusion/gtf2bed/mark_intron_retention/plot_isoform_usage/predict_productivity/quantify/transcriptome/variants）至 `modules/local/flair/`，支持 ONT/PacBio 全长转录本 fastq 的比对、纠错、去冗余与差异分析。
- **longshot 模块**: 从 `bio.nf` 迁移 longshot 长读 SNV 检测模块至 `modules/local/longshot/`。
- **minimap2/align 模块**: 从 `bio.nf` 迁移 nf-core 标准版 `minimap2/align` 至 `modules/local/minimap2/align/`，供转录本比对与变异分析子流程使用。
- **子流程**: 新增 `subworkflows/local/flair_pipeline`（flair align → correct → collapse）与 `subworkflows/local/minimap2_longshot_flair`（minimap2 比对 → longshot 变异 → flair variants）。

## [3.1.0] - 2023-03-10

### Major enhancements

- Removed the `guppy` basecaller as distributing it via a docker image is a breach to EULA
- Bump minimum Nextflow version from 21.10.3 -> 21.10.3
- Update pipeline template to nf-core/tools `2.7.2`
- Update `bambu` version from `1.0.2` to `2.0.0`

### Parameters

- Removed `--flowcell` as `nanoseq` no longer supports basecalling
- Removed `--kit` as `nanoseq` no longer supports basecalling
- Removed `--guppy_config` as `nanoseq` no longer supports basecalling
- Removed `--guppy_model` as `nanoseq` no longer supports basecalling
- Removed `--guppy_gpu` as `nanoseq` no longer supports basecalling
- Removed `--guppy_gpu_runners` as `nanoseq` no longer supports basecalling
- Removed `--guppy_cpu_threads` as `nanoseq` no longer supports basecalling
- Removed `--output_demultiplex_fast5` as `nanoseq` no longer supports basecalling
- Removed `--skip_basecalling` as `nanoseq` no longer supports basecalling
- Removed `--skip_pycoqc` as `nanoseq` no longer supports basecalling

### Software dependencies

| Dependency           | Old version | New version |
| -------------------- | ----------- | ----------- |
| `bioconductor-bambu` | 2.0.0       | 3.0.8       |

## [3.0.0] - 2022-06-21

### Major enhancements

- Add DNA variant calling functionality
- Add RNA modification and fusion detection functionalities
- Add `demux_fast5` module to output demultiplexed fast5 files when `--output_demultiplex_fast5` is set
- Add `--trim_barcodes` in Guppy basecaller to trim the barcodes from output fastq
- Port pipeline to the updated Nextflow DSL2 syntax adopted on nf-core/modules
- Removed `--publish_dir_mode` as it is no longer required for the new syntax
- Bump minimum Nextflow version from 21.04.0 -> 21.10.3
- Update pipeline template to nf-core/tools `2.2`
- Update `bambu` version from `1.0.2` to `2.0.0`
- Update `multiqc` version from `1.10.1` to `1.11`

### Parameters

- Added `--output_demultiplex_fast5` to output demultiplexed fast5
- Added `--trim_barcodes` in Guppy basecaller to trim the barcodes from output fastq
- Added `--call_variants` to detect DNA variants
- Added `--split_mnps` to split multi-nucleotide polymorphisms into single nucleotide polymorphisms when using medaka
- Added `--phase_vcf` to output a phased vcf when using medaka
- Added `--deepvariant_gpu` to use gpu with docker pepper_margin_deepvariant
- Added `--skip_vc` to skip `variant_calling`
- Added `--skip_sv` to skip `structural_variant_calling`
- Added `--variant_caller` to specify variant caller.
- Added `--structural_variant_caller` to specify structural variant caller
- Added `--skip_modification_analysis` to skip RNA modification detection
- Added `--skip_xpore` to skip `xpore`
- Added `--skip_m6anet` to skip `m6anet`
- Added `--skip_fusion_analysis` to skip RNA fusion detection
- Added `--jaffal_ref_dir` to indicate the reference directory path required by `JAFFAL`

### Software dependencies

| Dependency                      | Old version | New version |
| ------------------------------- | ----------- | ----------- |
| `bioconductor-bambu`            | 1.0.2       | 2.0.0       |
| `bioconductor-bsgenome`         | 1.58.0      | 1.62.0      |
| `cutesv`                        |             | 1.0.12      |
| `deepvariant`                   |             | 1.0.3       |
| `jaffa`                         |             | 2.0         |
| `m6anet`                        |             | 1.0         |
| `medaka`                        |             | 1.4.4       |
| `multiqc`                       | 1.10.1      | 1.11        |
| `ont_fast5_api`                 |             | 4.0.0       |
| `pepper_margin_deepvariant`     |             | 0.8         |
| `pepper_margin_deepvariant_gpu` |             | 0.8         |
| `samtools`                      | 1.14        | 1.15        |
| `sniffles`                      |             | 1.0.12      |
| `xpore`                         |             | 2.1         |

### Bug fix

- The `GET_TEST_DATA` process now uses checks for any file in the path.

> **NB:** Dependency has been **updated** if both old and new version information is present.
> **NB:** Dependency has been **added** if just the new version information is present.
> **NB:** Dependency has been **removed** if version information isn't present.

## [2.0.1] - 2021-11-29

### Bug fix

- The `UCSC_BEDGRAPHTOBIGWIG` process now uses the `ucsc-bedgraphtobigwig` container
- The full-size and minimal AWS tests have successfully finished after changing to the `ucsc-bedgraphtobigwig` container

## [2.0.0] - 2021-11-26

### Major enhancements

- Pipeline has been re-implemented in [Nextflow DSL2](https://www.nextflow.io/docs/latest/dsl2.html)
- Software containers are now obtained from [Biocontainers](https://biocontainers.pro/#/registry)
- Update pipeline template to nf-core/tools `2.1`
- [#77](https://github.com/nf-core/nanoseq/issues/77) - Skipped alignment steps
- [#97](https://github.com/nf-core/nanoseq/issues/97) - Add optional DNA cleaning option

### Parameters

- Added `--run_nanolyse` to run NanoLyse for DNA cleaning of FastQ files
- Added `--nanolyse_fasta` to provide a fasta file for nanolyse to filter against

### Software dependencies

| Dependency           | Old version | New version |
| -------------------- | ----------- | ----------- |
| `bioconductor-bambu` | 1.0.0       | 1.0.2       |
| `nanolyse`           |             | 1.2.0       |
| `r-base`             | 4.0.3       | 4.0.2       |

> **NB:** Dependency has been **updated** if both old and new version information is present.
> **NB:** Dependency has been **added** if just the new version information is present.
> **NB:** Dependency has been **removed** if version information isn't present.

## [1.1.0] - 2020-11-06

### Major enhancements

- Transcript reconstruction and quantification ([`bambu`](https://bioconductor.org/packages/release/bioc/html/bambu.html) or [`StringTie2`](https://ccb.jhu.edu/software/stringtie/) and [`featureCounts`](http://bioinf.wehi.edu.au/featureCounts/))
- Differential expression analysis at the gene-level ([`DESeq2`](https://bioconductor.org/packages/release/bioc/html/DESeq2.html)) and transcript-level ([`DEXSeq`](https://bioconductor.org/packages/release/bioc/html/DEXSeq.html))
- Ability to provide BAM input to the pipeline
- Change samplesheet format to be more flexible to BAM input files
- Add pycoQC and featureCounts output to MultiQC report
- Add AWS full-sized test data
- Add parameter JSON schema for pipeline
- Add citations file
- Update pipeline template to nf-core/tools `1.11`
- Collapsible sections for output files in `docs/output.md`
- Replace `set` with `tuple` and `file` with `path` in `input` section of all processes
- Capitalise process names
- Added `--gpus all` to Docker `runOptions` when using GPU as mentioned [here](https://github.com/docker/compose/issues/6691#issuecomment-514429646)
- Cannot invoke method `containsKey()` on null object when `--igenomes_ignore` is set [#76](https://github.com/nf-core/nanoseq/issues/76)

### Parameters

- Added `--barcode_both_ends` requires barcode on both ends for Guppy basecaller
- Added `--quantification_method` to specify the transcript quantification method to use
- Added `--skip_quantification` to skip transcript quantification and differential analysis
- Added `--skip_differential_analysis` to skip differential analysis with DESeq2 and DEXSeq
- Added `--publish_dir_mode` to customise method of publishing results to output directory [nf-core/tools#585](https://github.com/nf-core/tools/issues/585)

### Software dependencies

| Dependency              | Old version | New version |
| ----------------------- | ----------- | ----------- |
| `Guppy`                 | 3.4.4       | 4.0.14      |
| `markdown`              | 3.1.1       | 3.3.3       |
| `multiqc`               | 1.8         | 1.9         |
| `nanoplot`              | 1.28.4      | 1.32.1      |
| `pygments`              | 2.5.2       | 2.7.2       |
| `pymdown-extensions`    | 6.0         | 8.0.1       |
| `python`                | 3.7.3       | 3.8.6       |
| `samtools`              | 1.9         | 1.11        |
| `ucsc-bedgraphtobigwig` | 357         | 377         |
| `ucsc-bedtobigbed`      | 357         | 377         |
| `bioconductor-bambu`    | -           | 1.0.0       |
| `bioconductor-bsgenome` | -           | 1.58.0      |
| `bioconductor-deseq2`   | -           | 1.30.0      |
| `bioconductor-dexseq`   | -           | 1.36.0      |
| `bioconductor-drimseq`  | -           | 1.18.0      |
| `bioconductor-stager`   | -           | 1.12.0      |
| `r-base`                | -           | 4.0.3       |
| `seaborn`               | -           | 0.10.1      |
| `stringtie`             | -           | 2.1.4       |
| `subread`               | -           | 2.0.1       |
| `psutil`                | -           | -           |

> **NB:** Dependency has been **updated** if both old and new version information is present.
> **NB:** Dependency has been **added** if just the new version information is present.
> **NB:** Dependency has been **removed** if version information isn't present.

## [1.0.0] - 2020-03-05

Initial release of nf-core/nanoseq, created with the [nf-core](http://nf-co.re/) template.
