# Program Global Checker

一个跨平台的「项目整体性检验」Skill：为 AI Agent 对项目做全面检验时提供标准范式与指标要求，消灭「检验死角」。

- **全面扫描 + 自动修复 + 递归复检**：自动修「必须」问题直到收敛，输出简洁报告；「锦上添花」细节会咨询你。
- **可迁移**：一个 `SKILL.md` 即可在 DSH、OpenAI Codex、Claude Code 三个平台生效。

## 这个 Skill 解决什么痛点

用户让 Agent 做「项目整体性检验」时，Agent 的检验策略往往靠临场发挥、缺乏标准范式，导致在细节处出现检验死角、埋下隐患。本 Skill 把检验固化为：

- **7 阶段标准流程（Stage 0–6）**：范围确认 → 事实采集 → 覆盖矩阵 → 分维度检查 → 死角扫描 → 汇总分流 → 简洁输出
- **10 个标准检验维度**：结构 / 正确性 / 健壮性 / 质量 / 依赖 / 安全 / 性能 / 测试 / 文档 / 可迁移
- **组件 × 维度覆盖矩阵 + 死角清单**：证明「没有漏掉角落」
- **自动修复 + 递归复检**：按「严重级 × 置信度」自动修（confirmed 的必须级），递归复检直到连续两次无必须问题
- **严重级 + 证据分级**：内部决策用（决定「必须修」还是「咨询」），不输出长篇报告

## 目录结构

```
├── SKILL.md                  # 入口：流程引擎 + 维度索引
├── install.sh                # 自适应安装脚本（macOS / Linux / WSL）
├── install.ps1               # 自适应安装脚本（Windows PowerShell）
├── references/
│   ├── dimensions/           # 10 个维度的检查清单（按需加载）
│   ├── rubric.md             # 严重级 + 证据分级 + 分流规则
│   ├── coverage.md           # 覆盖矩阵 + 死角清单
│   └── report-format.md      # 简洁输出格式
├── templates/                # 覆盖矩阵 / 报告骨架（可复制）
├── examples/                 # 完整检验示例
├── scripts/                  # validate.sh 完整性校验
├── .github/                  # CI 工作流
├── CHANGELOG.md              # 变更记录
├── DESIGN.md                 # 设计文档
└── LICENSE
```

## 安装

通用做法：「把包含 `SKILL.md` 的目录放进该平台的 skills 目录」。skill 的标识由 `SKILL.md` frontmatter 里的 `name: program-global-checker` 决定。

### 一键安装（推荐，自适应）

仓库自带自适应安装脚本。它按「**显式覆盖 > 配置文件声明 > 探测已存在目录 > 约定默认值**」的顺序解析各平台的 skills 目录，**不依赖硬编码路径，因此对任意版本自动适配**：

macOS / Linux / WSL：

```bash
./install.sh --agent codex        # 只装 Codex；省略 --agent 则自动检测并装到 codex/dsh/claude
```

（若提示 `Permission denied`，先 `chmod +x install.sh`，或直接 `bash install.sh`。）

Windows PowerShell：

```powershell
.\install.ps1 -Agent codex
```

自适应机制说明（三平台一致）：

1. **显式覆盖**：`--target-dir <path>` / `-TargetDir <path>`，或环境变量 `CODEX_SKILLS_DIR` / `DSH_SKILLS_DIR` / `CLAUDE_SKILLS_DIR`。
2. **配置文件声明**：
   - Codex：`~/.codex/config.toml`（Windows 另查 `%APPDATA%\codex\config.toml`）里 `skills` 相关路径声明。
   - DSH：`~/.dsh/config.json`（或 `$DSH_HOME/config.json`）里的 `customSkillDirs`。
3. **探测已存在目录**（用户级 + 项目级）：**优先采用已存在的目录**——已存在即证明「当前版本正在读它」。
   - Codex：`~/.codex/skills`、`~/.config/codex/skills`、`~/.local/share/codex/skills`、`~/.agents/skills`、`<项目>/.codex/skills`
   - DSH：`~/.dsh/skills`、`~/.agents/skills`、`$DSH_HOME/skills`、`<项目>/.agents/skills`、`<项目>/.dsh/skills`
   - Claude Code：`~/.claude/skills`、`<项目>/.claude/skills`
4. **约定默认值**：Codex→`~/.codex/skills`；DSH→`~/.agents/skills`；Claude Code→`~/.claude/skills`。

其他用法：

```bash
./install.sh --list              # 只打印探测结果（含 codex 版本），不安装
./install.sh --link              # 符号链接代替复制，git pull 即更新（Windows 需开发者模式/管理员）
./install.sh --force             # 覆盖已存在的同名 skill
```

### 手动安装（各平台 skills 根参考）

- **DSH**：`~/.agents/skills/` 或 `~/.dsh/skills/`（用户级）；`<project>/.agents/skills/`（项目级）
- **Claude Code**：`~/.claude/skills/`（用户级）；`<project>/.claude/skills/`（项目级）
- **OpenAI Codex**：以脚本探测结果为准（常见为 `~/.codex/skills/`）。若你的版本不同，运行 `codex --help` 或查看 `~/.codex/config.toml` 确认实际目录，再 `./install.sh --target-dir <该目录>`。

`git clone` 到手写目录的示例：

```bash
git clone https://github.com/jaccck666/Program-Check-Skill.git <你的 skills 根>/program-global-checker
```

## 使用

对 Agent 说（示例）：

- 「帮我全面检验一下这个项目」
- 「这个项目整体有没有问题 / 隐患？」
- 「全面审查这个代码库」
- 「审计这个项目的安全情况」
- 「验收一下这个项目是否达标」

Agent 会加载本 skill，全面扫描后自动修复「必须」问题、递归复检到收敛，最后给出简洁报告并咨询细节问题。

> ⚠️ 全局扫描可能加大 tokens 开支：本 skill 会对整个项目做多维度扫描，大型代码库开销较大，请按需使用。

## 开发与校验

- 完整性校验：`bash scripts/validate.sh`（校验 frontmatter、引用文件存在性、脚本语法与 BOM）。
- CI：`.github/workflows/validate.yml` 在 push / PR 时自动跑校验 + 安装冒烟测试。

## 许可证

MIT
