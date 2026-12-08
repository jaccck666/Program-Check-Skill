---
name: program-global-checker
description: 'Use for thorough, whole-project inspection: when the user asks to comprehensively, holistically, or systematically inspect, review, audit, or accept a project or codebase (e.g. 整体检验 / 全面审查 / 系统性审计 / 验收), rather than a one-off narrow check of a single snippet, function, or small change. Applies a no-blind-spot method, auto-fixes mandatory (severe) problems, recursively re-inspects until clean, and reports concisely; consults the user on nice-to-have details.'
---

# program-global-checker

> 检验类任务的标准范式：全面扫描、自动修复「必须」问题、递归复检直到收敛、输出简洁。范围面向整个项目 / 代码库。

## 何时使用

- 用户要求对**整个项目 / 代码库**做「整体性 / 全面 / 系统性 / 端到端」的检验、审查、审计、验收时，才考虑本 skill。
- 典型说法：「整体检验一下这个项目」「全面审查这个代码库」「系统性审计这个项目」「验收这个项目」。
- **不适用于**单点、一次性的小检查：如「看看这段代码对不对」「检查这个函数」「review 这个改动 / 这个 diff」「这行语法有没有问题」——这类窄范围检查用不上完整范式，勿过度触发。
- 本 skill 会**全面扫描 → 自动修复必须问题 → 递归复检到收敛 → 简洁汇报**；「锦上添花」的细节问题会单独咨询，不擅自改。

## 核心原则

1. **不编造证据**：每条发现必须落到「文件:行 + 观察到的内容」。
2. **事实与判断分离**：现象（fact）与结论（finding）分开。
3. **严重级/证据分级是内部决策依据**：只用于 agent 判断「是否修、怎么修」，**不作为长篇报告输出给用户**。
4. **自动修复看「严重级 × 置信度」**：confirmed 的 Blocker/Critical/Major 自动修；potential 先核实补证据、补到 confirmed 才修、补不到升级咨询；unverified 不擅自改；Minor/Info 一律咨询。
5. **未覆盖必须声明**（内部）：没查到的组件/维度/路径，显式列出，不静默跳过。
6. **按需加载**：只加载与当前项目类型相关的维度清单。

## 术语（内部决策用，不输出给用户）

- 严重级：`Blocker` / `Critical` / `Major` / `Minor` / `Info`（见 references/rubric.md）
- 证据分级：`confirmed` / `potential` / `unverified`
- 分流：按「严重级 × 置信度」二维决策（见 references/rubric.md）
- 组件（component）、覆盖矩阵：见 references/coverage.md

## 流程（Stage 0–6，共 7 阶段）

### Stage 0 — 范围确认（视输入决定是否询问）

理解检验目标、对象范围、关注重点、深度与约束。若范围/目标不清，先问清再继续。产出：**检验范围声明**。

### Stage 1 — 项目事实采集

盘点并记录：

- **项目意图与承诺清单**（分三级提炼，作为整体兑现度基线）：
  - **显式承诺**：README / 文档 / 需求 / CHANGELOG 明说的功能与目标。
  - **隐含承诺**：由项目类型、命名、入口点隐含的功能。
  - **推断需求**：从测试用例、CLI/API 签名、配置项反推的实际功能。
  - **多源交叉**：README + 测试 + CLI/API + commit + issue 一起交叉；「文档有说但代码无佐证」的单列为「可信度存疑」。
- 语言 / 框架 / 构建工具；目录结构；入口点；依赖清单；配置；测试；CI/CD；文档；License
- **项目类型标签**：识别项目类型（后端 / 前端 / 移动端 / 数据管线 / CLI 库 / 嵌入式 / ML 等），可为**多个**；在组件清单里给**每个组件打类型标签**。

产出：**项目事实卡（含分级承诺清单）+ 带类型标签的组件清单**。

### Stage 2 — 制定检验计划（覆盖矩阵）

把「组件清单 × 相关维度」映射成覆盖矩阵（模板见 templates/coverage-matrix.md）。不相关标 N/A；大项目按 references/coverage.md 的「风险抽样」方法抽样，并声明抽了哪些、为什么、哪些没抽。

### Stage 3 — 分维度逐项检查（主循环）

按 references/dimensions/ 清单逐维度执行，并按**组件类型标签**套用对应检查项（后端组件用后端项、前端组件用前端项）。**先整体后单点**：维度 02 先对照「承诺清单」做整体功能兑现度检验，再逐点核对。每条发现（内部记录）：

```
[发现] <一句话结论>  位置: <文件:行>  分级: confirmed|potential|unverified  严重级: Blocker|Critical|Major|Minor|Info
```

维度清单：01-structure / 02-correctness / 03-robustness / 04-quality / 05-dependencies / 06-security / 07-performance / 08-testing / 09-documentation / 10-portability（详见 references/dimensions/）。

### Stage 4 — 死角扫描与交叉验证

用覆盖矩阵反向核对每个组件是否都有结论；逐项扫「死角清单」（见 references/coverage.md）。产出：覆盖矩阵终态 + 未覆盖项清单。

### Stage 5 — 汇总分流（内部）

合并去重，按「严重级 × 置信度」二维分流（见 references/rubric.md）：

- **confirmed + 必须级**（Blocker/Critical/Major）→ 自动修复
- **potential + 必须级** → 先定向核实补证据，补到 confirmed 才修，补不到升级咨询
- **unverified（任意级）** → 不擅自改，咨询 + 给补证据路径
- **Minor / Info（任意置信度）** → 记入待咨询清单

### Stage 6 — 简洁输出

按 references/report-format.md 的**简洁格式**输出：发现的问题（简短）、修改策略、修改结果、检验范围、待咨询的细节问题。**不输出长篇报告**，严重级/证据等内部信息不外露。

## 自动修复与递归复检（fix → re-inspect → 收敛）

1. 扫描后按「严重级 × 置信度」分流（见 references/rubric.md）自动修复应修的问题；Minor/Info 及低置信度问题记入待咨询清单。
2. 修复完成后**自动重新执行本 skill 完整流程**（递归：Stage 0–6 全重跑，事实重采、覆盖矩阵重建、死角重扫）。
3. **独立复检**：每轮复检由独立上下文的第二检查者（subagent）执行，采用**对抗式**——主动找「上轮修复引入的新问题 / 漏报的残留」，而非确认式。
4. **证据核对**：每处「必须修复」附可执行证据（测试通过 / 命令输出 / 静态检查），复检核对证据而非重读代码。
5. **收敛条件**：**连续两次**复检都不再发现「必须」问题（只剩 Minor/Info 或低置信度项或已无问题）即收敛，停止递归。
6. **外部信号（辅助）**：收敛时在原有条件基础上，补充 test/lint/build 结果或独立复核作参考校验（辅助，不设硬门槛）。
7. 收敛后，一次性把「锦上添花」细节问题列出**咨询用户**；低置信度高危项给出「补证据路径」。
8. 每轮基于当前文件事实重采，不沿用上轮记忆结论（内部写清本轮相对上轮的变化）。

## 何时停下来确认

- 范围过大且无法可靠抽样时，先与用户确认范围/优先级。
- 关键结论依赖 unverified 时，明确告知「无法验证」，不臆断。
- 某处「必须修复」涉及高风险操作（删除数据、改变对外行为/接口/公共 API、大范围重构）时，先说明并征求用户同意再改。
- 复检结果不一致或无法收敛时，停下来向用户说明。

## 资源

- references/dimensions/ —— 各维度检查清单（相对本目录解析）
- references/rubric.md —— 严重级 + 证据分级 + 二维分流规则
- references/coverage.md —— 覆盖矩阵 + 死角清单 + 风险抽样
- references/report-format.md —— 简洁输出格式
- templates/ —— 覆盖矩阵模板（可复制）
- examples/ —— 一次完整检验的示例
