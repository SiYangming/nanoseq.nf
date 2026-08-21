# AGENTS.md — Nextflow Pipelines Universal Rules

> **Purpose**: This document defines universal conventions, change management rules, and version bumping policies for all Nextflow pipelines under `/Users/siyangming/nextflow_nf_core/`. Any AI assistant making changes to these pipelines MUST follow these rules.

**Included Pipelines**:
| Pipeline | Path | Current Version | Status |
|----------|------|-----------------|--------|
| nf-core/circdna | `circdna.nf/` | v3.2.0 | Stable release |
| nf-core/circrna | `circrna.nf/` | 0.0.1dev | Pre-release development |

---

## 1. Universal Pipeline Architecture

### 1.1 Standard Directory Layout

```
{pipeline}.nf/
├── main.nf                          # ENTRY POINT
├── nextflow.config                  # GLOBAL CONFIG (params, profiles, version)
├── nextflow_schema.json             # PARAMETER SCHEMA (auto-generated)
├── modules.json                     # MODULE MANIFEST
├── CHANGELOG.md                     # VERSION HISTORY (keepachangelog.com format)
├── LICENSE
├── README.md
│
├── workflows/
│   └── {pipeline}.nf                # TOP-LEVEL WORKFLOW
│
├── subworkflows/
│   ├── local/                       #   Custom subworkflows
│   └── nf-core/                     #   Vendored nf-core subworkflows
│
├── modules/
│   ├── local/                       #   Custom modules
│   └── nf-core/                     #   Vendored nf-core modules
│
├── conf/
│   ├── base.config                  #   Default resource allocation
│   ├── modules.config               #   Per-module config overrides
│   ├── igenomes.config              #   Reference genome paths
│   ├── test.config                  #   CI test profile
│   ├── test_local.config            #   Local test profile
│   ├── server.config                #   Server execution profile
│   └── ...                          #   Additional profiles
│
├── samplesheets/                    #   All samplesheets (single source of truth)
├── scripts/                         #   Utility scripts
├── bin/                             #   Bin scripts (available to processes)
├── lib/                             #   Groovy library
├── assets/                          #   Static assets
├── testdatasets/                    #   Test data
└── docs/                            #   Documentation
```

### 1.2 Required Top-Level Files

| File | Purpose | Rule |
|------|---------|------|
| `main.nf` | Pipeline entry point | Must include `PIPELINE_INITIALISATION` and `PIPELINE_COMPLETION` |
| `nextflow.config` | Global configuration | Must set `version` and `nextflowVersion` in manifest block |
| `nextflow_schema.json` | Parameter schema | Auto-generated via `nf-core schema build` |
| `modules.json` | Module manifest | Lists all vendored modules with versions |
| `CHANGELOG.md` | Version history | Follow [Keep a Changelog](https://keepachangelog.com/) format |
| `conf/base.config` | Default resources | Define labels: `process_single`, `process_low`, `process_medium`, `process_high`, `process_long` |
| `conf/modules.config` | Module overrides | `ext.args`, `ext.prefix`, `publishDir` for each process |

---

## 2. CHANGELOG Rules

### 2.1 Format Convention

All pipelines MUST use the same CHANGELOG format based on [Keep a Changelog](https://keepachangelog.com) and [Semantic Versioning](https://semver.org):

```markdown
# nf-core/{pipeline}: Changelog

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0/).

## {version} - [{date}]

### Credits

Special thanks to the following for their input and contributions:

- [author](https://github.com/author)

### Enhancements & fixes

- **Change title**: Description of the change
- **Another change**: Description

### Dependencies

- Software: old_version → new_version

### Deprecated

- List deprecated features

### `Added`  (for dev versions)
### `Fixed`  (for dev versions)
### `Removed` (for dev versions)
```

### 2.2 When to Update CHANGELOG

**MANDATORY**: Update CHANGELOG.md BEFORE committing changes when:

| Change Type | Description | Version Bump |
|------------|-------------|-------------|
| New feature | New module, parameter, or functionality | Minor (0.X.0 → 0.Y.0) |
| Bug fix | Fix existing behavior without feature change | Patch (0.0.X → 0.0.Y) |
| Breaking change | Incompatible API/schema change | Major (X.0.0 → Y.0.0) |
| Documentation only | README, docs update | Patch (0.0.X → 0.0.Y) |
| Samplesheet update | Data changes only | Patch (0.0.X → 0.0.Y) |
| Config optimization | Performance/resource tuning | Patch (0.0.X → 0.0.Y) |
| Code refactoring | Internal restructuring | Patch or Minor depending on impact |

### 2.3 CHANGELOG Entry Template

For each commit that requires a CHANGELOG update, add an entry under the current version section:

```markdown
## {next_version} - [{YYYY-MM-DD}]

### Enhancements & fixes

- **{short_title}**: {detailed_description}

### Dependencies

- {software}: {old} → {new}
```

### 2.4 Dev Version Format

Pre-release development versions use `{version}dev` suffix (e.g., `0.0.1dev`):

```markdown
## 0.0.1dev - [2026-07-28]

### `Added`
- New samplesheet processing script

### `Fixed`
- Path resolution for species directories

### `Removed`
- Redundant `circdna_all.csv` file
```

---

## 3. Version Bumping Rules

### 3.1 Semantic Versioning (SemVer)

All pipelines follow [Semantic Versioning 2.0.0](https://semver.org/spec/v2.0.0.html):

```
MAJOR.MINOR.PATCH
```

| Component | When to Bump | Example |
|-----------|-------------|---------|
| **MAJOR** | Breaking changes (incompatible API/schema/samplesheet) | 3.2.0 → 4.0.0 |
| **MINOR** | New features (backward-compatible) | 3.2.0 → 3.3.0 |
| **PATCH** | Bug fixes, config tweaks, docs, samplesheet updates | 3.2.0 → 3.2.1 |

### 3.2 Where Version is Stored

The pipeline version is stored in **two locations** that MUST be kept in sync:

1. **`nextflow.config`** — manifest block:
   ```groovy
   manifest {
       nextflowVersion = '!>=25.04.8'
       version         = '3.2.0'  // ← UPDATE THIS
   }
   ```

2. **`CHANGELOG.md`** — version header:
   ```markdown
   ## 3.2.0 - [2026-07-27]
   ```

3. **`nextflow_schema.json`** — auto-generated, version embedded in schema (run `nf-core schema build`)

### 3.3 Version Bumping Procedure

**Step 1**: Determine bump type (MAJOR/MINOR/PATCH) based on change type (see Section 2.2)

**Step 2**: Update `nextflow.config`:
```groovy
// Before
version = '3.2.0'
// After (PATCH bump)
version = '3.2.1'
```

**Step 3**: Update `CHANGELOG.md` — add new version section at top

**Step 4**: Regenerate schema:
```bash
conda activate nextflow
nf-core schema build
```

**Step 5**: Commit with conventional commit format:
```bash
git commit -m "release: v{version}"
```

### 3.4 Pre-Release Versioning

For development/in-progress work, use `dev` suffix:

```
0.0.1dev → 0.0.2dev → 0.0.1 (release)
```

| Format | Meaning | Example |
|--------|---------|---------|
| `0.0.1dev` | Pre-release (not yet released) | circrna.nf current state |
| `0.0.1` | First release | When circrna.nf is published |
| `3.2.0` | Stable release | circdna.nf current state |

**Rule**: A `dev` version becomes a release version when:
- Tests pass
- Documentation is updated
- CHANGELOG is finalized
- Git tag is created

### 3.5 Version → Samplesheet Compatibility Mapping

| Pipeline | Version | Samplesheet Format | Notes |
|----------|---------|-------------------|-------|
| circdna.nf | v3.2.0 | `sample,fastq_1,fastq_2,data_type` | Production: `data_type` (camelCase) |
| circdna.nf | < v3.2.0 | `sample,fastq_1,fastq_2` | No `data_type` column |
| circrna.nf | 0.0.1dev | `sample,fastq_1,fastq_2` | Under development |

---

## 4. Per-Pipeline Version Rules

### 4.1 circdna.nf — Stable Release

**Current Version**: v3.2.0  
**Versioning**: Full semantic versioning (MAJOR.MINOR.PATCH)  
**Release State**: Production-ready

**Version History & Rules**:

| Version Range | Key Changes | Bump Type |
|--------------|-------------|-----------|
| 1.0.0 → 1.x.x | Initial releases, Circle-Map, Circle-Finder, AmpliconArchitect | MAJOR |
| 2.0.0 | MultiQC, modular subworkflows, CNVkit, SE support | MAJOR |
| 3.0.0 | Species expansion (15 species), samplesheet standardization, genome param | MAJOR |
| 3.1.0 | Sample-level incremental caching, Picard MarkDuplicates fix | MINOR |
| 3.2.0 | Incremental cache refactor, auto single/paired-end detection, config optimization | MINOR |

**When to BUMP circdna.nf version**:
- **MAJOR** (→ 4.0.0): Changes to samplesheet format, mode selection logic, or removal of backward-compatible features
- **MINOR** (→ 3.3.0): New modes, new modules, new parameters, significant performance improvements
- **PATCH** (→ 3.2.1): Bug fixes, config tweaks, samplesheet data updates, documentation

**Key Rule**: circdna.nf is a published pipeline. Every change to `nextflow.config` manifest version MUST be accompanied by a CHANGELOG update.

### 4.2 circrna.nf — Pre-Release Development

**Current Version**: 0.0.1dev  
**Versioning**: Pre-release semantic versioning  
**Release State**: Active development

**Versioning Rules**:
- Use `{version}dev` suffix during development
- Do NOT bump MAJOR or MINOR until first release
- `0.0.1dev → 0.0.2dev → ... → 0.0.1` (first release)
- CHANGELOG format uses `Added`, `Fixed`, `Removed`, `Deprecated` sections

**When to BUMP circrna.nf version**:
- During development: bump PATCH dev (`0.0.1dev → 0.0.2dev`) for any significant change
- First release: remove `dev` suffix, bump to `0.1.0` or `1.0.0`

### 4.3 bio.nf — 已移除（Archived）

> **2026-08-16 移除**：bio.nf 已整体删除。其全部模块已收归到对应流程的 `modules/local/` 管理（详见第 12 节），剩余无引用的 nf-core 标准模块（minimap2/index、samtools/faidx|index|sort|view）不再保留，需要时直接从 nf-core/modules 官方安装。历史构建文档已归档至各目标流程的 `.trae/`。

**历史收归清单**：
| 模块 | 收归目标 | 备注 |
|------|----------|------|
| `fastqdl/`、`kingfisher/` | fetchngs.nf | `modules/local/` |
| `flair/`、`longshot/`、`minimap2/align/` + 子流程 | nanoseq.nf | `modules/local/`；isoseq.nf 另复制 `flair/` 并新增 `flair` entrypoint |
| `cresil/`、`ecc_finder/`、`flye/`、`eccsplorer/` | circdna.nf | `modules/local/` |

---

## 5. Universal Code Change Rules

### 5.1 When Adding a New Module

**Files to update**:
1. `modules/local/{module_name}/{process}/main.nf` — Module logic
2. `modules/local/{module_name}/{process}/meta.yml` — Module metadata
3. `modules/local/{module_name}/{process}/environment.yml` — Conda environment
4. `modules.json` — Add module entry with version
5. `conf/modules.config` — Add resource/publishDir config
6. `CHANGELOG.md` — Add entry under current version

**Version bump**: MINOR (new feature)

### 5.2 When Modifying Existing Module

**Files to update**:
1. `modules/local/{module_name}/{process}/main.nf` — Module logic
2. `modules/local/{module_name}/{process}/meta.yml` — Update version/description
3. `conf/modules.config` — Update resource config if changed
4. `CHANGELOG.md` — Add entry

**Version bump**: PATCH (bug fix) or MINOR (enhancement)

### 5.3 When Modifying Samplesheet Data

**Files to update**:
1. Master samplesheet (e.g., `circdna_ngs_clean.csv`)
2. Run `scripts/update_samplesheets.py` to regenerate species files
3. Verify with `SraRunInfo_eccDNA_all2.csv` for species correctness
4. `CHANGELOG.md` — Add entry

**Version bump**: PATCH (data update)

### 5.4 When Modifying Pipeline Parameters

**Files to update**:
1. `nextflow.config` — Add/modify params
2. Run `nf-core schema build` to regenerate `nextflow_schema.json`
3. `conf/test_local.config` — Update test params
4. `conf/test.config` — Update CI test params
5. `CHANGELOG.md` — Add entry

**Version bump**: PATCH or MINOR (if new param is significant)

### 5.5 When Adding/Modifying Subworkflow

**Files to update**:
1. `subworkflows/local/{subworkflow}/main.nf`
2. `subworkflows/local/{subworkflow}/meta.yml`
3. `workflows/{pipeline}.nf` — Include and wire
4. `conf/modules.config` — Resource overrides
5. `CHANGELOG.md`

**Version bump**: MINOR (new subworkflow = new feature)

### 5.6 When Changing Pipeline Version

**This is the single most important rule**:

| File | Location | What to Update |
|------|----------|---------------|
| `nextflow.config` | `manifest { version = 'X.Y.Z' }` | Update version string |
| `CHANGELOG.md` | `## X.Y.Z - [YYYY-MM-DD]` | Add new version section |
| `nextflow_schema.json` | Auto-generated | Run `nf-core schema build` |

**MANDATORY**: These three files MUST be updated together. Never update just one.

### 5.7 When Changing nextflowVersion

In `nextflow.config`:
```groovy
manifest {
    nextflowVersion = '!>=25.04.8'  // Update when requiring newer Nextflow
}
```

**Version bump**: MINOR or MAJOR (if Nextflow version requirement changes significantly)

---

## 6. Git Workflow

### 6.1 Branch Strategy

| Branch | Purpose | Version Rule |
|--------|---------|-------------|
| `master` | Production-ready | Tagged with release version |
| `circdnalr` | Long-read development | Based on master, merges back |
| `circrna` | circRNA development | Separate pipeline repo |
| Feature branches | Feature-specific | Rebase onto master before PR |

### 6.2 Commit Message Convention

Follow [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>(<scope>): <subject>

<body>
```

| Type | Description | Version Bump |
|------|-------------|-------------|
| `feat` | New feature | MINOR |
| `fix` | Bug fix | PATCH |
| `docs` | Documentation | PATCH |
| `refactor` | Code restructuring | PATCH/MINOR |
| `perf` | Performance improvement | PATCH/MINOR |
| `test` | Adding/updating tests | — (no bump) |
| `chore` | Maintenance | — (no bump) |
| `build` | Build system changes | PATCH |
| `ci` | CI/CD changes | — (no bump) |
| `release` | Version bump | See Section 3 |

**Examples**:
```
feat(integrated): add ECC_SCORE mode with configurable weights
fix(samplesheet): correct Oryza_sativa path for ERR1830502-508
refactor(cache): decouple SAMPLESHEET_CHECK from channel creation
docs(usage): add server run guide with species examples
release: v3.2.0
```

### 6.3 Pre-Commit Hooks

Before committing:
1. Run `nf-core lint` to check pipeline linting
2. Run `nf-core schema build` if params changed
3. Run `nf-test test` if tests exist
4. Update CHANGELOG.md

### 6.4 Release Procedure

For a new release version:

```bash
# 1. Update version in nextflow.config
# 2. Update CHANGELOG.md
# 3. Regenerate schema
conda activate nextflow
nf-core schema build

# 4. Commit
git add -A
git commit -m "release: v{version}"

# 5. Tag
git tag -a v{version} -m "Release v{version}"

# 6. Push
git push origin master --tags

# 7. Update GitHub release
```

---

## 7. Testing & Validation

### 7.1 Schema Validation
```bash
conda activate nextflow
nf-core schema build          # Regenerate schema
nf-core validate              # Validate pipeline
nf-core lint                  # Lint pipeline
```

### 7.2 Samplesheet Validation
```bash
python bin/check_samplesheet.py samplesheets/{file}.csv /tmp/test_out.csv FASTQ
```

### 7.3 Local Test Run
```bash
nextflow run main.nf -profile test_local
nextflow run main.nf -profile test_integrated
```

### 7.4 Full Pipeline Run
```bash
nextflow run main.nf \
    -profile docker \
    --input samplesheets/{target}_eccDNA.csv \
    --genome {species} \
    --mode {mode} \
    --outdir results
```

---

## 8. Cross-Pipeline Dependencies

### 8.1 Shared Resources

| Resource | Location | Used By |
|----------|----------|---------|
| `SraRunInfo_eccDNA_all2.csv` | `circdna.nf/samplesheets/` | circdna.nf, circrna.nf |
| `species_samplesheets/` | `circdna.nf/samplesheets/` | circdna.nf, circrna.nf |
| `scripts/update_samplesheets.py` | `circdna.nf/scripts/` | circdna.nf |
| nf-core/modules | `modules/nf-core/` | circdna.nf, circrna.nf |

### 8.2 Sync Rules

When syncing changes between pipelines:
1. **Copy files directly** — avoid cherry-pick due to frequent conflicts
2. **Only sync explicitly requested directories** — never blindly sync
3. **Always verify with SraRunInfo** — check species classification before syncing
4. **Update both CHANGELOGs** — if changes affect both pipelines

---

## 9. Common Issues & Rules

### 9.1 When in Doubt About Version Bump

| Scenario | Bump | Reason |
|----------|------|--------|
| Fixed a typo in a script | PATCH | Bug fix |
| Added a new parameter | MINOR | New user-facing feature |
| Removed a required column from samplesheet | MAJOR | Breaking change |
| Updated sample data (same samplesheet format) | PATCH | Data update only |
| Changed default value of a parameter | PATCH or MINOR | Depends on impact |
| Added a new pipeline mode | MINOR | New feature |
| Changed channel/data flow architecture | MAJOR or MINOR | Depends on backward compatibility |
| Updated documentation only | PATCH | No code change |

### 9.2 When NOT to Bump Version

- Adding comments
- Whitespace changes
- Git operations
- IDE config changes
- Temporary/test code
- `.gitignore` updates

### 9.3 Mandatory Review Checklist

Before declaring work complete:

- [ ] CHANGELOG.md updated under current version
- [ ] nextflow.config version matches CHANGELOG
- [ ] nextflow_schema.json regenerated (if params changed)
- [ ] Tests pass (`nf-test test` or `nextflow run -profile test_local`)
- [ ] No lint errors (`nf-core lint`)
- [ ] Samplesheet paths verified against SraRunInfo metadata
- [ ] All referenced config files updated (test profiles, etc.)

---

## 10. Pipeline-Specific Memory

### 10.1 circdna.nf
- **AGENTS.md**: `circdna.nf/AGENTS.md` — comprehensive architecture doc (543 lines)
- **Active modes**: `reference`, `eccdna`, `integrated`
- **Key subworkflows**: `bam_preprocessing`, `eccdna_mode`, `reference_mode`, `integrated_mode`
- **Samplesheet format**: `sample,fastq_1,fastq_2,data_type` (camelCase `data_type`)
- **Test samplesheet**: `samplesheets/samplesheet_local.csv`

### 10.2 circrna.nf
- **Pipeline status**: Pre-release development
- **Key modules**: CIRI, CIRCexplorer2, find_circ, mapSplice, circRNA_finder, circtools
- **Samplesheet format**: `sample,fastq_1,fastq_2` (standard format)
- **Test config**: `conf/test_local.config`

### 10.3 bio.nf
- **Status**: 已于 2026-08-16 整体移除；模块收归至 nanoseq.nf / fetchngs.nf / circdna.nf 的 `modules/local/`（见第 12 节），历史构建文档归档至各目标流程 `.trae/`
- **Former nature**: Module collection（无版本管理，各模块 `meta.yml` 自带版本）

---

## 11. Docker 用户映射 A+C 标准设置规范

> **Purpose**: 统一所有 Nextflow 流程的 Docker 容器权限配置，从源头避免 work 目录文件归属 root 的问题。
>
> **注意**：`docker.userEmulation`（原 B 层）在 Nextflow 26.04+ 已被移除，设置后仅产生警告无实际效果。A 层 + C 层已充分覆盖用户映射需求，原 A+B+C 三层方案已简化为 A+C 两层方案。

### 11.1 两层方案定义

| 层级 | 参数 | 作用时机 | 作用 |
|------|------|----------|------|
| **A（预防层）** | `docker.runOptions = '-u $(id -u):$(id -g)'` | 容器启动前 | 显式将宿主机 UID/GID 传入容器，所有进程以普通用户身份运行 |
| **C（兜底层）** | `docker.fixOwnership = true` | 任务结束后 | Nextflow 对 work 目录执行 `chown -R` 修复文件所有权 |

**A+C 两层共存**：A 在容器启动时即以宿主机用户身份运行，C 在任务结束后兜底修复（文件已正确归属时为 no-op）。

### 11.2 标准配置位置

| 流程类型 | 配置文件 | 配置位置 |
|----------|----------|----------|
| 标准 nf-core 流程（circdna/circrna/isoseq/fetchngs/riboseq/nanoseq/rnaseq） | `nextflow.config` | `profiles { docker { <HERE> } }` 块内 |
| 流程模块测试（`modules/local/*/tests/`） | `tests/nextflow.config` | 顶层 `docker { <HERE> }` 块内 |

### 11.3 标准配置行

**标准 nf-core 流程**（`profiles → docker` 块内）：
```groovy
docker {
    docker.enabled         = true
    docker.runOptions      = '-u $(id -u):$(id -g)'
    docker.fixOwnership    = true
    // ... 其他引擎开关
}
```

**模块测试配置**（顶层 `docker` 块内）：
```groovy
docker {
    enabled = true
    runOptions = '-u $(id -u):$(id -g) --platform linux/amd64'
    fixOwnership = true
}
```

### 11.4 禁止重复设置

- **`server.config` 中不得重复设置 A/C**：`server.config` 的 `docker { }` 块仅保留 `enabled = true`（确保 `-profile server` 能启用 Docker），权限设置由 `docker` profile 提供
- 使用方式：`-profile docker,server`（组合 profile 才能同时获得权限设置和服务器资源配置）
- **`emulate_amd64`/`arm`/`gpu` profile 中的 `runOptions` 不视为重复**：它们是 A 的扩展写法（附带 `--platform` 或 `--gpus` 参数）

### 11.5 新增流程时的检查清单

- [ ] 在 `nextflow.config → profiles → docker { }` 块内同时设置 A+C
- [ ] 确认 `server.config`（如有）的 `docker { }` 块仅含 `enabled = true`
- [ ] 确认 `emulate_amd64`/`arm` profile 的 `runOptions` 以 `-u $(id -u):$(id -g)` 开头

---

## 12. 第三方模块构建工作流程

> **Purpose**: 规范将新软件工具集成到 Nextflow 流程时的判断顺序与实施步骤。
>
> **核心原则（2026-08-16 更新）**：nf-core 没有对应模块时，**直接在目标流程的 `modules/local/` 中构建和管理**。原第三方模块集合 `bio.nf` 已整体移除，不再作为模块构建中转站。

### 12.1 工作流程总览

当需要集成新软件工具到 Nextflow 流程时，按以下顺序判断和实施：

1. **首选 nf-core 模块**：检查 [nf-core/modules](https://github.com/nf-core/modules) 是否已有该工具的模块，有则按官方标准安装到 `modules/nf-core/`
2. **目标流程 `modules/local/` 自建模块**：若 nf-core 未提供，直接在目标流程（如 fetchngs.nf/circdna.nf）的 `modules/local/` 目录中构建符合 nf-core 标准的模块，并在该流程内测试验证
3. **运行环境获取**：
   - 优先使用 bioconda 提供的 conda 包
   - 优先使用 quay.io/biocontainers 提供的 Docker 镜像
   - 若 bioconda 不可用：构建自定义 conda 包，推送至用户 anaconda.org 频道
   - 若 biocontainers 不可用：构建自定义 Docker 镜像，推送至用户 quay.io 频道
4. **接入流程**：在 `modules/local/` 中完成构建与 nf-test 验证后，直接在本流程 `include`，在 `conf/modules.config` 中配置资源与 `publishDir`，并在 `modules.json`（如有）中登记版本

> **已收归先例**：
> - `fastqdl/`、`kingfisher/` 已从 bio.nf 收归至 [fetchngs.nf](file:///Users/siyangming/nextflow_nf_core/fetchngs.nf/modules/local) 的 `modules/local/` 统一管理。
> - `flair/`、`longshot/`、`minimap2/align/` 及子流程 `flair_pipeline`、`minimap2_longshot_flair` 已从 bio.nf 收归至 [nanoseq.nf](file:///Users/siyangming/nextflow_nf_core/nanoseq.nf/modules/local) 的 `modules/local/` 统一管理；isoseq.nf 同时复制 `flair/` 至其 `modules/local/flair/` 并新增 `flair` entrypoint（fastq 全长转录本分析）。
> - `cresil/`、`ecc_finder/`、`flye/`、`eccsplorer/` 已收归至 [circdna.nf](file:///Users/siyangming/nextflow_nf_core/circdna.nf/modules/local) 的 `modules/local/`。
> - **2026-08-16**：bio.nf 已整体移除（剩余无引用的 nf-core 标准模块不再保留）；其 `.trae` 构建文档已归档至各目标流程 `.trae/`。

### 12.2 用户频道信息

| 频道类型 | 频道地址 | 用途 |
|---------|---------|------|
| conda | `https://anaconda.org/yangmingsi` | 推送自定义 conda 包（anaconda.org 用户名为 `YangmingSi`，channel 不区分大小写） |
| Docker | `quay.io/bioinfortools` | 推送自定义 Docker 镜像（quay.io 登录账户为 `bioinfortools`） |

**版本一致性规则**：conda 包与 Docker 镜像版本号必须保持一致，便于追溯。

### 12.3 目标流程 `modules/local/` 模块构建规范

在目标流程（如 fetchngs.nf/circdna.nf）中创建新分支（分支名使用软件名，如 `eccsplorer`），在 `modules/local/` 下构建模块，目录结构：

```
{pipeline}.nf/modules/local/{tool_name}/
├── main.nf              # Process 定义
├── meta.yml             # 模块元数据
├── environment.yml      # Conda 环境
├── nextflow.config      # 模块级配置（ext.args、publishDir，按需）
└── tests/
    ├── main.nf.test     # nf-test 测试用例
    └── nextflow.config  # 测试配置（含 --platform linux/amd64）
```

要求：
- 遵循 nf-core 模块标准
- 支持 `task.ext.args` 和 `task.ext.prefix`
- 包含 stub 模式支持
- 测试通过 `nf-test test` 验证
- 测试数据置于 `testdata/` 或模块根目录（如 `sra_ids_test.csv`），不得引用其他仓库的绝对路径

### 12.4 自定义 Conda 包构建流程

当 bioconda 不可用时：

1. 创建 `conda-recipe/` 目录，包含 `meta.yaml` 和 `build.sh`
2. `meta.yaml` 声明包名、版本、依赖（Python/R 包 + 系统级工具）
3. `build.sh` 从源码仓库克隆并配置
4. 本地构建验证：`conda build conda-recipe/` + `conda create -n test --use-local <package>`
5. 使用 testdata 验证可执行
6. 登录 anaconda.org，使用 `anaconda upload` 推送至用户频道
7. environment.yml 中使用 `- yangmingsi::<package>=<version>` 引用

### 12.5 自定义 Docker 镜像构建流程

当 biocontainers 不可用时：

1. 编写 Dockerfile，优先基于自定义 conda 包（`conda install -c yangmingsi <package>`），否则直接从源码安装
2. 安装所有系统级依赖
3. 配置软件的第三方工具路径（如 lib/config.py）
4. 本地构建：`docker build -t <package>:<version> .`
5. 使用 testdata 验证可运行
6. 推送至 `quay.io/bioinfortools/<package>:<version>`
7. main.nf 的 container 指向该镜像

### 12.6 示例：ECCsplorer 集成

以 ECCsplorer（https://github.com/crimBubble/ECCsplorer）集成为例：

| 步骤 | 操作 | 产物 |
|------|------|------|
| 1. 调研 | 检查 bioconda/biocontainers | 确认不可用 |
| 2. Conda 包 | 构建 conda-recipe，推送至 anaconda.org | `yangmingsi::eccsplorer=2022.01.1.1` |
| 3. Docker 镜像 | 基于 conda 包构建，推送至 quay.io | `quay.io/bioinfortools/eccsplorer:2022.01.1.1` |
| 4. 目标流程模块 | 在 `eccsplorer` 分支构建模块 | `circdna.nf/modules/local/eccsplorer/` |
| 5. 流程接入 | 配置 `conf/modules.config`、登记模块版本 | 替换占位实现 |

### 12.7 检查清单

新增软件集成时的检查清单：

- [ ] 已检查 nf-core/modules 是否已有该模块
- [ ] 已检查 bioconda 是否有该 conda 包
- [ ] 已检查 quay.io/biocontainers 是否有该 Docker 镜像
- [ ] conda 包已构建并推送至 `https://anaconda.org/yangmingsi/<package>`
- [ ] Docker 镜像已构建并推送至 `quay.io/bioinfortools/<package>:<version>`
- [ ] 目标流程 `modules/local/` 中模块已构建并通过 nf-test 测试
- [ ] 模块已配置于目标流程 `conf/modules.config` 并登记版本（如有 `modules.json`）
- [ ] environment.yml 已正确引用 `yangmingsi::<package>`
- [ ] main.nf 的 container 已指向正确镜像
- [ ] conda 包与 Docker 镜像版本号一致

---

*Last updated: 2026-08-16*
*Based on actual pipeline structures and verified conventions across circdna.nf, circrna.nf, nanoseq.nf, isoseq.nf, and fetchngs.nf*