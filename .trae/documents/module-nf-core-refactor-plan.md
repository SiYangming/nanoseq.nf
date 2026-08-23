# nanoseq.nf 模块官方化改造实施计划

> 分支：`feat/flair-integration`（当前 HEAD `0016ff7`）
> 版本：`3.1.1dev`（`nextflow.config` manifest）
> 目标：将本地平铺模块替换为 nf-core 官方模块；其余自定义模块按 nf-core 结构补全；保证两个 `test*local` 本地测试通过；更新 README / CHANGELOG / samplesheets / conf。

---

## 一、摘要

对 nanoseq.nf 做以下改造：

1. **A 部分（官方模块替换）**：删除 12 个本地平铺模块文件，替换为官方 nf-core 模块（复制进 `modules/nf-core/`），`samtools_sort_index` 改为 sort→index 组合子流程。
2. **B 部分（自定义模块结构补全 + nf-test）**：其余 16 个本地平铺 `.nf` 文件重构为 `modules/local/{tool}/{process}/main.nf` + `meta.yml` + `environment.yml` 的 nf-core 结构，**并为每个模块补充 nf-test（`main.nf.test` + `main.nf.test.snap` + 按需 `nextflow.config`）**，测试数据从 `results/`（历史运行产物）与 `testdatasets/` 提取。
3. **C 部分（流程适配）**：改写 6 个子流程 + 主流程 `workflows/nanoseq.nf` 的调用与通道映射。
4. **D 部分（配置）**：更新 `conf/modules.config`（进程名、ext.args、publishDir）、`modules.json`（新增模块登记）。
5. **E 部分（测试与文档）**：跑通全部自定义模块 nf-test、`test_nodx_stringtie_local` 与 `test_nodx_flair_local`；更新 README.md、CHANGELOG.md。

**关键约束（版本输出风格）**：本流程的 `CUSTOM_DUMPSOFTWAREVERSIONS` 以 `path versions.yml` 文件方式收集版本（`ch_software_versions.unique().collectFile()`）。官方新版模块普遍使用 `topic: versions` + `eval(...)` 元组输出，直接复制会导致版本收集失效。因此**所有新复制的官方模块必须把 versions 输出改写为旧版风格**（`path "versions.yml", emit: versions` + heredoc），与仓库内已 vendored 的 `minimap2/align`、`samtools/view` 的既有做法一致。`qcat`、`deseq2/differential` 本身即输出 `versions.yml`，无需改写。

---

## 二、现状分析

### 2.1 待替换的本地模块（A 部分，13 个文件）

| 本地文件 | 官方位置（`/Users/siyangming/nextflow_nf_core/modules/modules/nf-core/`） | 接口差异 |
|---|---|---|
| `cutesv.nf` | `cutesv/` | 官方输入 `[meta, bam, bai]` + fasta；输出 emit 为 `vcf`；topic 版本 |
| `deepvariant.nf` | `deepvariant/rundeepvariant/` | 官方输出已带索引（vcf_index/gvcf_index），可去掉后续 tabix；topic 版本 |
| `deseq2.nf` | `deseq2/differential/` | 官方接口（contrast/samplesheet）与本地 run_deseq2.r 完全不同 → **双轨**（见决策 D2） |
| `graphmap2_index.nf` | `graphmap2/index/` | 官方输入仅 `path fasta`（无 meta）；topic 版本 |
| `graphmap2_align.nf` | `graphmap2/align/` | 官方输入 `[meta, reads]` + fasta + index；topic 版本 |
| `medaka_variant.nf` | `medaka/`（官方仅 medaka_consensus） | 官方功能不同 → **保留本地重构**（见决策 D1） |
| `minimap2_index.nf` | `minimap2/index/`（仓库已 vendored 旧版） | 官方输出仅 `*.mmi`（无 meta）；topic 版本 |
| `minimap2_align.nf` | `minimap2/align/`（仓库已 vendored 旧版） | 官方**不能输出 SAM**，只能输出 sorted BAM（bam_format=true）→ 下游需适配 |
| `multiqc.nf` | `multiqc/`（仓库已 vendored 旧版） | 官方/仓库版输入为 `path multiqc_files` + config + logo（4 参） |
| `qcat.nf` | `qcat/` | 官方输入 `[meta, reads]` + barcode_kit，输出 emit 为 `reads`；版本输出已是旧版 |
| `samtools_sort_index.nf` | `samtools/sort` + `samtools/index` 组合 | 仓库已 vendored 这两个模块 → 新建组合子流程 |
| `samtools_view_bam.nf` | `samtools/view`（仓库已 vendored） | 仓库版 SAMTOOLS_VIEW 输入 5 组，需 `--output-fmt bam` args |
| `sniffles.nf` | `sniffles/` | 官方输出 vcf.gz + tbi（已索引），可去掉后续 sort+tabix；topic 版本 |
| `subread_featurecounts.nf` | `subread/featurecounts/` | 官方单次运行一个 meta；基因/转录本双计数需调用两次；topic 版本 |

### 2.2 其余待重构的本地模块（B 部分，16 个文件）

`bam_rename.nf`、`bambu.nf`、`dexseq.nf`、`get_chrom_sizes.nf`、`get_jaffal_ref.nf`、`get_nanolyse_fasta.nf`、`get_test_data.nf`、`gtf2bed.nf`、`jaffal.nf`、`m6anet_dataprep.nf`、`m6anet_inference.nf`、`nanopolish_index_eventalign.nf`、`pepper_margin_deepvariant.nf`、`samplesheet_check.nf`、`xpore_dataprep.nf`、`xpore_diffmod.nf`。

（`modules/local/flair/**`、`modules/local/longshot/` 已符合 nf-core 结构，保持不动。）

### 2.3 涉及改动的子流程

- `align_minimap2.nf`、`align_graphmap2.nf`（对齐）
- `bam_sort_index_samtools.nf`（view/sort/index/stats）
- `short_variant_calling.nf`（medaka/deepvariant/pepper）
- `structural_variant_calling.nf`（sniffles/cutesv）
- `quantify_stringtie_featurecounts.nf`（featureCounts）
- `differential_deseq2_dexseq.nf`（DESeq2/DEXSeq，仅 include 路径）
- `prepare_genome.nf`、`input_check.nf`、`rna_modifications_xpore_m6anet.nf`、`rna_fusions_jaffal.nf`（仅 include 路径）
- `workflows/nanoseq.nf`（QCAT、MULTIQC、BAMBU 等调用）

### 2.4 两个本地测试 profile

README 已文档化两个 `test*local`（2 CPU / 6 GB / 12 h）：
- `test_nodx_flair_local` → `conf/test_nodx_flair_local.config` + `samplesheets/test_nobc_nodx_flair_local.csv`（directRNA + flair + run_flair_variants）
- `test_nodx_stringtie_local` → `conf/test_nodx_stringtie_local.config` + `samplesheets/test_nobc_nodx_stringtie_local.csv`（directRNA + stringtie2 + DESeq2/DEXSeq）

两测试均走 `minimap2` 对齐、samtools 处理、multiqc，覆盖了本次改造的核心路径。

---

## 三、变更方案

### Part A：官方 nf-core 模块替换

#### A1. cutesv → `modules/nf-core/cutesv/`
1. 复制 `modules/modules/nf-core/cutesv/`（main.nf / meta.yml / environment.yml / tests）→ `modules/nf-core/cutesv/`。
2. **改写 versions 输出为旧版**：删除 `tuple val(...), val('cuteSV'), eval(...), topic: versions, emit: versions_cutesv`，改为 `path "versions.yml", emit: versions` + heredoc（`cuteSV --version 2>&1 | sed 's/cuteSV //'`），并补充 stub 中的 versions.yml。
3. `structural_variant_calling.nf`（cutesv 分支）：
   - 映射输入：`ch_view_sortbam`（`[meta, sizes, is_transcripts, bam, bai]`）→ `[meta, bam, bai]`，`ch_fasta`（`[meta, fasta]`）。
   - `CUTESV( ch_bam_bai, ch_fasta )`；输出改用 `CUTESV.out.vcf`（原 `CUTESV.out.sv_calls`）。
   - 保留 `CUTESV_SORT_VCF`（bcftools sort）+ `CUTESV_TABIX_VCF` 链路（官方输出未索引 vcf）。
4. `conf/modules.config`：`withName: CUTESV` 增加 `ext.args = { "--sample ${meta.id} --genotype" }`（原脚本内参数迁移到 ext.args），publishDir 保持。

#### A2. deepvariant → `modules/nf-core/deepvariant/rundeepvariant/`
1. 复制 `deepvariant/rundeepvariant/`（含 tests、nextflow.config）→ `modules/nf-core/deepvariant/rundeepvariant/`。
2. **改写 versions 输出为旧版**（同上模式，`run_deepvariant --version | sed 's/^.*version //'`）。
3. `short_variant_calling.nf`（deepvariant 分支）：
   - `DEEPVARIANT_RUNDEEPVARIANT( ch_view_sortbam.map{ it -> [it[0], it[3], it[4], []] }, ch_fasta.map{ it -> [it[0], it[1]] }, ch_fai.map{ it -> [it[0], it[1]] }, [[:], []], [[:], []] )`（intervals/gzi/par_bed 传空）。
   - **删除** `DEEPVARIANT_TABIX_VCF` / `DEEPVARIANT_TABIX_GVCF` 两步；改用官方输出：
     - `ch_short_calls_vcf = DEEPVARIANT_RUNDEEPVARIANT.out.vcf`
     - `ch_short_calls_vcf_tbi = DEEPVARIANT_RUNDEEPVARIANT.out.vcf_index`
     - `ch_short_calls_gvcf = DEEPVARIANT_RUNDEEPVARIANT.out.gvcf`
     - `ch_short_calls_gvcf_tbi = DEEPVARIANT_RUNDEEPVARIANT.out.gvcf_index`
   - include 改名：`include { DEEPVARIANT_RUNDEEPVARIANT } from '../../modules/nf-core/deepvariant/rundeepvariant/main'`（用 alias 保持 `DEEPVARIANT` 亦可，但建议直接用官方名）。
4. `conf/modules.config`：`withName: DEEPVARIANT_RUNDEEPVARIANT`（`ext.args = { "--model_type WGS" }`），**删除** `DEEPVARIANT_TABIX_VCF` / `DEEPVARIANT_TABIX_GVCF` 配置块。
5. 注意：官方容器 `google/deepvariant:1.10.0`（本地原为 1.4.0），且模块内已有 conda 报错保护，保持不变。

#### A3. deseq2 → 双轨（官方 vendored + 本地重构）【决策 D2】
1. **vendored 官方**：复制 `deseq2/differential/`（main.nf / meta.yml / environment.yml / templates / tests）→ `modules/nf-core/deseq2/differential/`。该模块版本输出本身就是 `path "versions.yml"`，无需改写。
2. **重构本地**：`deseq2.nf` → `modules/local/deseq2/main.nf`（过程 `DESEQ2` 逻辑不变）+ `meta.yml` + `environment.yml`（`conda-forge::r-base=4.0.3 bioconda::bioconductor-deseq2=1.28.0`）。
3. `differential_deseq2_dexseq.nf` **继续使用本地 `DESEQ2`**（`from '../../modules/local/deseq2/main'`）——保持现有 run_deseq2.r 语义与输出，确保 stringtie_local 测试稳定。官方 `deseq2/differential` 以完整模块（自带 nf-test）形式接入仓库，供后续切换（在 README 记录说明）。

#### A4. graphmap2 → `modules/nf-core/graphmap2/{index,align}/`
1. 复制 `graphmap2/index/`、`graphmap2/align/` → `modules/nf-core/graphmap2/`。
2. **改写两个模块的 versions 输出为旧版**（`graphmap2 2>&1 | sed -n 's/Version: v//p'`）。
3. `align_graphmap2.nf` 重写：
   - `GRAPHMAP2_INDEX`：输入仅 fasta。由 `ch_fasta_index`（`[fasta, sizes, gtf, bed, is_transcripts, annotation_str]`）映射 `ch_fasta_index.map{ it -> it[0] }.unique()`；输出 `GRAPHMAP2_INDEX.out.index`（`*.gmidx`，纯 path）。
   - `GRAPHMAP2_ALIGN`：输入 `[meta, reads]` + fasta + index。将 index 与 `ch_fastq`（`[meta, fastq, fasta, sizes, gtf, bed, is_transcripts, annotation_str]`）按样本组合；把 `is_transcripts`、`gtf` 写入 meta（`[meta + [is_transcripts:…, gtf:…], fastq]`）供 ext.args 闭包使用；`GRAPHMAP2_ALIGN( ch_reads, ch_fasta_path, ch_index_path )`，输出 `GRAPHMAP2_ALIGN.out.sam`。
   - emit：`ch_index`、`graphmap2_version`、`ch_align_sam`。
4. `conf/modules.config`：`withName: GRAPHMAP2_ALIGN` 增加 `ext.args = { (params.protocol == 'DNA' || meta.is_transcripts) ? '' : '-x rnaseq' }`；`--gtf` 参数并入同一闭包（`(params.protocol != 'DNA' && !meta.is_transcripts && meta.gtf) ? "--gtf ${meta.gtf}" : ''`，meta 中的 gtf 为 path，Nextflow 会随 meta 自动 staging）。`withName: GRAPHMAP2_INDEX` 无需 args。

#### A5. medaka_variant → `modules/local/medaka/variant/`（保留本地重构）【决策 D1】
1. `medaka_variant.nf` → `modules/local/medaka/variant/main.nf`（过程 `MEDAKA_VARIANT` 逻辑不变）+ `meta.yml` + `environment.yml`（`bioconda::medaka=1.4.4`）。
2. `short_variant_calling.nf` include 改为 `from '../../modules/local/medaka/variant/main'`。
3. `conf/modules.config` 不变（`withName: MEDAKA_VARIANT` 已有）。

#### A6. minimap2 → 复用仓库已 vendored 的 `modules/nf-core/minimap2/{index,align}/`
仓库内已存在旧版适配的官方模块（`minimap2/align` 输出 `path versions.yml`，`bam_format` 参数齐全），**无需重新复制**。`align_minimap2.nf` 重写：
1. `MINIMAP2_INDEX`：输入 `[meta, fasta]`。由 `ch_fasta_index` 映射 `[ [id: it[0].baseName, is_transcripts: it[4], bed: it[3]], it[0] ].unique()`；输出 `MINIMAP2_INDEX.out.index`（`[meta, *.mmi]`）。
2. `MINIMAP2_ALIGN`（bam 模式）：`bam_format=true, bam_index_extension='bai', cigar_paf_format=false, cigar_bam=false`。index 与 `ch_fastq` 组合为 `[meta, reads]` / `[meta2, mmi]` 两路输入；输出 `MINIMAP2_ALIGN.out.bam` + `.out.index`（sorted BAM + bai）。
3. emit：`ch_index`、`minimap2_version`、`ch_align_bam`（`[meta, bam, bai]`，已排序索引）。
4. `conf/modules.config`：
   - `withName: MINIMAP2_INDEX`：`ext.args = { def p=(params.protocol=='DNA'||meta.is_transcripts)?'-x map-ont':'-x splice'; def k=params.protocol=='directRNA'?'-k14':''; def s=(params.stranded||params.protocol=='directRNA')?'-uf':''; def j=(params.protocol!='DNA'&&meta.bed)?"--junc-bed ${meta.bed}":''; [p,k,s,j].findAll{it}.join(' ') }`。
   - `withName: MINIMAP2_ALIGN`：`ext.args = { meta.is_transcripts ? '-ax map-ont --MD' : (params.protocol=='DNA' ? '-ax map-ont' : '-ax splice') }`，另加 `--MD`（DNA 变异或 flair variants 时）与 `-k14/-uf/--junc-bed` 按 params 组合的闭包（与 INDEX 同逻辑）。
   - 删除原 `SAMTOOLS_VIEW_BAM`（minimap2 组）下对 minimap2 无效的重复配置；`MINIMAP2_ALIGN` publishDir 保持。

#### A7. multiqc → 复用仓库已 vendored 的 `modules/nf-core/multiqc/`
1. 删除本地 `modules/local/multiqc.nf`；`workflows/nanoseq.nf` include 改为 `from '../modules/nf-core/multiqc/main'`。
2. 主流程 MULTIQC 调用改写（仓库版输入 4 参：`multiqc_files`、`multiqc_config`、`extra_multiqc_config`、`multiqc_logo`）：
   ```groovy
   ch_multiqc_files = ch_fastqc_multiqc.mix(
       ch_samtools_multiqc,
       ch_featurecounts_gene_multiqc,
       ch_featurecounts_transcript_multiqc,
       CUSTOM_DUMPSOFTWAREVERSIONS.out.mqc_yml,
       ch_workflow_summary.collectFile(name: 'workflow_summary_mqc.yaml')
   )
   MULTIQC ( ch_multiqc_files.collect().flatten().ifEmpty([]), ch_multiqc_config, ch_multiqc_custom_config.collect().ifEmpty([]), [] )
   ```
3. 输出引用：`MULTIQC.out.report`（原本地版 emit `report`），主流程仅用于 `multiqc_report` 变量（若引用保持同名即可）。

#### A8. qcat → `modules/nf-core/qcat/`
1. 复制 `qcat/` → `modules/nf-core/qcat/`（该模块版本输出即 `versions.yml` 旧版，无需改写）。
2. `workflows/nanoseq.nf`：
   - `QCAT ( ch_input_path.map{ it -> [ [id: it.baseName], it ] }, params.barcode_kit )`。
   - 输出改用 `QCAT.out.reads`（原 `QCAT.out.fastq`），后续 `.flatten().map{...}` 逻辑保持（reads 为 `[meta, *.fastq.gz]`，flatten 后为文件路径，与现状一致）。
3. `conf/modules.config`：`withName: QCAT` 增加 `ext.args = { (params.qcat_min_score ? "--min-score ${params.qcat_min_score}" : '') + (params.qcat_detect_middle ? " --detect-middle ${params.qcat_detect_middle}" : '') }`（原脚本内参数迁移）；publishDir 保持。

#### A9. samtools sort+index → 组合子流程 `subworkflows/local/samtools_sort_index/`
1. 新建 `subworkflows/local/samtools_sort_index/main.nf` + `meta.yml`：
   ```groovy
   include { SAMTOOLS_SORT  } from '../../modules/nf-core/samtools/sort/main'
   include { SAMTOOLS_INDEX } from '../../modules/nf-core/samtools/index/main'
   workflow SAMTOOLS_SORT_INDEX {
       take: ch_bam   // [meta, bam]
       main:
       SAMTOOLS_SORT ( ch_bam )
       SAMTOOLS_INDEX ( SAMTOOLS_SORT.out.bam )
       emit:
       bam = SAMTOOLS_SORT.out.bam.join(SAMTOOLS_INDEX.out.bai, by: [0])
       versions = SAMTOOLS_SORT.out.versions.mix(SAMTOOLS_INDEX.out.versions)
   }
   ```
2. `bam_sort_index_samtools.nf` 重构（见 A10/A11 合并说明）。
3. 删除本地 `modules/local/samtools_sort_index.nf`。
4. `conf/modules.config`：`SAMTOOLS_SORT_INDEX` 配置块删除（由 `SAMTOOLS_SORT` / `SAMTOOLS_INDEX` 分别接管）。

#### A10. samtools_view_bam → nf-core `SAMTOOLS_VIEW`
1. 删除本地 `modules/local/samtools_view_bam.nf`；`bam_sort_index_samtools.nf` include 改为 `from '../../modules/nf-core/samtools/view/main'`（仓库已 vendored，保留其旧版 versions.yml 输出）。
2. `conf/modules.config`：新增 `withName: SAMTOOLS_VIEW { ext.args = '--output-fmt bam' }`（原 SAMTOOLS_VIEW_BAM 配置块替换；SAM 转 BAM 需 `--output-fmt bam`，模块据此判定输出 `*.bam`）。注意 graphmap2/minimap2 两组共用同一进程名，合并为一个配置块。

#### A11. bam_sort_index_samtools.nf 整体重构（A9+A10 落点）
新增入参 `sorted_bam_input`（val，minimap2 传 true，graphmap2 传 false）：
- **minimap2（true）**：输入即 `[meta, sizes, is_transcripts, bam, bai]`，跳过 view/sort/index，直接 `ch_sam.map{ it -> [it[0], it[1], it[2], it[3], it[4]] }` 生成 `sortbam`，并 `BAM_STATS_SAMTOOLS( sortbam.map{ it -> [it[0], it[3], it[4]] }, ch_fasta )`。
- **graphmap2（false）**：保留现有两分支（call_variants 与否均改为「SAMTOOLS_VIEW → SAMTOOLS_SORT_INDEX 子流程」或「SAMTOOLS_VIEW → SAMTOOLS_SORT → SAMTOOLS_INDEX」）：
  - call_variants=true 分支：原 `SAMTOOLS_SORT_INDEX` 本地进程改为调用新子流程 `SAMTOOLS_SORT_INDEX ( SAMTOOLS_VIEW.out.bam )`，其输出 `bam_bai`（`[meta, bam, bai]`）按原逻辑 join。
  - call_variants=false 分支：维持现有 `SAMTOOLS_SORT` + `SAMTOOLS_INDEX` 用法。
- emit 保持：`sortbam`、`sortbam_stats_multiqc`、`samtools_versions`。
- `workflows/nanoseq.nf` 调用处：`BAM_SORT_INDEX_SAMTOOLS( ch_align_sam_or_bam, params.call_variants, ch_fasta, is_bam_input )`，其中 minimap2 传 `ch_align_bam`（`[meta, sizes, is_transcripts, bam, bai]` 需在 ALIGN_MINIMAP2 emit 前补齐 sizes/is_transcripts，或直接在子流程内补），graphmap2 传 `ch_align_sam`。

#### A12. sniffles → `modules/nf-core/sniffles/`
1. 复制 `sniffles/` → `modules/nf-core/sniffles/`。
2. **改写 versions 输出为旧版**（`sniffles --version | sed 's/.* //'`）。
3. `structural_variant_calling.nf`（sniffles 分支）：
   - `SNIFFLES( ch_view_sortbam.map{ it -> [it[0], it[3], it[4]] }, ch_fasta, [[:], []], true, false )`（tandem 空、vcf_output=true、snf_output=false）。
   - **删除** `SNIFFLES_SORT_VCF` + `SNIFFLES_TABIX_VCF`：`ch_sv_calls_vcf = SNIFFLES.out.vcf`、`ch_sv_calls_tbi = SNIFFLES.out.tbi`（官方已输出 gz+tbi）。
4. `conf/modules.config`：删除 `SNIFFLES_SORT_VCF` / `SNIFFLES_TABIX_VCF` 配置块；`withName: SNIFFLES` publishDir 保持。

#### A13. subread/featurecounts → `modules/nf-core/subread/featurecounts/`
1. 复制 `subread/featurecounts/` → `modules/nf-core/subread/featurecounts/`。
2. **改写 versions 输出为旧版**（`featureCounts -v 2>&1 | sed 's/featureCounts v//'`）。
3. `quantify_stringtie_featurecounts.nf` 重写 featureCounts 部分（官方单次单 meta，需跑两次）：
   ```groovy
   include { SUBREAD_FEATURECOUNTS as SUBREAD_FEATURECOUNTS_GENE } from '../../modules/nf-core/subread/featurecounts/main'
   include { SUBREAD_FEATURECOUNTS as SUBREAD_FEATURECOUNTS_TRANSCRIPT } from '../../modules/nf-core/subread/featurecounts/main'
   ...
   ch_fc_meta = [ [id:'stringtie', single_end:true, strandedness:'unstranded'] ]
   ch_bams = ch_sample.map{ it -> it[-1] }.collect()
   SUBREAD_FEATURECOUNTS_GENE( Channel.of([ch_fc_meta, ch_bams, ch_stringtie_merged_gtf]) )  // 注意合并为 tuple
   SUBREAD_FEATURECOUNTS_TRANSCRIPT( ... )
   ch_gene_counts = SUBREAD_FEATURECOUNTS_GENE.out.counts
   ch_transcript_counts = SUBREAD_FEATURECOUNTS_TRANSCRIPT.out.counts
   featurecounts_gene_multiqc = SUBREAD_FEATURECOUNTS_GENE.out.summary
   featurecounts_transcript_multiqc = SUBREAD_FEATURECOUNTS_TRANSCRIPT.out.summary
   featurecounts_version = SUBREAD_FEATURECOUNTS_GENE.out.versions.mix(SUBREAD_FEATURECOUNTS_TRANSCRIPT.out.versions)
   ```
4. `conf/modules.config`：
   - `withName: SUBREAD_FEATURECOUNTS_GENE`：`ext.args = { '-L -O -f -g gene_id -t exon' }`。
   - `withName: SUBREAD_FEATURECOUNTS_TRANSCRIPT`：`ext.args = { '-L -O -f --primary --fraction -F GTF -g transcript_id -t transcript --extraAttributes gene_id' }`。
   - 两者 publishDir `stringtie2/featureCounts`；删除原 `SUBREAD_FEATURECOUNTS` 配置块。
5. 说明：官方模块 `meta.single_end=true` 时不再加 `-p`；`strandedness='unstranded'` 时 `-s 0`，与本地行为一致。

### Part B：自定义模块 nf-core 结构补全 + nf-test（16 个）

每个模块执行：
1. 新建目录 `modules/local/{tool}/{process}/`（单过程工具用 `modules/local/{tool}/main.nf`，与 `longshot/` 一致），放入 `main.nf`（过程定义原样迁移）+ `meta.yml` + `environment.yml`（conda 依赖取自原模块 `conda` 行的 bioconda/conda-forge 包）。
2. 新增 `tests/main.nf.test` + `tests/main.nf.test.snap`（+ 按需 `tests/nextflow.config` 设置 ext.args / 资源），测试数据优先从 **`results/`**（历史运行真实产物）提取，参考文件（fasta/gtf）用 **`testdatasets/reference/`**，写法参照仓库已有 `longshot/tests/main.nf.test` 与 `flair/quantify/tests/main.nf.test`（`\${projectDir}/...` 绝对引用、`assertAll + snapshot`）。
3. `conf/modules.config` 中 `withName` 键不变（进程名不变），仅 include 路径变化。

**测试数据来源映射**（input ← 数据源；output 用于生成 snap）：

| 模块 | 测试输入数据源 | 输出（snap 校验） |
|---|---|---|
| `bam_rename` | `results/minimap2/K562_R1.sorted.bam` | 重命名 bam |
| `bambu` | `testdatasets/reference/chr22_23800000-23980000.{fa,gtf}` + `results/minimap2/K562_R1.sorted.bam`（及 .bai） | `counts_gene.txt`、`counts_transcript.txt`、`extended_annotations.gtf` |
| `deseq2` | `results/stringtie2/featureCounts/counts_gene.txt` | `deseq2.results.txt`（对照 `results/bambu/deseq2/deseq2.results.txt`） |
| `dexseq` | `results/stringtie2/featureCounts/counts_transcript.txt` | `dexseq.results.txt`（对照 `results/bambu/dexseq/dexseq.results.txt`） |
| `get_chrom_sizes` | `testdatasets/reference/chr22_23800000-23980000.fa` | `*.sizes` |
| `get_jaffal_ref` | 网络下载（Gencode 参考）→ 网络环境可跑；本地离线则 stub 测试 | tar.gz |
| `get_nanolyse_fasta` | 网络下载 lambda.fasta.gz → 同上 | `lambda.fasta.gz` |
| `get_test_data` | 网络下载 nf-core test-datasets → 同上 | 测试数据集目录 |
| `gtf2bed` | `testdatasets/reference/chr22_23800000-23980000.gtf` + `bin/gtf2bed` | `*.bed` |
| `jaffal` | `results/minimap2/K562_R1.sorted.bam` + reference fasta（JAFFAL 参考库用 `results/jaffal` 若有；否则 stub 测试） | 融合注释输出 |
| `m6anet_dataprep` | `testdatasets/modification_fast5_fastq/HEK293T-WT-rep1/fast5/` + `results/minimap2/HEK293T-WT_R1.sorted.bam` + reference fa/gtf | `data.json`、`data.log`（对照 `results/rna_modifications/m6anet/dataprep/`） |
| `m6anet_inference` | dataprep 产物 + model（dataprep 测试串联或 stub） | 位点调用结果 |
| `nanopolish_index_eventalign` | `testdatasets/.../fast5` + `results/minimap2/HEK293T-WT_R1.sorted.bam` + reference fa + `results/rna_modifications/nanopolish/*_summary.txt` | `*.eventalign` |
| `pepper_margin_deepvariant` | GPU 依赖，本地不可跑 → 结构完整 + **stub 测试**（官方容器 docker-only） | vcf |
| `samplesheet_check` | `samplesheets/test_nobc_nodx_stringtie_local.csv` + `bin/check_samplesheet.py` | 校验后 csv |
| `xpore_dataprep` | `testdatasets/.../fast5` + `results/minimap2/HEK293T-WT_R1.sorted.bam` + reference fa | `data.json`、`data.index`（对照 `results/rna_modifications/xpore/dataprep/`） |
| `xpore_diffmod` | dataprep 产物 + `results/rna_modifications/xpore/diffmod/diffmod_config.yml` | diffmod 输出 |

**测试数据落地约定**：将选中的结果产物复制到各模块 `tests/testdata/`（如 `modules/local/{tool}/tests/testdata/`）或复用 `testdatasets/`，**不得引用 `results/` 绝对路径**（results 为运行产物，会被清理/重跑覆盖）；`results/` 仅作为一次性提取源。需网络下载的 3 个模块（`get_jaffal_ref`、`get_nanolyse_fasta`、`get_test_data`）提供常规测试（联网）或 stub 测试（离线）二选一，默认补 stub 测试保证离线可用。

| 本地文件 | 新位置 | 涉及 include 修改 |
|---|---|---|
| `bam_rename.nf` | `modules/local/bam_rename/main.nf` | `workflows/nanoseq.nf` |
| `bambu.nf` | `modules/local/bambu/main.nf` | `workflows/nanoseq.nf` |
| `dexseq.nf` | `modules/local/dexseq/main.nf` | `differential_deseq2_dexseq.nf` |
| `get_chrom_sizes.nf` | `modules/local/get_chrom_sizes/main.nf` | `prepare_genome.nf` |
| `get_jaffal_ref.nf` | `modules/local/get_jaffal_ref/main.nf` | `rna_fusions_jaffal.nf` |
| `get_nanolyse_fasta.nf` | `modules/local/get_nanolyse_fasta/main.nf` | `workflows/nanoseq.nf` |
| `get_test_data.nf` | `modules/local/get_test_data/main.nf` | `workflows/nanoseq.nf` |
| `gtf2bed.nf` | `modules/local/gtf2bed/main.nf` | `prepare_genome.nf` |
| `jaffal.nf` | `modules/local/jaffal/main.nf` | `rna_fusions_jaffal.nf` |
| `m6anet_dataprep.nf` | `modules/local/m6anet/dataprep/main.nf` | `rna_modifications_xpore_m6anet.nf` |
| `m6anet_inference.nf` | `modules/local/m6anet/inference/main.nf` | `rna_modifications_xpore_m6anet.nf` |
| `nanopolish_index_eventalign.nf` | `modules/local/nanopolish/index_eventalign/main.nf` | `rna_modifications_xpore_m6anet.nf` |
| `pepper_margin_deepvariant.nf` | `modules/local/pepper_margin_deepvariant/main.nf` | `short_variant_calling.nf` |
| `samplesheet_check.nf` | `modules/local/samplesheet_check/main.nf` | `input_check.nf` |
| `xpore_dataprep.nf` | `modules/local/xpore/dataprep/main.nf` | `rna_modifications_xpore_m6anet.nf` |
| `xpore_diffmod.nf` | `modules/local/xpore/diffmod/main.nf` | `rna_modifications_xpore_m6anet.nf` |

> 注：多过程工具（m6anet、xpore、medaka、nanopolish）采用 `tool/process/main.nf` 两级结构；单过程工具采用 `tool/main.nf` 一级结构（与仓库 `longshot/`、`flair/*/` 一致）。

### Part C：主流程 `workflows/nanoseq.nf` 适配汇总

1. include 调整：
   - 删除本地 `QCAT`、`MULTIQC` include，改用 nf-core。
   - `GET_TEST_DATA`、`GET_NANOLYSE_FASTA`、`BAM_RENAME`、`BAMBU` 的 include 路径改为 `../modules/local/{tool}/main`。
2. QCAT 调用与输出名适配（A8）。
3. MULTIQC 调用改写为 4 参（A7）。
4. `ALIGN_MINIMAP2` / `ALIGN_GRAPHMAP2` 输出：
   - minimap2：`ch_align_sam` → `ch_align_bam`（`[meta, bam, bai]`）。
   - graphmap2：`ch_align_sam` 不变（`[meta, sizes, is_transcripts, sam]`）。
5. `BAM_SORT_INDEX_SAMTOOLS` 调用增加第 4 参 `sorted_bam_input`（A11）。
6. 其余（QCAT.out.fastq 后续 join、nanolyse、fusions 等）保持。

### Part D：配置与版本登记

1. `conf/modules.config` 变更汇总（见各 A 项）：新增/改写 `CUTESV`、`DEEPVARIANT_RUNDEEPVARIANT`、`GRAPHMAP2_ALIGN`、`MINIMAP2_INDEX`、`MINIMAP2_ALIGN`、`QCAT`、`SAMTOOLS_VIEW`、`SNIFFLES`、`SUBREAD_FEATURECOUNTS_GENE/_TRANSCRIPT`；删除 `DEEPVARIANT_TABIX_VCF/GVCF`、`SNIFFLES_SORT_VCF/TABIX_VCF`、`SAMTOOLS_SORT_INDEX`、原 `SAMTOOLS_VIEW_BAM`、原 `SUBREAD_FEATURECOUNTS`、原 `DESEQ2/DEXSEQ`（若改名则保留）。B 部分进程名不变，无需改动。
2. `modules.json`：登记新 vendored 模块（git_sha 取自 modules 仓库 git 历史）：
   - `cutesv`、`deepvariant/rundeepvariant`、`deseq2/differential`、`graphmap2/align`、`graphmap2/index`、`qcat`、`sniffles`、`subread/featurecounts`
   ```bash
   git -C /Users/siyangming/nextflow_nf_core/modules log --format=%H -1 -- modules/nf-core/<tool>/[<process>]
   ```
3. `nextflow.config`：无参数变更（manifest 版本保持 `3.1.1dev`，若需发布再升版；本改动记入 CHANGELOG）。

### Part E：文档、样本表与测试

1. `README.md`：Local testing 一节保持两条命令（不变），补充说明官方模块替换与 `DESEQ2` 双轨说明（vendored official 备用）。
2. `CHANGELOG.md`：在 `## 3.1.1dev` 下新增 `### Added / Fixed / Removed` 条目，记录模块官方化与结构补全。
3. `samplesheets/`：两个 local 测试样本表已存在且指向本地 testdatasets，无需改动（若测试暴露路径问题再修）。
4. `docs/`（README.md 顶栏及 `docs/README.md`）若有模块/结构描述，同步更新。

---

## 四、假设与决策

| 编号 | 决策 |
|---|---|
| D1 | **medaka_variant 保留为本地模块**：官方 nf-core `medaka` 仅实现 `medaka_consensus`（polishing），与变异检测语义不符。重构为 `modules/local/medaka/variant/`（用户确认）。 |
| D2 | **DESeq2 双轨**：官方 `deseq2/differential` 完整 vendored（含测试），本地 `deseq2.nf` 重构为 `modules/local/deseq2/`；`DIFFERENTIAL_DESEQ2_DEXSEQ` 继续使用本地模块以保证流程语义与测试稳定（用户确认"都要"）。 |
| D3 | **自定义模块补全含 nf-test**：main.nf + meta.yml + environment.yml + `tests/main.nf.test` + `tests/main.nf.test.snap`（按需 `nextflow.config`）；测试数据从 `results/` 提取后落到模块 `tests/testdata/` 或复用 `testdatasets/`，不引用 results 绝对路径（用户要求）。 |
| D4 | **版本输出旧版化**：所有新复制官方模块将 `topic: versions` 元组输出改写为 `path versions.yml`，以兼容现有 `CUSTOM_DUMPSOFTWAREVERSIONS`（最小改动原则）。 |
| D5 | **minimap2 走 BAM 输出**：官方 minimap2/align 不支持 SAM，采用 `bam_format=true` 直接产出 sorted BAM+bai；`BAM_SORT_INDEX_SAMTOOLS` 增加 `sorted_bam_input` 分支跳过 view/sort/index。 |
| D6 | **meta 内嵌文件路径**：`--junc-bed`、`--gtf` 等按样本参数通过 meta map（`meta.bed` / `meta.gtf`）传入，Nextflow 对 meta 内 path 自动 staging；若实现中验证失败，回退为不传该参数并在 CHANGELOG 记录。 |
| D7 | **两个 test*local** 指 README 文档化的 `test_nodx_flair_local` 与 `test_nodx_stringtie_local`（`rnamod_local` 不在本次验证范围，若其受影响另议）。 |
| D8 | 仓库已 vendored 的 nf-core 模块（`samtools/*`、`minimap2/*`、`multiqc`、`stringtie/*` 等）保持不动，仅复用；只新增复制缺失的官方模块。 |

---

## 五、验证步骤

```bash
# 0. 模块级 nf-test（B 部分全部自定义模块，联网+docker）
conda activate nextflow   # 或 nf-test 所在环境
nf-test test modules/local/bam_rename
nf-test test modules/local/bambu
nf-test test modules/local/deseq2
nf-test test modules/local/dexseq
nf-test test modules/local/get_chrom_sizes
nf-test test modules/local/get_jaffal_ref
nf-test test modules/local/get_nanolyse_fasta
nf-test test modules/local/get_test_data
nf-test test modules/local/gtf2bed
nf-test test modules/local/jaffal
nf-test test modules/local/m6anet/dataprep
nf-test test modules/local/m6anet/inference
nf-test test modules/local/nanopolish/index_eventalign
nf-test test modules/local/pepper_margin_deepvariant
nf-test test modules/local/samplesheet_check
nf-test test modules/local/xpore/dataprep
nf-test test modules/local/xpore/diffmod
# 首次生成 snap：nf-test test <dir> --update-snapshot

# 1. 语法检查（DSL2 解析）
nextflow run main.nf -profile test_nodx_stringtie_local,docker -stub-run \
    --outdir results/test_nodx_stringtie_stub   # 可选，快速冒烟

# 2. 两个本地测试（Docker，要求通过）
nextflow run . -profile test_nodx_stringtie_local,docker -resume --outdir results/test_nodx_stringtie
nextflow run . -profile test_nodx_flair_local,docker    -resume --outdir results/test_nodx_flair

# 3. 变体调用路径（若环境允许，可选补充验证）
nextflow run . -profile test_nodx_vc,docker -resume --outdir results/test_nodx_vc

# 4. 检查版本收集产物
#    results/*/pipeline_info/software_versions.yml 应包含替换后各工具版本

# 5. 文档一致性
#    - modules.json 与 modules/nf-core/ 实际目录一致
#    - README.md / CHANGELOG.md 已更新
```

验收标准：
- [ ] B 部分 16 个自定义模块均含 `tests/main.nf.test` + `tests/main.nf.test.snap`，`nf-test test` 全部通过（联网模块至少 stub 通过）。
- [ ] `test_nodx_stringtie_local` 与 `test_nodx_flair_local` 两条命令全程成功（exit 0，multiqc 报告生成）。
- [ ] `modules/local/` 下不再存在平铺 `.nf` 模块（全部为 `tool/` 或 `tool/process/` 目录结构）。
- [ ] 替换的 12 个模块在 `modules/nf-core/` 对应位置可用，`modules.json` 已登记。
- [ ] `software_versions.yml` 含 cutesv/deepvariant/graphmap2/qcat/sniffles/subread 等新版本信息（有触发的路径）。
- [ ] README（Local testing 命令）、CHANGELOG（3.1.1dev 条目）已更新。

---

## 六、实施顺序（执行阶段 todo 参考）

1. Part A 复制官方模块 + versions 旧版化（A1–A13，剔除 A5 的 medaka）
2. Part A 子流程/主流程适配（按模块分组逐个改，保持可运行）
3. Part B 自定义模块结构补全 + include 路径更新
4. Part B 自定义模块 nf-test：从 `results/` 提取测试数据到 `tests/testdata/`，编写 `main.nf.test`，生成 snap，`nf-test test` 逐个通过
5. Part D modules.config / modules.json 更新
6. 跑通两个 test*local（迭代修复）
7. Part E 文档（README / CHANGELOG）与收尾
