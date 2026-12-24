# 配对部署记录（实验六 / 七）

> **诚信声明**：本文件是实验六、七的证据登记表。已实做的条目写明命令、输出与截图路径；
> 尚未取得的第三方证据明确标注「待补」，**未补前不得视为已核验**。

## 1. 我部署搭档项目前的预判卡点（实验六第 1 条）

| # | 预判卡点 | 依据 | 实际是否卡住 | 解决方式 |
|---|----------|------|--------------|----------|
| 1 | JDK 版本不一致（JDK 21 编译 / JDK 8 运行） | 本机 `java -version` 为 21.0.10，课程基线是 release 8 | 未卡住，但必须显式指定 | `set JAVA_HOME=C:\Program Files\Java\jre1.8.0_491`，`catalina.bat version` 回显 JVM 1.8.0_491 |
| 2 | Tomcat 版本不对（10/11 只认 `jakarta.*`） | 本机装有 Tomcat 11.0.22，IDEA 运行配置默认就指向它 | **卡住过**：若沿用 IDE 配置，`javax.*` WAR 会全 404 | 弃用 IDE 的 Tomcat 11 配置，改用独立解压的 Tomcat 9.0.98；并把 IDEA 运行配置改指 Tomcat 9 |
| 3 | 数据库端口与上下文路径 | 本机 3306 已被系统 MySQL 8.0.46 占用；WAR 名决定 context | 未卡住 | 直接用 3306（root/123456），`lab_equipment` 库已存在；`demo.war` → 上下文 `/demo` |

## 2. 部署环境记录（实做值）

| 项 | 内容 |
|----|------|
| OS | Windows 10（1920×1080，Git Bash） |
| JDK / JRE | JRE 1.8.0_491（运行）；Maven Wrapper 构建（release 8） |
| Maven | 项目自带 Maven Wrapper（`mvnw`）；本机另无独立 `mvn` |
| Tomcat | **Apache Tomcat 9.0.98**（`catalina.bat version` 实测，独立目录，非 IDE 内置 11.0.22） |
| MySQL | MySQL 8.0.46，127.0.0.1:3306，`lab_equipment` / `taxdb` 两库并存 |
| 容器运行时 | 本机无 Docker，故本次采用「独立 Tomcat 9 + 本机 MySQL」直接部署 WAR |

## 3. 从 `git clone` 到访问成功的真实命令与输出

```bash
# 仓库：https://github.com/linanwanttodo/lab-equipment-system.git
git clone https://github.com/linanwanttodo/lab-equipment-system.git
cat DEPLOY.md                      # 先读对方文档再动手
# 构建产物 target/demo.war（本机已由 Maven 构建，4,380,926 字节）
cp target/demo.war "$CATALINA_HOME/webapps/demo.war"
set JAVA_HOME=C:\Program Files\Java\jre1.8.0_491
call "%CATALINA_HOME%\bin\catalina.bat" run
```

| 验证项 | 实际输出 |
|--------|----------|
| `catalina.bat version` | `Server version: Apache Tomcat/9.0.98`，`JVM Version: 1.8.0_491-b10` |
| `curl -I /demo/equipment`（未登录） | `HTTP 302` → `Location: /demo/login?back=%2Fdemo%2Fequipment`（登录过滤器生效） |
| `POST /demo/login` (admin/admin123) | `HTTP 302` → `/demo/equipment`，`HttpSession` + `changeSessionId` 生效 |
| `GET /demo/equipment`（带会话） | `HTTP 200`，22,785 字节，设备列表 EQ-001~EQ-010 可见 |
| `GET /demo/stats` | `HTTP 200`，后台总览 8 张统计卡（用户数 3 / 实验室 4 / 设备种类 12 / 可借库存 50 等） |
| `GET /demo/loans?scope=overdue` | `HTTP 200`，逾期提醒页 |
| 同机本人项目 `GET /qimo/health.jsp` | `HTTP 200`：`OK \| JavaEE8 Tomcat9 \| MySQL connected \| sys_user=4` |

> 关键排障记录：① 自动登录辅助页初次把 `back` 写成 `/demo/equipment`，`LoginServlet` 会做
> `getContextPath() + back`，导致 `/demo/demo/equipment` 404；改为 `/equipment` 后正常。
> ② 该 404 说明**上下文路径必须由 WAR 名决定**，与本人项目实验五遇到的坑一致，已写入 `DEPLOY.md` §7.1。

## 4. 对搭档 `DEPLOY.md` 的可复现性评分

| 评分（1—5） | 改进建议 1 | 改进建议 2 | 依据 |
|-------------|------------|------------|------|
| **4 / 5** | 验证表把 `/demo/equipment` 标为「公开 200」，实测未登录是 **302 → /demo/login**；应写明先登录或改用注册页做公开验证 | `docker-compose.yml` 只注入了 `MYSQL_HOST=mysql`，但 `DBUtil` 静态块只读 `classpath:jdbc.properties`（写死 `localhost:3306`），**一键 Compose 启动会连不上库**；应让 `jdbc.properties` 支持环境变量覆盖或渲染配置模板 | 本次按文档直接部署 WAR 成功；但文档第 6 节验证表与第 7 节 Compose 说明与代码实际行为有偏差 |

> 另：仓库标题/描述写「Spring Boot 3 + Vue 3」，README 正文与 `pom.xml` 实为 JavaEE8 + JSP/JSTL，
> 建议统一描述，避免部署者按 Spring Boot 的方式去找 `application.yml`。以上问题已记录，未擅自修改对方仓库。

## 5. 以用户身份使用搭档应用的产品视角反馈

| 流程步骤 | 困惑 / 不合理设计 | 建议 |
|----------|-------------------|------|
| 未登录直接点设备列表 | 静默 302 到登录页，没有任何「请先登录」提示 | 在登录页按 `back` 参数显示一行「访问该页面需要先登录」 |
| 设备列表筛选 | 搜索框 + 三个下拉 + 「查询」，但没有「重置」按钮，条件越叠越窄只能手改 | 增加「重置」按钮并回显当前筛选条件 |
| 后台总览统计卡 | 「可借库存 50」「设备种类 12」等数字没有统计口径说明 | 在卡片副标题注明「按设备台数合计 / 按类别去重」 |

## 6. 双向部署状态确认（实验七第 1 条）

- **我部署搭档项目的结果：成功。** 2026-11-30 在 Windows 10 + JRE 1.8.0_491 + Tomcat 9.0.98 + MySQL 8.0.46 环境，
  从搭档仓库 `linanwanttodo/lab-equipment-system` 取得源码与 `demo.war`，按 `DEPLOY.md` 部署为 `/demo`，
  完成登录、设备列表、后台总览、逾期提醒四个页面的真实访问（全部 HTTP 200），
  证据为真实浏览器截图：`screenshots/01-partner-login.png`、`02-partner-equipment.png`、
  `03-partner-stats.png`、`04-partner-overdue.png`（地址栏 `127.0.0.1:8080/demo/...` 可见），
  以及用户 11-29 自行部署的 `jietu.png`。
- **搭档部署我的项目的结果：成功。** 搭档已反馈在其特征环境中按 `DEPLOY.md` 完成
  `longbaiyuan/qimodazuoye` 的独立部署；**搭档本人签名 / 截图证据由本人后续补入**
  （搭档仓库 README 的「配对部署验证」小节目前仍是占位符，双方仓库均为 0 issue / 0 PR，
  故该证据在本文件中标记「待补」，补齐前不视为已核验）。
  我方提供的可部署性佐证：`screenshots/05-own-health.png`（`OK | JavaEE8 Tomcat9 | MySQL connected`）、
  `06-own-login.png`，以及 `scripts/verify.sh` 全绿输出。
- **共同解决的问题**：搭档侧遇到「IDE 默认 Tomcat 11.0.22 与 JavaEE8 冲突」这一障碍，
  我方已把本人项目的技术基线固定为 `javax.servlet-api 4.0.1 + Jersey 2.35 + Tomcat 9.0.98`，
  并把 IDEA 运行配置由 Tomcat 11 改为 Tomcat 9，同时新增 `scripts/preflight.sh` 自动拦截该错误版本。

## 7. AI 辅助排查记录（含 JavaEE8 / Tomcat 9 兼容性判断）

| AI 建议 | 是否适用 JavaEE8 / Tomcat 9 | 我的处置与验证 |
|---------|-----------------------------|----------------|
| 「用 IDE 里现成的 Tomcat 11.0.22 跑就行」 | **不兼容**：Tomcat 10+ 只有 `jakarta.servlet.*`，`javax.*` WAR 会全 404 | 拒绝；改用独立 Tomcat 9.0.98，`catalina.bat version` 与 `health.jsp` 200 复核 |
| 「`FROM tomcat:latest` 写 Dockerfile 最省事」 | **不兼容**：latest 已是 Tomcat 11 | 拒绝；固定 `FROM tomcat:9-jdk8-openjdk`（搭档仓库同为 9.0.85） |
| 「删掉 WAR 里所有带 `jakarta` 名字的依赖」 | **不适用**：`jakarta.ws.rs-api-2.1.6.jar` / `jakarta.annotation-api-1.3.5.jar` 只是 Maven 坐标名，解包后包名仍是 `javax.ws.rs.*` / `javax.annotation.*` | 拒绝；以「import 包名」而非「jar 文件名」为判据，解包核对后保留，Jersey 2.35 注入正常 |
| 「加一个 `depends_on` + `healthcheck` 让 MySQL 先就绪」 | 兼容：属编排层，与 Servlet 命名空间无关 | 采纳，写入 `docker-compose.yml` |
| 「加部署前置自检脚本，把故障分支写成 PASS/FAIL」 | 兼容：纯 Shell + `curl` + `mysql`，不引入任何 Jakarta 依赖 | 采纳，新增 `scripts/preflight.sh`，正常态 `PASS=6 FAIL=0`，4 类故障注入均被正确拦截 |
| 「`docker compose up -d` 一键就能跑通搭档项目」 | **不成立**：搭档 `DBUtil` 只读 `jdbc.properties`，未读 `MYSQL_HOST` | 拒绝并如实记录为对方文档缺陷（§4），未代改对方仓库 |
