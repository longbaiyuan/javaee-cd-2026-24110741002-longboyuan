# 税务业务基础管理系统（纳税人 / 申报 / 审核 / 查询）

一句话功能描述：管理员、审核员与纳税人登录后，围绕「纳税人档案 → 纳税申报 → 审核 → 缴款 / 发票 / 统计查询」完成一条有业务规则约束的税务基础业务闭环。

## 课程设计信息

| 项目 | 内容 |
|------|------|
| 题目名称 | 税务业务基础管理系统（纳税人 / 申报 / 审核 / 缴款 / 发票 / 查询） |
| 抽题编号 | E. 2B 税务业务基础管理:纳税人/申报/审核/查询 |
| 学号 / 姓名 | 24110741002 / 龙柏源 |
| 课程 | Java EE 及高级开发课程设计 |
| 仓库用途 | 课程设计唯一成果载体（需求、设计、源码、测试、部署与 AI 使用记录） |

## 技术栈（课程固定基线）

| 层次 | 选型 |
|------|------|
| 规范 | **Java EE 8**，全部使用 `javax.*` 包名（`javax.servlet.*` 4.0.1、`javax.ws.rs.*` 2.1） |
| Web 容器 | **Apache Tomcat 9.0.x**（Servlet 4.0 / JSP 2.3），**禁止 Tomcat 10+** |
| REST | Jersey 2.35（`jersey-container-servlet` + Jackson + HK2） |
| 持久层 | 原生 **JDBC + MySQL 8.0**（`mysql-connector-j` 8.0.33），DAO 全部使用 `PreparedStatement` |
| 前端 | 原生 HTML / CSS / JavaScript + JSP 健康检查页，无前端框架 |
| 构建 | Maven 3.9.6（`mvnw` 内置 wrapper），`maven.compiler.release=8` |
| 部署 | 本地 Tomcat 9 WAR、Docker Compose（Tomcat 9 镜像 + MySQL 8 容器） |

> 仓库中不得出现 `jakarta.*`、Tomcat 10+ 配置或 Jakarta EE 依赖。可用 `git grep -n jakarta` 自检；历史冲突案例见 [docs/AI-CONFLICT-LOG.md](docs/AI-CONFLICT-LOG.md)。

## 业务实体与核心用例

实体：`Taxpayer`（纳税人）、`TaxDeclaration`（申报单）、`AuditRecord`（审核记录）、`TaxType`（税种）、`Payment`（缴款）、`Invoice`（发票）、`User`（账号）、`OperationLog`（操作日志）。

核心用例：
1. 登录 / 注销（Token 会话，停用账号禁止登录）。
2. 纳税人档案列表、条件查询、新增 / 编辑（纳税人识别号唯一、注销状态校验）。
3. 新增纳税申报（计税金额 ≥ 0、所属期起止合法、注销纳税人 / 停用税种禁止申报，税额 = 计税金额 × 税率 ÷ 100，保留 2 位小数）。
4. 提交申报 → 审核通过 / 驳回，全流程写 `audit_record` 留痕（**已提交 / 已审核的申报不允许再修改或删除**）。
5. 缴款登记、发票开具、统计看板与多条件查询（按角色做数据隔离，纳税人只能看自己的数据）。
6. 逾期与滞纳金：已通过且未缴清的申报，超过申报期限（所属期止 + 15 天）后按「未缴税额 × 0.05% × 逾期天数」自动计算滞纳金，缴款时与税款一并登记到 `payment.late_fee`。
7. 待办提醒与账号安全：顶部铃铛按角色展示待审核、待缴款、逾期未缴、驳回待修改、草稿待提交等提醒；`GET /api/todos` 提供数据；账号安全页支持修改登录密码。

真实业务规则示例：`DeclarationService.create()` 校验「已注销纳税人不能申报」「该税种已停用，不能申报」「计税金额不能小于 0」「所属期起始日期不能晚于结束日期」；`submit()` / `update()` 校验状态机；`AuditService` 强制写审核人、审核时间与意见。

演示账号（首次启动由 `SeedData` 自动写入）：

| 账号 | 口令 | 角色 |
|------|------|------|
| `admin` | `admin123` | 系统管理员 |
| `auditor` | `audit123` | 审核员 |
| `taxpayer` | `demo123` | 纳税人（张伟·华信科技，只能查看本人数据） |
| `taxpayer2` | `demo123` | 纳税人（刘洋·恒达贸易，只能查看本人数据） |

## 分层结构

```
src/main/java/com/example/qimo/
├── config/      Database(MySQL JDBC)、DatabaseInitializer(@WebListener)、异常映射、CORS 过滤器
├── model/       8 个业务实体 + 分页/登录 DTO
├── resource/    JAX-RS 资源层（@Path / @GET / @POST），仅做参数接收与响应封装
├── service/     业务规则、状态机、权限校验、SQL 组装（PreparedStatement 参数化）
└── util/        AuthContext、PasswordUtil、SqlUtil、Statuses 等
src/main/webapp/
├── login.html / index.html      前端页面
├── assets/js/                   API 封装与各页面逻辑
├── health.jsp                   健康检查（含数据库连通性）
└── WEB-INF/web.xml              Servlet 3.1 描述符，显式注册 Jersey 2.x
db/                              数据库初始化目录
├── init.sql                     MySQL 8 建库建表脚本（taxdb，8 张表）
└── README.md                    建库与初始化数据说明
docs/
├── 需求/需求规格说明书.md        用例、功能需求、业务规则、非功能需求、验收标准
├── 设计/架构设计说明书.md        分层架构、ADR 技术选型、部署架构、安全设计
├── 设计/数据库设计说明书.md      E-R 图、8 张表字段与索引设计
├── 设计/接口清单.md              REST 接口、参数、权限与错误码
├── 测试/测试用例集.md            测试用例与自动化对应关系
├── 测试/测试报告.md              构建/单元测试/部署验证执行记录
├── 测试/缺陷登记与回归记录.md    缺陷闭环与回归清单
├── AI-CONFLICT-LOG.md           AI 建议与 JavaEE8 基线冲突记录
├── PAIR-DEPLOY.md               配对部署记录
├── BASELINE-CHECK.md            最终基线自检清单
└── SUBMISSION-CHECKLIST.md      课程设计提交材料对照清单
AI_LOG.md                        AI 协作记录（时间/工具/目的/提示要点/采纳与修改）
scripts/verify.sh                部署后一键验证脚本
scripts/preflight.sh             部署前环境与故障分支自检脚本
```

## 本地开发启动方式

```bash
# 1. 准备 MySQL 8，并执行建库脚本（详见 DEPLOY.md）
mysql -h 127.0.0.1 -P 3307 -u root < db/init.sql

# 2. 配置连接（三选一：环境变量 / db.properties / JVM 参数）
cp src/main/resources/db.properties.example src/main/resources/db.properties
# 编辑 db.properties 填入实际地址、账号、口令；该文件已被 .gitignore 排除

# 3. 构建 WAR
./mvnw clean package -DskipTests        # 产物 target/qimo.war

# 4. 部署到 Tomcat 9（不要部署到 Tomcat 10/11，javax.* 应用会 404 / ClassNotFound）
cp target/qimo.war "$CATALINA_HOME/webapps/qimo.war"
"$CATALINA_HOME/bin/catalina.bat" run

# 5. 验证
bash scripts/verify.sh http://127.0.0.1:8080/qimo
# 浏览器访问 http://127.0.0.1:8080/qimo/login.html
```

应用上下文路径为 `/qimo`，REST 接口前缀 `/qimo/api/`，健康检查 `/qimo/health.jsp`。

## 部署方式

完整可复现步骤（含 Docker Compose 一键启动、命令级记录、故障分支）见 **[DEPLOY.md](DEPLOY.md)**。

部署工件清单：`Dockerfile`、`docker-compose.yml`、`.env.example`、`DEPLOY.md`、`db/init.sql`、`src/main/resources/db.properties.example`、`src/main/webapp/health.jsp`、`scripts/verify.sh`。

## 配对部署验证

> 本节为实验六 / 七 / 八要求的证据登记位，需由搭档在**其本人环境**中按 `DEPLOY.md` 从 `git clone` 开始独立部署后，由双方共同填写并附截图 / issue 链接；未实际完成前不得填写「成功」。

| 项目 | 内容 |
|------|------|
| 搭档姓名 | `linanwanttodo`（GitHub 账号；真实姓名待登记） |
| 搭档独立部署我的项目的结果 | **成功**（搭档反馈已按 `DEPLOY.md` 在其特征环境完成部署；共同解决了 IDE 默认 Tomcat 11.0.22 与 JavaEE8 的冲突）。搭档本人签名 / 截图 / issue 链接由本人后续补入，补齐前该项第三方证据标记「待补」 |
| 搭档环境 | 待登记（OS / JDK / Maven / Tomcat 9 / MySQL 8 / 容器运行时具体参数未反馈） |
| 证据 | 待补：搭档仓库中对我项目的部署记录、GitHub issue 链接或签名截图；我方佐证 `screenshots/05-own-health.png`、`06-own-login.png` 与 `scripts/verify.sh` 输出 |
| 我部署搭档项目 | **成功**（2026-11-30，Tomcat 9.0.98 + MySQL 8.0.46，`/demo` 登录 / 设备列表 / 后台总览 / 逾期提醒 4 页全部 HTTP 200，截图见实验七报告图 1~5）；详见 [docs/PAIR-DEPLOY.md](docs/PAIR-DEPLOY.md) |

## 实验进度

| 实验 | 内容 | 仓库对应产出 |
|------|------|--------------|
| 实验四 | AI 辅助编程入门、正式选题、初始 MVP | 分层源码、冲突记录 `docs/AI-CONFLICT-LOG.md` |
| 实验五 | 核心业务闭环、三层代码审查、首次外部部署 | `DeclarationService` / `AuditService`、`DEPLOY.md`、`Dockerfile` |
| 实验六 | 独立部署搭档项目 | `docs/PAIR-DEPLOY.md`（部署记录与文档评分） |
| 实验七 | 双向部署确认、部署加固 | 配置外置、`health.jsp`、`scripts/verify.sh`、`docker-compose.yml` |
| 实验八 | 最终提交与课程总结 | 本 README、部署工件清单、commit 历史 |
| 课程设计提交材料 | 按《设计方案》表 3 组织仓库目录 | `docs/需求`、`docs/设计`、`docs/测试`、`db/`、`src/`、`AI_LOG.md`、`.gitignore` |

## 课程设计文档索引

| 文档 | 路径 |
|------|------|
| 提交材料对照清单（缺什么、在哪、待办） | [docs/SUBMISSION-CHECKLIST.md](docs/SUBMISSION-CHECKLIST.md) |
| 需求规格说明书（v0.2） | [docs/需求/需求规格说明书.md](docs/需求/需求规格说明书.md) |
| 架构设计说明书（含 ADR） | [docs/设计/架构设计说明书.md](docs/设计/架构设计说明书.md) |
| 数据库设计说明书 | [docs/设计/数据库设计说明书.md](docs/设计/数据库设计说明书.md) |
| 接口清单 | [docs/设计/接口清单.md](docs/设计/接口清单.md) |
| 接口默认值与代码一致性核对 | [docs/设计/接口默认值与代码一致性核对.md](docs/设计/接口默认值与代码一致性核对.md) |
| 测试用例集 | [docs/测试/测试用例集.md](docs/测试/测试用例集.md) |
| 功能与测试用例对应关系 | [docs/测试/功能与测试用例对应关系.md](docs/测试/功能与测试用例对应关系.md) |
| 测试报告 | [docs/测试/测试报告.md](docs/测试/测试报告.md) |
| 缺陷登记与回归记录 | [docs/测试/缺陷登记与回归记录.md](docs/测试/缺陷登记与回归记录.md) |
| AI 协作记录 | [AI_LOG.md](AI_LOG.md) |
| 部署手册 | [DEPLOY.md](DEPLOY.md) |
| 数据库初始化说明 | [db/README.md](db/README.md) |

## AI 工具使用声明

本项目在开发与文档整理中使用了 AI 编程助手，所有 AI 产出均经本人核对、修改并能够解释：

| 阶段 | 工具 / 模型 | 使用范围（级别） | 记录位置 |
|------|-------------|------------------|----------|
| 开发与部署（2026-11-28） | IntelliJ IDEA 2026.1 + CodeGPT（ProxyAI）插件，接入硅基流动 SiliconFlow；主对话/补全模型 `zai-org/GLM-5.3-Flash`，提交信息辅助 `claude-haiku-4-5` | L1 代码补全、报错解释、健康检查页；L2 依赖选型比对、建表脚本草案、业务规则草案、安全审查 | `AI_LOG.md`、`docs/AI-CONFLICT-LOG.md` |
| 提交材料整理（2026-12-24） | 豆包办公 AI 助手 | 读取课程考核文档，整理仓库目录与需求/设计/测试文档初稿 | `AI_LOG.md` AI-11 |

- 未采纳的 AI 建议及原因（Jakarta EE、Tomcat 11、Spring Boot 3、H2 等）见 `docs/AI-CONFLICT-LOG.md`。
- 未使用 AI 整包生成项目、未伪造运行结果、未照读 AI 答辩问答脚本。

## 版本与里程碑（标签）

| 标签 | 含义 | 对应提交 |
|------|------|----------|
| v1.0 | 答辩版本：必备文件齐全（需求/设计/测试文档、`db/`、源码、`AI_LOG.md`、README） | 当前 `master` 提交（见 GitHub Releases / Tags） |

> 说明：`v0.1`（需求冻结）、`v0.2`（架构评审）、`v0.5`（中期版本）为课程里程碑标签；前期开发阶段未及时打标签，历史提交无法事后补造，已在 `docs/SUBMISSION-CHECKLIST.md` 如实标注。
