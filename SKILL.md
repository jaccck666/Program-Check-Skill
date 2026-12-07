---
name: program-global-checker
description: 'Use for inspection-type requests: whenever the user asks to inspect, review, audit, check, verify, or accept a project, codebase, module, code change, configuration, document, or data — including Chinese trigger words like 检验 / 检查 / 审查 / 审计 / 审核 / 验收. Scans with a no-blind-spot method, auto-fixes mandatory (severe) problems, recursively re-inspects until clean, then reports concisely; consults the user on nice-to-have details.'
---

# program-global-checker

> 检验类任务的标准范式：全面扫描、自动修复「必须」问题、递归复检直到收敛、输出简洁。范围从整个项目到单段代码、单份配置皆可。

## 何时使用

- 任何**检验类**请求：检验 / 检查 / 审查 / 审计 / 审核 / 验收 / 排查 / 复查 / review / audit / verify——对象可以是**整个项目、代码库、某个模块、某段代码改动、配置、文档或数据**，范围可大可小。
- 典型说法：「整体检验一下这个项目」「审查这段代码」「审计这个模块」「验收这个功能」「帮我看看有没有问题 / 隐患 / 死角」「靠不靠谱 / 能不能上线」。
- **只要出现检验类字眼就应优先考虑本 skill**，不必等到「整体 / 全面」——具体范围由 Stage 0 界定。
- 本 skill 会**全面扫描 → 自动修复必须问题 → 递归复检到收敛 → 简洁汇报**；「锦上添花」的细节问题会单独咨询，不擅自改。

## 核心原则

1. **不编造证据**：每条发现必须落到「文件:行 + 观察到的内容」。
2. **事实与判断分离**：现象（fact）与结论（finding）分开。
3. **严重级/证据分级是内部决策依据**：只用于 agent 判断「必须修 vs 咨询」，**不作为长篇报告输出给用户**。
4. **自动修复「必须」问题，咨询「细节」问题**：Blocker / Critical / Major 自动修；Minor / Info（锦上添花、不影响整体功能）**不擅自改**，收集后咨询用户。
5. **未覆盖必须声明**（内部）：没查到的组件/维度/路径，显式列出，不静默跳过。
6. **按需加载**：只加载与当前项目类型相关的维度清单。

## 术语（内部决策用，不输出给用户）

- 严重级：`Blocker` / `Critical` / `Major` / `Minor` / `Info`（见 references/rubric.md）
  - **必须修复（自动）**：Blocker / Critical / Major
  - **锦上添花（咨询）**：Minor / Info
- 证据分级：`confirmed` / `potential` / `unverified`
- 组件（component）、覆盖矩阵：见 references/coverage.md

## 流程（6 个阶段）

### Stage 0 — 范围确认（视输入决定是否询问）

理解检验目标、对象范围、关注重点、深度与约束。若范围/目标不清，先问清再继续。产出：**检验范围声明**。

### Stage 1 — 项目事实采集

盘点并记录：

- **项目意图与期望成效**：从 README、文档、需求、issue/PR、CHANGELOG、commit 中提炼「承诺清单」——这是「整体功能是否符合预期」的基线。
- 语言 / 框架 / 构建工具；目录结构；入口点；依赖清单；配置；测试；CI/CD；文档；License

产出：**项目事实卡 + 组件清单**。

### Stage 2 — 制定检验计划（覆盖矩阵）

把「组件清单 × 相关维度」映射成覆盖矩阵（模板见 templates/coverage-matrix.md）。不相关标 N/A；大项目可风险抽样但须声明。

### Stage 3 — 分维度逐项检查（主循环）

按 references/dimensions/ 清单逐维度执行。**先整体后单点**：维度 02 先对照「承诺清单」做整体功能兑现度检验，再逐点核对。每条发现（内部记录）：

```
[发现] <一句话结论>  位置: <文件:行>  分级: confirmed|potential|unverified  严重级: Blocker|Critical|Major|Minor|Info
```

维度清单：01-structure / 02-correctness / 03-robustness / 04-quality / 05-dependencies / 06-security / 07-performance / 08-testing / 09-documentation / 10-portability（详见 references/dimensions/）。

### Stage 4 — 死角扫描与交叉验证

用覆盖矩阵反向核对每个组件是否都有结论；逐项扫「死角清单」（见 references/coverage.md）。产出：覆盖矩阵终态 + 未覆盖项清单。

### Stage 5 — 汇总分流（内部）

合并去重、按严重级分组，并**分流**：

- **必须修复**（Blocker / Critical / Major）→ 进入自动修复
- **锦上添花**（Minor / Info）→ 记入「待咨询清单」，不自动改

### Stage 6 — 简洁输出

按 references/report-format.md 的**简洁格式**输出：发现的问题（简短）、修改策略、修改结果、检验范围、待咨询的细节问题。**不输出长篇报告**，严重级/证据等内部信息不外露。

## 自动修复与递归复检（fix → re-inspect → 收敛）

1. 扫描后**自动修复**所有「必须」问题（Blocker/Critical/Major）；「锦上添花」问题（Minor/Info）记入待咨询清单，**不擅自改**。
2. 修复完成后**自动重新执行本 skill 完整流程**（递归：Stage 0–6 全重跑，事实重采、覆盖矩阵重建、死角重扫）。
3. **收敛条件**：**连续两次**复检都不再发现「必须」问题（只剩 Minor/Info 或已无问题），即认为检验成功跑完，停止递归。
4. 收敛后，一次性把「锦上添花」细节问题列出**咨询用户**是否修改。
5. 每轮基于当前文件事实重采，不沿用上轮记忆结论（内部写清本轮相对上轮的变化）。

## 何时停下来确认

- 范围过大且无法可靠抽样时，先与用户确认范围/优先级。
- 关键结论依赖 unverified 时，明确告知「无法验证」，不臆断。
- 某处「必须修复」涉及高风险操作（删除数据、改变对外行为/接口/公共 API、大范围重构）时，先说明并征求用户同意再改。
- 复检结果不一致或无法收敛时，停下来向用户说明。

## 资源

- references/dimensions/ —— 各维度检查清单（相对本目录解析）
- references/rubric.md —— 严重级 + 证据分级 + 分流规则
- references/coverage.md —— 覆盖矩阵 + 死角清单
- references/report-format.md —— 简洁输出格式
- templates/ —— 覆盖矩阵模板（可复制）
- examples/ —— 一次完整检验的示例
