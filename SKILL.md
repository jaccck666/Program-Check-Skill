---
name: program-global-checker
description: 'Use for inspection-type requests: whenever the user asks to inspect, review, audit, check, verify, or accept a project, codebase, module, code change, configuration, document, or data — including Chinese trigger words like 检验 / 检查 / 审查 / 审计 / 审核 / 验收. Applies a standard no-blind-spot method: understand the intended outcome, map components × dimensions, check against expectations, sweep blind spots, and report a structured verdict with severity and evidence. Produces no artifacts and changes nothing unless asked.'
---

# program-global-checker

> 检验类任务的标准范式：把「让 agent 做检验 / 审查 / 检查」从临场发挥，固化为可重复、可证明无死角的流程。范围从整个项目到单段代码、单份配置皆可。

## 何时使用

- 任何**检验类**请求：检验 / 检查 / 审查 / 审计 / 审核 / 验收 / 排查 / 复查 / review / audit / verify——对象可以是**整个项目、代码库、某个模块、某段代码改动、配置、文档或数据**，范围可大可小。
- 典型说法：「整体检验一下这个项目」「审查这段代码」「审计这个模块」「验收这个功能」「帮我看看有没有问题 / 隐患 / 死角」「靠不靠谱 / 能不能上线」。
- **只要出现检验类字眼就应优先考虑本 skill**，不必等到「整体 / 全面」——具体范围由 Stage 0 界定。
- 本 skill 只做**指导与判定**，默认**不修改代码、不产出实体文件**（除非用户明确要求）。产出物是结构化对话报告。

## 核心原则

1. **不编造证据**：每条发现必须落到「文件:行 + 观察到的内容」；没证据的不说成问题。
2. **事实与判断分离**：现象（fact）与结论（finding）分开写。
3. **不擅自改代码**：检验阶段只读、只判定；发现 Blocker/Critical 先报告，不自行修复。
4. **未覆盖必须声明**：任何没查到的组件/维度/路径，显式列出，不静默跳过。
5. **按需加载**：只加载与当前项目类型相关的维度清单，避免无关检查稀释注意力。

## 术语（全流程统一）

- 严重级：`Blocker` / `Critical` / `Major` / `Minor` / `Info`（定义见 references/rubric.md）
- 证据分级：`confirmed`（已证实）/ `potential`（潜在风险）/ `unverified`（无法验证）
- 组件（component）：Stage 1 盘点出的可检验单元（模块/包/目录/入口/服务等）
- 覆盖矩阵：组件 × 维度 的核对表，见 references/coverage.md

## 流程（6 个阶段）

### Stage 0 — 范围确认（视输入决定是否询问）

理解检验目标、对象范围、关注重点、深度与约束。若范围/目标不清，先问清再继续。产出：**检验范围声明**（一段话：查什么、不查什么、优先级、约束）。

### Stage 1 — 项目事实采集

盘点并记录：

- **项目意图与期望成效**：这个项目要解决什么问题、对外承诺了哪些核心功能、预期达到什么效果/指标。从 README、文档、需求规格、issue/PR、产品说明、CHANGELOG、commit 信息中提炼成一份「承诺清单」。**这是后续「整体功能是否符合预期」检验的基线，先于任何单点检查。**
- 语言 / 框架 / 构建工具；目录结构（顶层与关键子树）
- 入口点（main、CLI、API、脚本）；依赖清单（package 文件、lockfile）
- 配置文件；测试（框架、目录、覆盖率）；CI/CD；文档；License

产出：**项目事实卡（含项目意图与承诺清单）+ 组件清单**（供 Stage 2 使用）。

### Stage 2 — 制定检验计划（覆盖矩阵）

把「组件清单 × 相关维度」映射成覆盖矩阵（模板见 templates/coverage-matrix.md）。规则：

- 每个组件只映射到**相关**的维度；不相关的标 `N/A`。
- 按风险与规模定优先级；大项目允许**风险抽样**，但抽样范围必须显式声明。
- 声明「不覆盖 / 仅抽样」的区域。

产出：**覆盖矩阵（计划态）**。

### Stage 3 — 分维度逐项检查（主循环）

按 references/dimensions/ 里的清单逐维度执行：先读对应维度文件，再逐项核对。每条发现按统一格式记录：

> **先整体后单点**：维度 02（功能正确性）先对照 Stage 1 提炼的「项目意图与承诺清单」做**整体功能兑现度**检验——哪些承诺的功能缺失/未实现/是空壳、核心链路能否端到端跑通、整体是否达成预期成效；再逐点核对细节。避免只见树木不见森林的「单点切片」式检验。

```
[发现] <一句话结论>
  位置: <文件:行 或 组件>
  证据: <观察到的具体内容>
  分级: confirmed | potential | unverified
  严重级: Blocker | Critical | Major | Minor | Info
  建议: <一句话建议>
```

维度清单（按需加载，详见各文件）：

1. 01-structure.md — 结构与边界
2. 02-correctness.md — 功能正确性
3. 03-robustness.md — 健壮性与错误处理
4. 04-quality.md — 代码质量与可维护性
5. 05-dependencies.md — 依赖与配置
6. 06-security.md — 安全
7. 07-performance.md — 性能与资源
8. 08-testing.md — 测试
9. 09-documentation.md — 文档
10. 10-portability.md — 可迁移 / 构建 / 部署

### Stage 4 — 死角扫描与交叉验证（防死角的关键）

用覆盖矩阵反向核对：

- 每个组件在相关维度上是否都有结论？没有结论的补查或显式声明。
- 逐项扫一遍「死角清单」（见 references/coverage.md）：异常/错误路径、边界与极端输入、未使用的入口、配置漂移、密钥与权限、跨平台差异、CI/构建之外的手工步骤、第三方依赖行为、测试未覆盖的分支、数据/状态一致性。

产出：**覆盖矩阵（终态）+ 未覆盖项清单**。

### Stage 5 — 汇总定级

合并去重、按严重级分组。给出整体判定（三选一）：

- `可交付`（无 Blocker/Critical，Major 已有缓解）
- `需整改`（存在 Blocker/Critical，或有批量 Major）
- `需进一步信息`（关键项为 unverified，无法下结论）

### Stage 6 — 报告

按 references/report-format.md 的标准结构在**对话内**输出。默认不落盘、不改代码。

## 何时停下来确认

- 范围过大（组件数量超出可靠检验上限）且无法可靠抽样时，先与用户确认范围/优先级。
- 出现 Blocker 级且用户预期是「验收」时，先报告再决定是否继续。
- 关键结论依赖 unverified 时，明确告知「无法验证」，不要用臆断填补。

## 修复与复检循环（fix → re-inspect）

本 skill 默认「只判定、不改代码」。但若用户收到检验报告后要求「根据建议修改 / 修复」，则进入此循环：

1. **按报告建议修复**：只改用户明确要求修的内容，不擅自扩大改动范围。
2. **修改完成后，自动重新执行本 skill 的完整检验流程**（Stage 0–6 全流程重跑：事实重新采集、覆盖矩阵重建、死角清单重扫）——修复本身可能引入新问题或新死角，必须整体复检，而非只复查改动点。
3. 复检后输出**新一轮完整报告**；若仍有需整改的发现，明确提示用户。
4. **循环重复**：用户再次要求修改 → 再修复 → 再自动复检。
5. **终止条件**：用户明确表示不再修改（如「就这样 / 可以 / 完成 / 不用改了」），循环结束，以最后一轮报告为准。
6. 每轮复检都要**基于当前文件事实重新采集**，不沿用上一轮记忆结论；报告里写清本轮相对上轮的变化（已修复 / 残留 / 新增）。

## 资源

- references/dimensions/ —— 各维度检查清单（相对本目录解析）
- references/rubric.md —— 严重级 + 证据分级
- references/coverage.md —— 覆盖矩阵 + 死角清单
- references/report-format.md —— 报告格式
- templates/ —— 覆盖矩阵与报告骨架（可复制）
- examples/ —— 一次完整检验的示例
