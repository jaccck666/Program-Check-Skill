# Changelog

本项目所有值得记录的变更都记录在此文件中。

## [Unreleased]

### Added
- 7 阶段标准检验流程（Stage 0–6：范围确认 → 事实采集 → 覆盖矩阵 → 分维度检查 → 死角扫描 → 汇总分流 → 简洁输出）
- 「项目意图与承诺清单」基线 + 先整体后单点的整体功能兑现度检验
- 10 个检验维度清单（结构 / 正确性 / 健壮性 / 质量 / 依赖 / 安全 / 性能 / 测试 / 文档 / 可迁移）
- 组件 × 维度覆盖矩阵 + 死角清单
- 严重级（Blocker/Critical/Major/Minor/Info）+ 证据分级（confirmed/potential/unverified）
- 三平台自适应安装脚本（install.sh / install.ps1）
- 完整检验示例、DESIGN 设计文档
- 完整性校验脚本 scripts/validate.sh + GitHub Actions CI
- 修复与复检循环：按建议修改后自动重跑完整检验，直到用户不再要求修改

### Fixed
- install.ps1 使用 PowerShell 只读变量 `$Home` 导致 Windows 安装报错（改为 `$UserHome`）
- install.ps1 补 UTF-8 BOM，兼容 Windows PowerShell 5.1
- SKILL.md description 加单引号，修复 YAML「冒号+空格」解析风险
- install.sh customSkillDirs 解析误取键名、且不支持多行 JSON（改为 awk 解析）
- install.sh 复制/链接失败不再误报「已复制」（显式判错并退出）
- install.sh `local a=1 b=$a` 在 `set -u` 下展开为 unbound variable（拆分为独立 local 语句）

### Changed
- 输出改为简洁版：严重级/证据分级转为 agent 内部决策依据，不再输出长篇报告
- 增加自动修复能力（初版按严重级自动修，后升级为「严重级 × 置信度」二维决策，见下）
- 修复与复检改为递归收敛：自动修复后重跑完整检验，直到连续两次无「必须」问题
- 只发现细节问题（Minor/Info）时视为检验成功跑完
- 分流改为「严重级 × 置信度」二维决策：confirmed 才自动修，potential 先核实补证据，unverified 不擅自改
- 复检引入独立 subagent 对抗式复检 + 证据核对 + 外部信号辅助（防自欺）
- 承诺清单分显式/隐含/推断三级 + 多源交叉；组件打类型标签支持多类型综合项目
- 新增风险抽样方法（风险信号排序 + 分层抽样 + 抽样可追溯）
- 定级增加三因子 + 决策树 + 锚点与跨轮冻结，减少主观漂移
- description 收窄触发：仅「整体/全面/系统」检验才触发，避免过度敏感
- README 补充「全局扫描可能加大 tokens 开支」提示

## [0.1.0] - 2026-12-06

初始版本。
