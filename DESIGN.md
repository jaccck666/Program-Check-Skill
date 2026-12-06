# DESIGN — program-global-checker

本项目是一个跨平台的「项目整体性检验」Skill：为 AI Agent 对项目做整体性/全面性检验时提供标准范式与指标要求，解决「agent 检验缺乏标准范式 → 细节处出现检验死角 → 后续隐患」的痛点。

## 需求

1. GitHub 开源，功能完整的同时保证 skill 可迁移性。
2. 主体服务对象：DSH、OpenAI Codex、Claude Code；三平台功能等价。
3. 目的：解决 agent 检验策略缺乏标准范式、导致细节检验死角的痛点。
4. 定位：纯指导、不以实体产出为目的；提供标准范式与指标要求。

## 可迁移性设计

- 单一 `SKILL.md` 入口，frontmatter 仅用公共字段 `name` + `description`（可选 `metadata`），不使用平台专属字段（如 DSH 的 `whenToUse`、`disable-model-invocation`）。
- 方法论全部下沉到 `references/`，用相对路径按需加载；三平台都从 skill 目录解析相对路径。
- 不依赖任何平台专属工具，只使用通用 agent 能力（读文件 / 搜索 / 执行命令 / 模型判断）。
- `SKILL.md` 保持精简，大内容在 `references/`，实现渐进式披露与上下文控制。

## 模块划分

### 仓库制品模块

```
├── SKILL.md                  # 入口：流程引擎 + 维度索引
├── install.sh                # 自适应安装脚本（macOS / Linux / WSL）
├── install.ps1               # 自适应安装脚本（Windows PowerShell）
├── references/
│   ├── dimensions/           # 10 个维度的检查清单（按需加载）
│   ├── rubric.md             # 严重级 + 证据分级
│   ├── coverage.md           # 覆盖矩阵 + 死角清单
│   └── report-format.md      # 报告格式
├── templates/                # 覆盖矩阵 / 报告骨架（可复制）
├── examples/                 # 完整检验示例
├── README.md                 # 三平台安装 + 用法
├── DESIGN.md                 # 本文档
└── LICENSE
```

### 方法论功能模块

| 模块 | 职责 | 文件 |
|---|---|---|
| M1 范围界定 | 目标/对象/深度/优先级/约束 | SKILL.md |
| M2 事实采集 | 项目意图与期望成效 + 骨架盘点 + 组件清单 | SKILL.md |
| M3 维度检查 | 10 个标准检验维度 | references/dimensions/* |
| M4 覆盖控制 | 组件×维度矩阵 + 死角清单 | references/coverage.md |
| M5 定级判定 | 严重级 + 证据分级 | references/rubric.md |
| M6 报告输出 | 标准对话内报告 | references/report-format.md |

### 10 个检验维度

1 structure 结构与边界 · 2 correctness 功能正确性 · 3 robustness 健壮性与错误处理 · 4 quality 代码质量与可维护性 · 5 dependencies 依赖与配置 · 6 security 安全 · 7 performance 性能与资源 · 8 testing 测试 · 9 documentation 文档 · 10 portability 可迁移/构建/部署

## 功能点

- F1 单一 `SKILL.md` 入口，frontmatter 仅含公共字段，三平台可发现、可加载
- F2 方法论下沉到 `references/`，按维度与阶段按需加载，控制上下文开销
- F3 不依赖平台专属工具，只使用通用 agent 能力，保证行为一致
- F4 `README.md` 提供三平台各自的安装方式
- F5 6 阶段标准检验流程（可跳过阶段，但不可省略「覆盖核对」）
- F6 10 维标准检查清单，每项含「检查问题 + 判断标准 + 证据要求」；以事实采集的「项目意图」为整体功能兑现度基线，先整体后单点
- F7 组件 × 维度覆盖矩阵，强制对每个组件在相关维度上给出结论
- F8 死角清单，未覆盖项必须显式声明而非静默跳过
- F9 严重级（Blocker/Critical/Major/Minor/Info）+ 证据分级（confirmed/potential/unverified）
- F10 按项目类型选维度、按项目规模做风险抽样
- F11 标准化对话内报告（总判定 + 分级发现 + 覆盖声明 + 风险建议 + 遗留项）
- F12 默认不落盘、不改代码，除非用户明确要求
- F13 护栏：不编造证据；事实与判断分离；范围过大先确认
- F14 修复与复检循环：用户要求按建议修改后，修改完成自动重跑完整检验，直到用户不再要求修改

## 工作流程

### 运行时检验流程（6 阶段）

Stage 0 范围确认 → Stage 1 事实采集 → Stage 2 覆盖矩阵 → Stage 3 分维度检查 → Stage 4 死角扫描 → Stage 5 汇总定级 → Stage 6 报告。

### 构建路线

定稿 name/description → SKILL.md 流程引擎 → 维度清单 → rubric/coverage/report-format → README → LICENSE + 示例 → 三平台冒烟验证。
