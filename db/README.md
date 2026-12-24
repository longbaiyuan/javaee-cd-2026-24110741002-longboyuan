# 数据库初始化说明（db/）

## 文件
| 文件 | 说明 |
|------|------|
| `init.sql` | MySQL 8 建库脚本：`CREATE DATABASE IF NOT EXISTS taxdb` + 8 张表（`sys_user`、`taxpayer`、`tax_type`、`tax_declaration`、`audit_record`、`payment`、`invoice`、`operation_log`）+ 表数量校验查询 |

## 一键建库
```bash
mysql -h 127.0.0.1 -P 3306 -u root --default-character-set=utf8mb4 < db/init.sql
```
执行成功后可看到 `taxdb 初始化完成`，`table_count = 8`。

## 初始化数据（演示数据）
建表脚本只负责结构；**演示数据由应用首次启动时自动写入**（`src/main/java/com/example/qimo/config/SeedData.java`，`sys_user` 表为空时执行，写入过程在一个事务内完成）：

| 数据 | 内容 |
|------|------|
| 税种（6） | 增值税 13%、企业所得税 25%、个人所得税 3%、印花税 0.05%、消费税 5%、房产税 1.2% |
| 纳税人（6） | 含企业、个体工商户、自然人，含 1 个「停业」、1 个「注销」样例 |
| 账号（4） | `admin/admin123`（管理员）、`auditor/audit123`（审核员）、`taxpayer/demo123`（张伟·华信科技）、`taxpayer2/demo123`（刘洋·恒达贸易） |
| 业务样例 | 若干申报单及审核记录、6 张发票（含 1 张已作废） |

> 说明：演示数据不单独提供 `seed.sql`，原因有两点：一是口令需经 `PasswordUtil.hash()`（SHA-256）生成，配合 `SeedData` 可保证演示账号口令可直接登录；二是应用首次启动与 Docker 首次启动都会自动执行同一份 `SeedData` 逻辑，避免 SQL 与 Java 两份样例数据不一致。

## 与代码的一致性
`db/init.sql` 与 `Database.createSchema()` 的建表语句保持一致，均使用 `IF NOT EXISTS`，因此「先跑脚本再启动应用」或「让应用启动时自建表」两种方式都可以，且不会重复报错。