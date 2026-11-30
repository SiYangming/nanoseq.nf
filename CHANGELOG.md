# nf-core/nanoseq: Changelog

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## 3.1.1dev - [2026-08-21]

### `Added`

- **模块官方化改造（目标：模块替换为官方 nf-core）**: 12 个本地平铺模块替换为官方 nf-core 模块并登记 `modules.json`：`cutesv`、`deepvariant/rundeepvariant`、`deseq2/differential`、`graphmap2/{align,index}`、`qcat`、`sniffles`、`subread/featurecounts` 为新增 vendored；`minimap2/{align,index}`、`multiqc`、`samtools/{sort,index,view}` 复用仓库既有 vendored 版本。官方新版模块的 `topic: versions` 元组输出统一改写为旧版 `path versions.yml`，兼容现有 `CUSTOM_DUMPSOFTWAREVERSIONS` 版本收集机制。
- **samtools sort+index 组合子流程**: 新增 `subworkflows/local/samtools_sort_index`（`SAMTOOLS_SORT`→`SAMTOOLS_INDEX`），`bam_sort_index_samtools` 统一使用该子流程，删除本地 `samtools_sort_index.nf` / `samtools_view_bam.nf`；`SAMTOOLS_VIEW`（`--output-fmt bam`）接管 SAM→BAM 转换。
- **minimap2 对齐改 BAM 输出**: `ALIGN_MINIMAP2` 改用官方 `minimap2/align` 的 `bam_format=true`（minimap2 `-a | samtools sort` 直接产出 sorted BAM + bai），`BAM_SORT_INDEX_SAMTOOLS` 新增 `sorted_bam_input` 分支跳过 view/sort/index；`-x`/`-k14`/`-uf`/`--junc-bed`/`--MD` 等按样本参数迁移至 `conf/modules.config` 的 `ext.args` 闭包（meta 携带 `is_transcripts`/`bed`）。
- **sniffles/deepvariant 官方版去冗余**: 官方 `sniffles` 直接输出索引 vcf.gz+tbi，移除 `SNIFFLES_SORT_VCF`/`SNIFFLES_TABIX_VCF`；官方 `deepvariant/rundeepvariant` 直接输出 vcf/gvcf 及索引，移除 `DEEPVARIANT_TABIX_VCF`/`DEEPVARIANT_TABIX_GVCF`。
- **subread/featurecounts 双运行**: 官方模块单次单 meta，`QUANTIFY_STRINGTIE_FEATURECOUNTS` 以 `SUBREAD_FEATURECOUNTS_GENE`（`-g gene_id -t exon`）与 `SUBREAD_FEATURECOUNTS_TRANSCRIPT`（`-g transcript_id -t transcript --extraAttributes gene_id`）两次调用，产出基因/转录本计数。
- **DESeq2 双轨**: 官方 `deseq2/differential` 完整 vendored（含官方 nf-test），本地 `deseq2.nf`/`dexseq.nf` 重构为 `modules/local/{deseq2,dexseq}/` 并继续被 `DIFFERENTIAL_DESEQ2_DEXSEQ` 使用（保持现有 run_deseq2.r/run_dexseq.r 语义）。
- **自定义模块 nf-core 结构补全 + nf-test**: 18 个本地模块重构为 `modules/local/{tool}/{process}/main.nf` + `meta.yml` + `environment.yml`；为全部模块补充 `tests/main.nf.test` + snap（真实测试数据从 `results/` 提取至各模块 `tests/testdata/`；联网/GPU 模块 `get_jaffal_ref`/`get_nanolyse_fasta`/`get_test_data`/`jaffal`/`pepper_margin_deepvariant`/`nanopolish`/`xpore`/`m6anet` 补充 stub 块并采用 stub 测试）。
- **MEDAKA_VARIANT 保留本地**: 官方 `medaka` 仅实现 `medaka_consensus`（polishing），与变异检测语义不符，故 `medaka_variant` 重构为 `modules/local/medaka/variant/` 保留功能。
- **子流程 nf-core 结构补全 + nf-test**: 15 个平铺子流程（`subworkflows/local/*.nf`）目录化为 `subworkflows/local/{name}/main.nf` + `meta.yml` + `tests/`（nf-test 全套：真实测试 5 个、stub 测试 11 个），`samtools_sort_index` 补 tests；`subworkflows/local/` 下不再有平铺 `.nf`。官方 `bam_stats_samtools` 子流程替换本地平铺版（vendored 至 `subworkflows/nf-core/bam_stats_samtools/`，含官方 tests，适配本仓库 SAMTOOLS_STATS 老版接口并补充 `versions` emit），登记 `modules.json` 的 `subworkflows/nf-core` 部分（git_sha `156feda`）。
- **testdatasets/README 补充 FLAIR 功能测试**: 新增「FLAIR feature tests (nf-test)」一节，文档化 FLAIR 全部新增功能的测试覆盖——流程级（`test_nodx_flair_local`：transcriptome→combine→quantify + Longshot/flair variants）、子流程级（`flair_align_correct_collapse`、`flair_bam2bed_identify_collapse`、`minimap2_longshot_flair`）、模块级（17 个 flair 模块 25 个测试），并列出各模块功能对照表；`test_nodx_flair_local` 一节补充产出结果表（`flair/transcriptome|combine|quantify|variants` 的输出文件说明）。

### `Fixed`

- **Nextflow 26 `cross` 操作符语义变更导致比对/FLAIR 通道为空**: Nextflow 26.04 起 `cross` 由笛卡尔积改为按键（默认首元素）匹配的连接，`ALIGN_MINIMAP2`/`ALIGN_GRAPHMAP2`/`PREPARE_GENOME` 中的 `.cross(ch_fastq)` 均产出空通道：主流程 `MINIMAP2_ALIGN` 不调度任何任务，`ch_align_bam`/`ch_align_sam` 为空 → `BAM_SORT_INDEX_SAMTOOLS` 无任务 → `QUANTIFY_FLAIR` 的 transcriptome/combine/quantify 无结果（仅 `MINIMAP2_LONGSHOT_FLAIR` 内部重比对的 `flair/variants` 有输出）。修复：三处 `cross` 改用 `combine`（笛卡尔积；combine 平铺元组，`.map` 相应改用索引取值）；并修复 `align_minimap2`/`align_graphmap2` emit 中以 `meta`（Map）与 `fasta`（Path）做 join 键、永不相交导致 `ch_align_bam`/`ch_align_sam` 恒为空的问题（先以 `fasta` 为键 join 参考信息，再回到 `meta` 键 join BAM/SAM 输出）。

- **MultiQC 输入通道**: 主流程 multiqc 文件通道 `collect().flatten()` 顺序错误导致 MULTIQC 按文件数重复执行且找不到分析结果；改为先按贡献通道 `flatten()`/`map` 归一为单文件行，再 `collect()` 汇总为单一列表输入。
- **nf-test 稳定性修复**: ① `bin/gtf2bed` 转录本排序对同染色体同起始位置（`sort` 比较返回 0）的条目顺序不确定，导致输出非确定性，增加 `id` 作为 tie-breaker 保证确定性输出；② `get_jaffal_ref`/`get_nanolyse_fasta` 的 stub 测试容器（`quay.io/biocontainers/ubuntu:24.04`）不含 curl，`curl --version` 失败信息经 `2>&1` 吞入 versions.yml 且包含绝对 work 路径，导致 snap 不稳定——stub 块 versions.yml 的 curl 版本改为静态值，测试断言改为仅对 `versions` 快照；③ `pepper_margin_deepvariant` stub 测试 `sizes` 输入与 fai 同名造成输入文件名冲突，测试改用独立 `genome.sizes` 测试文件并覆盖容器为可拉取镜像；④ `bambu` 测试 BAM（GRCh38 chr22:10.5-17.4Mb reads）与 chr22 片段参考不匹配导致"no reads left"，改用覆盖 reads 范围的 `chr22_1-17550000.fa` + `chr22_1-17500000.gtf` 参考。
- **子流程目录化修复**: ① `align_graphmap2` 中 `ch_align_input = ch_ref...set { ch_align_input }` 将 `.set{}` 的 null 返回值赋给变量导致 `map() on null`（graphmap2 对齐路径潜伏 bug），改为纯 `.set{}` 绑定；② `rna_fusions_jaffal` 中 `UNTAR` 输入 meta 为 null（`get_jaffal_ref` 输出 `[null, tar.gz]`），stub 模式 `meta.id` 报空指针，调用处为 meta 补 `[id: 'jaffal_ref']`。
- **vendored 模块 stub 补全 versions.yml**: `bedtools/sort`、`bedtools/genomecov`、`ucsc/bedtobigbed`、`ucsc/bedgraphtobigwig`、`stringtie/stringtie`、`nanoplot` 的 stub 块缺失 `versions.yml` 输出导致子流程 stub 测试失败，统一补全（`nanoplot` 原无 stub 块，新增）。


- **子流程重命名（规范化命名）**: `subworkflows/local/flair_pipeline`（workflow `FLAIR_ANALYSIS`）重命名为 `flair_align_correct_collapse`（workflow `FLAIR_ALIGN_CORRECT_COLLAPSE`）；`subworkflows/local/flair_backend`（workflow `FLAIR_BACKEND`）重命名为 `flair_bam2bed_identify_collapse`（workflow `FLAIR_BAM2BED_IDENTIFY_COLLAPSE`）。目录名与 workflow 名按 `FLAIR_<步骤>_<步骤>_<步骤>` 风格统一；更新 meta.yml、nf-test 引用与相关注释，4 个 nf-test 全部通过。

- **FLAIR_COMBINE 多样本合并（目标3 第4步）**: `subworkflows/local/quantify_flair` 在 `flair transcriptome` 之后新增 `flair combine` 步骤，将所有样本的 per-sample isoforms（BED/FA）合并为统一转录组（`combined.combined.bed/.fa`），再交由 `flair quantify` 按样本定量；`conf/modules.config` 为 `FLAIR_COMBINE` 增加 `--include_se`（保留单外显子 isoform，flair 默认排除）。
- **flair_backend 子流程（目标4）**: 新增 `subworkflows/local/flair_backend` 实现经典 FLAIR 后端链路：官方 `bedtools/bamtobed`（genome BAM→BED12）→ `identify_gene_isoform`（添加基因/转录本/染色体位置信息）→ `flair collapse`（聚类去冗余得到一致性序列 BED/GTF/FA）。新增 `modules/local/flair/identify_gene_isoform` 模块（含 awk 修复 blockSizes/blockStarts 尾逗号）。
- **flair 模块升级至 v3.0.1（目标1）**: 17 个 flair 模块容器更新为 `quay.io/biocontainers/flair:3.0.1--pyhdfd78af_0`（3.0.1 移除 `mark_productivity`/`bin/bam2Bed12` 等废弃 console script、修复 `diffsplice_fishers_exact` 等安装、支持 Python 3.12-3.14）；`flair diffExp` 容器改用含 R/DESeq2 的 `quay.io/bioinfortools/flair:3.0.1`（基于官方 brookslab/flair:3.0.1）；全部模块 nf-test snapshot 重生成并清理过期条目。
- **模块整理 local→nf-core（目标2）**: `bedtools_ucsc_bigbed` 改用官方 `bedtools/bamtobed`+`bedtools/sort`+`ucsc/bedtobigbed`（BAM→BED12→排序→BigBed，别名 `BEDTOOLS_BAMTOBED_BB` 以避免与 flair_backend 的 bamtobed 的 ext.args 冲突）；`bedtools_ucsc_bigwig` 改用官方 `bedtools/genomecov`+`ucsc/bedgraphtobigwig`；`stringtie2` 换为官方 `stringtie/stringtie`（`ext.args = '-L'` 长读模式）；`modules/local/minimap2/{align,index}`（本就为官方接口副本）整体移至 `modules/nf-core/minimap2/`；新 vendor 的 9 个官方模块登记入 `modules.json`；删除无引用副本（local `samtools/view` 旧版、`flair/bam2bed` 残留）。

- **FLAIR 接入转录重建与定量**: `--quantification_method` 新增 `flair` 选项（与 `bambu`、`stringtie2` 并列）。新增 `subworkflows/local/quantify_flair` 子流程，用 `flair transcriptome` 直接从 genome-aligned BAM 重建转录本，并用 `flair quantify` 进行每个样本的异构体定量（counts/tpm）。
- **Longshot + FLAIR variants 接入 RNA 下游**: 新增 `--run_flair_variants` 参数（需配合 `--quantification_method flair`），在转录重建后调用 `MINIMAP2_LONGSHOT_FLAIR` 子流程进行 Longshot SNV calling 与 `flair variants` 异构体变异 calling。
- **`minimap2_longshot_flair` 子流程 BAM 复用改造**: 新增可选输入 `ch_genome_bam`。传入现成 genome BAM（`[meta, bam, bai]`）时直接复用给 Longshot；传 `Channel.empty()` 时在子流程内部运行 minimap2 比对。采用 channel 级门控（`ifEmpty` + `filter`）实现，兼容 Nextflow 26 严格语法解析器（不再使用 `.val` 等已移除操作符）。
- **新参数**: `--reuse_minimap2_bam`（默认 `true`，控制是否复用对齐步骤的 genome BAM）与 `--flair_extra_args`（FLAIR 各进程透传参数）。主流程 minimap2 对齐在开启 `--run_flair_variants` 时自动加 `--MD`（Longshot 依赖 MD tag）。
- **本地测试**: 新增 `conf/test_nodx_flair_local.config` 与 `samplesheets/test_nobc_nodx_flair_local.csv`（本地 testdatasets 数据），对应 profile `test_nodx_flair_local`。
- **模块/配置**: `FLAIR_TRANSCRIPTOME`、`FLAIR_QUANTIFY`、`MINIMAP2_ALIGN_GENOME`、`MINIMAP2_ALIGN_TRANSCRIPTOME`、`LONGSHOT`、`FLAIR_VARIANTS` 在 `conf/modules.config` 中登记资源与发布路径（`results/flair/{transcriptome,quantify,variants}`）；`FLAIR_QUANTIFY` 模块输入改为单 tuple（manifest/reads/isoforms/isoform_bed）。

### `Fixed`

- **为本地 manifest 辅助进程补轻量容器**: `CREATE_MANIFEST` / `CREATE_READS_MANIFEST` / `CREATE_COMBINE_MANIFEST` 三个纯写文件的本地进程（`executor 'local'`）补充 `label 'process_single'`、`conda "conda-forge::coreutils=9.5"` 与基础镜像 `quay.io/biocontainers/ubuntu:24.04`（约 30 MB，singularity 分支 `depot.galaxyproject.org/singularity/ubuntu:24.04`），消除 macOS 下 "Task runtime metrics are not reported when using macOS without a container engine" 警告。
- **清理无引用的配置 selector**: 移除 `conf/modules.config` 中为未接入主流程的 `flair_backend` 子流程预留的 `withName: BEDTOOLS_BAMTOBED` / `FLAIR_IDENTIFYGENEISOFORM`（backend 测试使用自身 `tests/nextflow.config`，不受影响），消除主流程运行时的 "There's no process matching config selector" 警告。
- **FLAIR_COMBINE manifest 生成**: `CREATE_COMBINE_MANIFEST` 的 heredoc 因 Nextflow 脚本块缩进导致终止符 `EOF_MANIFEST` 不匹配（被写入文件、首行带缩进），`flair combine` 报 "Expected between 3 to 5 columns in manifest, got 1"；改用 `printf '%s\n'` 写出 tab 分隔的 4 列 manifest。
- **flair_pipeline snapshot 过期**: 重新生成 `subworkflows/local/flair_pipeline/tests` 的 2 个 snapshot。
- **Longshot 版本号解析**: `longshot --version` 输出 `Longshot: variant caller ... 1.0.0`（大写 L，sed 小写匹配失败），导致 `versions.yml` 写入非法 YAML 使 MultiQC 崩溃；改用 `grep -oE '[0-9]+\.[0-9]+\.[0-9]+'` 提取版本号（同时修复 `stub:` 块缩进）。
- **FLAIR variants 启动密码子依赖**: `flair variants` 内部 `predictProductivity` 需要 GTF 含 `start_codon` 特征；为测试参考 `testdatasets/reference/chr22_23800000-23980000.gtf` 由 CDS 记录推导补充 17 个 `start_codon`（StringTie2 等其余分析不受影响）。
- **测试数据**: 清理 `chr22_23800000-23980000.gtf` 末尾空行（FLAIR 的 GTF 解析在空行上崩溃）。
- **FILTER_FASTA 容器**: 子流程中 `FILTER_FASTA` 默认 `biocontainers/samtools`（docker.io）在本地不可拉取，`conf/modules.config` 改用与 `SAMTOOLS_FAIDX` 一致的 wave 镜像 `community.wave.seqera.io/library/minimap2_samtools:33bb43c18d22e29c`。
- **nf-test 资源限制**: 新增仓库根 `nf-test.config`（`configFile = tests/nextflow.config`）与 `tests/nextflow.config`（`process.resourceLimits` 2 CPUs / 6 GB / 12 h），使模块/子流程测试可在小内存机器上运行；`flair/quantify` 与 `minimap2_longshot_flair` 测试配置同步设置显式 `memory/cpus/time`。
- **FLAIR_TRANSCRIPTOME 参考通道广播**: 共享参考（fasta/gtf）由 `.collect()` 改为 `.first()` 单发射值通道。`.collect()` 会把每个样本的同名参考文件（如 4 份 `chr22_23800000-23980000.fa`）打包传给 `path` 输入，触发 "input file name collision" 错误；单发射值通道按设计广播给每个样本 BAM。
- **转录本比对按键配对**: `MINIMAP2_ALIGN_TRANSCRIPTOME` 的两路 tuple 通道（reads 与 per-sample filtered isoforms.fa）按发射顺序位置配对（非 meta key），导致样本间交叉比对（如 MCF7 reads 对到 K562 isoforms）。改为先 `ch_reads.join(ch_filtered_isoforms_fa)` 按键配对，再拆分为两路同序通道传入。
- **FLAIR_VARIANTS 输入签名**: 模块第二路输入 `tuple path(genome), path(fai)` 在同时存在多 tuple 通道与单发射 path 通道时，进程仅执行 1 个任务（与 `tupleN + pathN + path1` 组合的多输入配对语义相关）。改为独立的 `path genome` / `path fai` 输入，并在子流程调用处以 `.first()` 单发射值通道传入，使每个样本各执行一次 variants calling。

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
