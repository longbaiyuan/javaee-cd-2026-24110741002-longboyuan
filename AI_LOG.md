# AI 协作记录（AI_LOG）

| 项目 | 内容 |
|------|------|
| 学生 | 龙柏源（学号 24110741002） |
| 课程 | Java EE 及高级开发课程设计 |
| 题目 | 税务业务基础管理系统（qimo） |
| 记录范围 | 2026-11-28 课程设计实现与部署阶段、2026-12-24 提交材料整理阶段 |
| 关联文档 | `docs/AI-CONFLICT-LOG.md`、`docs/测试/缺陷登记与回归记录.md` |

## 1. AI 工具与使用声明
- 开发阶段：IntelliJ IDEA Ultimate 2026.1（IU-261.25134.95）内安装 **CodeGPT（ProxyAI）** 插件，接入硅基流动 SiliconFlow 的 OpenAI 兼容自定义服务；主对话/代码补全模型为 `zai-org/GLM-5.3-Flash`（contextWindowSize = 200000），提交信息辅助模型为 `claude-haiku-4-5`。
- 整理阶段（2026-12-24）：使用 **豆包办公 AI 助手** 读取课程考核大纲、评分要点与设计方案，对比仓库现状并生成需求/设计/测试文档与提交清单初稿。
- 使用级别：L1（代码补全、报错解释、测试骨架）与 L2（架构比对、需求拆解、建表脚本草案、核心业务规则草案）均有使用；未使用 L3 禁止行为（未整包提交 AI 生成项目、未伪造运行结果、未照读 AI 答辩脚本）。
- 说明：AI 产出均经本人逐项核对、修改后再入库；未采纳的建议与原因见下表及 `docs/AI-CONFLICT-LOG.md`。

## 2. 协作记录明细

| 序号 | 时间 | 工具/模型 | 目的 | 提示要点 | 产出摘要 | 采纳与修改情况 |
|------|------|-----------|------|----------|----------|----------------|
| AI-01 | 2026-11-28 | CodeGPT(ProxyAI) / zai-org/GLM-5.3-Flash | 生成纳税人列表与新增的三层代码片段 | 「用 Java EE 8 写 Servlet/DAO 片段，实现纳税人列表与新增，必须 `javax.servlet.*`、兼容 Tomcat 9、MySQL 8，不要 Spring Boot」 | JAX-RS Resource + Service + JDBC 三层片段 | 采纳分层结构与主要查询逻辑；逐行核对 import，将默认带出的 `jakarta.*` 改为 `javax.*`；补充参数绑定与 VO 字段 |
| AI-02 | 2026-11-28 | CodeGPT(ProxyAI) / zai-org/GLM-5.3-Flash | 生成 MySQL 8 建库建表脚本 | 「生成 MySQL 8 建库脚本：纳税人/申报/审核/缴款/发票/账号/税种/操作日志」 | 8 张表的 DDL | 采纳表结构与字段；本人补充 `utf8mb4` 字符集、`ENGINE=InnoDB`、索引与表注释，形成 `db/init.sql`（原 `sql/init.sql`） |
| AI-03 | 2026-11-28 | CodeGPT(ProxyAI) / zai-org/GLM-5.3-Flash | 生成数据库健康检查页 | 「生成一个能检查数据库连通性的 JSP 健康检查页」 | `health.jsp`：try-with-resources 查询 `sys_user` 计数，返回 OK/FAIL | 采纳并调整输出格式与异常处理，接入部署验证脚本 `scripts/verify.sh` |
| AI-04 | 2026-11-28 | CodeGPT(ProxyAI) / zai-org/GLM-5.3-Flash | 解释 MySQL 8 报错「Every derived table must have its own alias」 | 粘贴报错与 SQL，请解释原因与修法 | 指出派生表缺少别名，给出补 `AS _cnt` 的写法 | 采纳；据此修复 7 个 Service 的 COUNT 子查询（提交 `10914b7`） |
| AI-05 | 2026-11-28 | CodeGPT(ProxyAI) / zai-org/GLM-5.3-Flash | 生成项目依赖与运行配置建议 | 「给出 pom 依赖与 IDEA 运行配置」 | 返回 `jakarta.servlet-api:6.1.0` + Jersey 4 + Weld 6，建议用 IDEA 现成 Tomcat 11.0.22，或改 Spring Boot 3 | **未采纳**：与 JavaEE8/Tomcat 9 基线冲突；改为 `javax.servlet-api:4.0.1`(provided) + Jersey 2.35 + `jersey-hk2`，运行环境换 Tomcat 9.0.98（详见 `AI-CONFLICT-LOG.md` #1～#4） |
| AI-06 | 2026-11-28 | CodeGPT(ProxyAI) / zai-org/GLM-5.3-Flash | 数据库选型建议 | 「不想装 MySQL，有没有嵌入式数据库」 | 建议 H2 文件库 `jdbc:h2:file:~/.qimo-tax/taxdb` | **未采纳**：课程要求 MySQL 8，H2 与 MySQL 语法存在差异；改用 `mysql-connector-j:8.0.33` + MySQL 8（`AI-CONFLICT-LOG.md` #5） |
| AI-07 | 2026-11-28 | CodeGPT(ProxyAI) / zai-org/GLM-5.3-Flash | 代码安全与质量审查（三层审查） | 「审查以下 Java 代码的注入、越权、资源泄漏、业务规则问题」 | 指出 `DeclarationService.buildSearch()` 字符串拼接 SQL、`AuthContext` 直接信任请求头用户 ID、`Database.getConnection()` 未关闭、申报只做 CRUD 无业务校验 | 采纳全部 4 条：改 `?` 占位符绑定、改服务端 Token 校验与 `assertAccess`、统一 try-with-resources、补 BR-01～BR-05 业务校验（`AI-CONFLICT-LOG.md` 实验五节选） |
| AI-08 | 2026-11-28 | CodeGPT(ProxyAI) / zai-org/GLM-5.3-Flash | 容器化部署方案 | 「给出 Dockerfile 与 docker-compose 部署 Tomcat 应用」 | 建议 Dockerfile 用 `FROM tomcat:latest`、compose 用 `depends_on` + `healthcheck`、健康检查用微服务端点 | **部分采纳**：采纳 compose 的 `depends_on` + `healthcheck`；**拒绝** `tomcat:latest`（会拉到 Tomcat 11）改为 `tomcat:9-jdk8`；健康检查改为自建 `health.jsp`（`AI-CONFLICT-LOG.md` 实验七） |
| AI-09 | 2026-11-28 | CodeGPT(ProxyAI) / zai-org/GLM-5.3-Flash | 配置外置建议 | 「数据库连接串和口令直接写在 Database.java 是否合适」 | 指出硬编码口令风险，建议外置 | 采纳；改为「JVM 系统属性 > 环境变量 > `db.properties` > 默认值」四级外置，提交 `.env.example` / `db.properties.example`，真实配置加入 `.gitignore` |
| AI-10 | 2026-11-28 | CodeGPT(ProxyAI) / claude-haiku-4-5 | 生成提交信息 | 「根据本次 diff 生成符合 `类型(范围): 说明` 的提交信息」 | 生成多条 feat/fix/docs/deploy 提交信息 | 采纳为主，人工修正范围与说明使其与改动一致 |
| AI-11 | 2026-12-24 | 豆包办公 AI 助手 | 按课程考核大纲/评分要点/设计方案整理需提交到 GitHub 的材料 | 「读取三份课程文档，对比 qimo 仓库现状，整理需要提交到 GitHub 的内容并补齐缺失文档」 | 生成 `docs/需求/需求规格说明书.md`、`docs/设计/架构设计说明书.md`、`docs/设计/数据库设计说明书.md`、`docs/设计/接口清单.md`、`docs/测试/*`、`AI_LOG.md`、`db/README.md`、`docs/SUBMISSION-CHECKLIST.md`；执行构建与单元测试并如实记录 | **待本人核对后定稿**：需本人核对 AI_LOG 与个人实际使用细节、复跑部署验证并补截图；测试报告已如实记录 H2 驱动缺失问题（BUG-10）。抽题编号已于 2026-12-25 补充为 `E. 2B 税务业务基础管理:纳税人/申报/审核/查询` |

## 3. 诚信声明
1. 以上记录与仓库提交时间、内容对应；未在日志中列出的 AI 实质性协作不存在。
2. AI 生成的代码与文档均已由本人阅读、理解、修改并能够解释；核心业务规则（税额、状态机、滞纳金、权限隔离）已逐条核对。
3. 未被采纳的 AI 建议已记录原因，详见 `docs/AI-CONFLICT-LOG.md`。
4. 本人承诺未使用 AI 整包生成项目、未伪造运行结果或测试数据；答辩中可对提交内容作出解释。

签名：龙柏源　　日期：2026-12-24