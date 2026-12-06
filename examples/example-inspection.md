# 完整检验示例（example-inspection）

> 演示一次「项目整体性检验」从输入到最终报告的完整过程。示例项目为虚构的小型 Python 服务 `order-api`。

## 用户输入

> 帮我全面检验一下 order-api 这个项目，重点看安全和边界情况。

## Stage 0 — 范围确认（不追问，输入足够明确）

- **检验范围声明**：对象 = `order-api` 仓库全部代码与配置；重点 = 安全、边界、健壮性；深度 = 逐文件走查 + 关键路径复现；不覆盖 = 运行环境外的第三方服务行为（标 unverified）。

## Stage 1 — 项目事实采集

- **项目意图与承诺清单**：一个处理订单的 Web 服务，承诺「下单 → 扣款/回调确认 → 入库 → 查询订单 → 对账」的完整链路。
- **项目事实卡**：Python 3.11 / FastAPI / SQLAlchemy / 单服务；入口 `app/main.py`；依赖 `pyproject.toml` + `uv.lock`；配置 `app/config.py` + `.env.example`；测试 `tests/`（pytest）；CI = GitHub Actions；无 CHANGELOG。
- **组件清单**：① `app/main.py`（入口/路由）② `app/api/orders.py`（订单接口）③ `app/db.py`（数据访问）④ `app/config.py`（配置）⑤ `tests/`（测试）⑥ `pyproject.toml` + 部署脚本（依赖与构建）

## Stage 2 — 覆盖矩阵（计划态）

| 组件 \ 维度 | 01结构 | 02正确 | 03健壮 | 04质量 | 05依赖 | 06安全 | 07性能 | 08测试 | 09文档 | 10可迁移 |
|---|---|---|---|---|---|---|---|---|---|---|
| ①main | ✅ | ✅ | ⚠️ | | | ⚠️ | | | | |
| ②orders | | ✅ | ⚠️ | | | ⚠️ | ⚠️ | | | |
| ③db | | ✅ | ⚠️ | | | ⚠️ | ⚠️ | | | |
| ④config | | | | | ⚠️ | ⚠️ | | | | |
| ⑤tests | | | | | | | | ⚠️ | | |
| ⑥依赖/构建 | | | | | ⚠️ | | | | ⚠️ | ⚠️ |

（Stage 3 执行后回填；标注 N/A 的单元格在此省略。）

## Stage 3 — 分维度检查（节选，展示发现记录格式）

- **[发现#1] 订单金额直接拼接进 SQL** — 位置: `app/api/orders.py:42` | 证据: `query = f"SELECT ... WHERE amount > {amount}"`，`amount` 来自请求参数未经转义 | 分级: confirmed | 严重级: Blocker | 建议: 改参数化查询。
- **[发现#2] 数据库连接异常被静默吞掉** — 位置: `app/db.py:18` | 证据: `try: conn = get_conn() except: pass`，后续用 `conn` 未判空 | 分级: confirmed | 严重级: Critical | 建议: 捕获后记录并快速失败或重试。
- **[发现#3] `.env` 被提交到仓库且含密钥** — 位置: `.env:3` | 证据: `SECRET_KEY=...` 出现在已跟踪文件中 | 分级: confirmed | 严重级: Blocker | 建议: 从版本控制移除、轮换密钥、改用 `.env.example`。
- **[发现#4] 查询订单列表无分页** — 位置: `app/api/orders.py:28` | 证据: `SELECT * FROM orders` 全量返回 | 分级: confirmed | 严重级: Major | 建议: 加分页/上限。
- **[发现#5] 仅覆盖 happy path 的测试** — 位置: `tests/test_orders.py` | 证据: 无边界/异常用例；金额为 0、负数、超大值均未测 | 分级: confirmed | 严重级: Major | 建议: 补边界与异常用例。
- **[发现#6] 无 CHANGELOG** — 位置: 仓库根 | 证据: 未找到 CHANGELOG/RELEASES | 分级: confirmed | 严重级: Minor | 建议: 补充变更记录。
- **[发现#7] 第三方支付回调是否验证签名无法确认** — 位置: `app/api/orders.py:66` | 证据: 未运行到该环境，代码中未见签名校验 | 分级: unverified | 严重级: — | 建议: 需结合支付平台文档确认。
- **[发现#8] 承诺的「对账」功能未实现（整体兑现度）** — 位置: 全仓库 | 证据: 项目意图承诺「下单→…→对账」链路，但代码中无任何对账模块，链路在「对账」处断裂 | 分级: confirmed | 严重级: Major | 建议: 补齐对账功能，或修正 README 的承诺。

## Stage 4 — 死角扫描与交叉验证

覆盖矩阵核对：③db 在「04质量」列原为空 → 补查后标 N/A（薄封装，无独立逻辑）。死角清单逐项：

- 异常/错误路径 → 发现#2 ⚠️
- 边界与极端输入 → 金额为 0/负/超大未测 → 并发现#5 ⚠️
- 未使用入口 → 无 ✅
- 配置漂移 → `.env.example` 与 `app/config.py` 默认值一致 ✅
- 密钥与权限 → 发现#3 ⚠️
- 跨平台差异 → 未部署 Windows 环境，标 unverified ⏭
- CI 外手工步骤 → 部署脚本未入版控，标 potential ⚠️
- 第三方依赖行为 → 支付签名无法确认 → 发现#7 unverified ⏭
- 测试未覆盖分支 → 发现#5 ⚠️
- 数据/状态一致性 → 无迁移脚本管理，表结构靠手工，标 potential ⚠️

## Stage 5 — 汇总定级

- 合并去重后共 8 条发现：Blocker 2、Critical 1、Major 3、Minor 1、unverified 1（另计）。
- 整体判定：**需整改**（存在 2 个 Blocker）。

## Stage 6 — 报告（对话内输出）

### 1. 总判定
**需整改** —— 存在 SQL 注入与密钥泄露两个 Blocker，必须先修复。

### 2. 发现清单
**Blocker**
- [发现#1] 订单金额直接拼接 SQL（注入）— 位置: `app/api/orders.py:42` | 证据: f-string 拼接未转义的用户输入 | 分级: confirmed | 建议: 参数化查询
- [发现#3] `.env` 含密钥且已入库 — 位置: `.env:3` | 证据: `SECRET_KEY` 在跟踪文件中 | 分级: confirmed | 建议: 移除并轮换密钥

**Critical**
- [发现#2] 数据库连接异常被吞 — 位置: `app/db.py:18` | 证据: `except: pass` 后未判空继续用 | 分级: confirmed | 建议: 快速失败或重试

**Major**
- [发现#4] 订单列表无分页 — 位置: `app/api/orders.py:28` | 分级: confirmed | 建议: 加分页
- [发现#5] 测试仅覆盖 happy path — 位置: `tests/test_orders.py` | 分级: confirmed | 建议: 补边界/异常用例
- [发现#8] 承诺的「对账」功能未实现 — 位置: 全仓库 | 分级: confirmed | 建议: 补齐对账或修正承诺

**Minor**
- [发现#6] 缺 CHANGELOG — 位置: 仓库根 | 分级: confirmed | 建议: 补充

### 3. 覆盖声明
覆盖矩阵已回填；未覆盖/仅抽样：跨平台（Windows 未验证）、第三方支付回调签名（unverified）、部署脚本（potential）。

### 4. 风险与建议
1. 先修两个 Blocker（注入、密钥），再处理 Critical（异常吞掉）；2. 补齐承诺但缺失的「对账」功能；3. 补订单分页与边界测试；4. 建立迁移脚本管理表结构。

### 5. 遗留与未验证项
- 支付回调签名校验（unverified，需平台文档）；- 跨平台行为（未在 Windows 验证）；- 部署脚本未入版控（potential）。
