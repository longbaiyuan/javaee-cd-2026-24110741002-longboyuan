# 最终基线自检（实验八检查清单）

| 检查项 | 命令 | 结果 |
|--------|------|------|
| 无 jakarta.* 源码包名 | `git grep -n jakarta -- '*.java' '*.xml'` | 通过（文档中的 jakarta 仅为冲突记录文字） |
| 无 Tomcat 10+ 配置 | `grep -n 'tomcat:' Dockerfile`、`catalina.bat version` | 通过，`tomcat:9-jdk8` / 9.0.98 |
| 构建成功 | `./mvnw clean package -DskipTests` | 通过，`target/qimo.war` |
| 数据库初始化 | `mysql ... < sql/init.sql` | 通过，taxdb 8 张表 |
| 部署后验证 | `bash scripts/verify.sh` | 通过，健康检查/登录/列表/业务规则 |
| 口令未硬编码 | `git grep -n password -- '*.java'` | 通过，连接参数外置 |
| IDEA 运行配置不是 Tomcat 10+（实验七修正） | 查看 Run Configuration / `javaeeAppServers.xml` | 通过，由 Tomcat 11.0.22 改为 **Tomcat 9.0.98**，上下文 `/qimo`；截图 `screenshots/07-idea-tomcat9.png` |
| 五类故障分支可自动判定（实验七加固） | `bash scripts/preflight.sh` | 通过，正常态 `PASS=6 FAIL=0`；4 类故障注入均被 `[FAIL]` 拦截 |
