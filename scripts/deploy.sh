#!/usr/bin/env bash
# ============================================================================
# qimo 一键部署（实验七新增加固）
# 把「数据库口令 / HTTP 端口 / 上下文路径 / 容器路径」全部外置到 .env，
# 由本脚本渲染 Tomcat 9 的 bin/setenv.bat、按 APP_CONTEXT 复制 WAR、按需改端口。
#   bash scripts/deploy.sh            # 只做配置渲染 + 工件就位 + 自检（不启动）
#   bash scripts/deploy.sh --start    # 追加前台启动 catalina.bat run（日志可见）
# 基线：JavaEE8 (javax.*) + Tomcat 9 + JRE/JDK 8 + MySQL 8
# ============================================================================
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$ROOT/scripts/_env.sh"
load_dotenv "$ROOT"

CATALINA_HOME="${CATALINA_HOME:-/path/to/apache-tomcat-9.0.98}"
JAVA_HOME="${JAVA_HOME:-/path/to/jdk8-or-jre8}"
APP_CONTEXT="${APP_CONTEXT:-qimo}"
APP_PORT="${APP_PORT:-8080}"
MYSQL_HOST="${MYSQL_HOST:-127.0.0.1}"
MYSQL_PORT="${MYSQL_PORT:-3306}"
MYSQL_USER="${MYSQL_USER:-root}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-}"
TAX_DB_URL="${TAX_DB_URL:-jdbc:mysql://$MYSQL_HOST:$MYSQL_PORT/taxdb?useUnicode=true&characterEncoding=utf8&serverTimezone=Asia/Shanghai&useSSL=false&allowPublicKeyRetrieval=true}"
TAX_DB_USER="${TAX_DB_USER:-$MYSQL_USER}"
TAX_DB_PASSWORD="${TAX_DB_PASSWORD:-$MYSQL_PASSWORD}"

WAR_SOURCE="$ROOT/target/qimo.war"
[ -f "$WAR_SOURCE" ] || { echo "FAIL 找不到 $WAR_SOURCE，请先 ./mvnw package"; exit 1; }
[ -d "$CATALINA_HOME/webapps" ] || { echo "FAIL CATALINA_HOME 不对：$CATALINA_HOME"; exit 1; }

echo "== 1/5 部署前自检（环境 / 版本 / 端口 / 数据库）=="
SKIP_HTTP=1 SKIP_WAR=1 bash "$ROOT/scripts/preflight.sh" || exit 1

echo "== 2/5 渲染 Tomcat 9 的 bin/setenv.bat（口令来自 .env，不进仓库）=="
tpl="$(cat "$ROOT/config/setenv.bat.template")"
# Bash 的 ${var//pat/repl} 会把替换串里的 & 当成「匹配到的内容」，JDBC URL 含 & 必须先转义
esc_url="$(printf '%s' "$TAX_DB_URL" | sed 's/&/\\&/g')"
esc_user="$(printf '%s' "$TAX_DB_USER" | sed 's/&/\\&/g')"
esc_pass="$(printf '%s' "$TAX_DB_PASSWORD" | sed 's/&/\\&/g')"
tpl="${tpl//@TAX_DB_URL@/$esc_url}"
tpl="${tpl//@TAX_DB_USER@/$esc_user}"
tpl="${tpl//@TAX_DB_PASSWORD@/$esc_pass}"
printf '%s\n' "$tpl" > "$CATALINA_HOME/bin/setenv.bat"
echo "  已写入 $CATALINA_HOME/bin/setenv.bat （TAX_DB_USER=$TAX_DB_USER，口令已隐藏）"

echo "== 3/5 上下文路径外置：APP_CONTEXT=$APP_CONTEXT =="
cp "$WAR_SOURCE" "$CATALINA_HOME/webapps/$APP_CONTEXT.war"
echo "  已复制 target/qimo.war -> webapps/$APP_CONTEXT.war （访问 /$APP_CONTEXT/login.html）"

echo "== 4/5 端口外置：APP_PORT=$APP_PORT =="
CUR_PORT="$(grep -o '<Connector port="[0-9]*" protocol="HTTP/1.1"' "$CATALINA_HOME/conf/server.xml" 2>/dev/null | grep -o '[0-9]*' | head -1)"
if [ "$CUR_PORT" = "$APP_PORT" ]; then
  echo "  server.xml 已是 $APP_PORT，无需修改"
else
  cp "$CATALINA_HOME/conf/server.xml" "$CATALINA_HOME/conf/server.xml.bak.$(date +%Y%m%d%H%M%S)"
  sed -i -E "s|<Connector port=\"[0-9]+\" protocol=\"HTTP/1.1\"|<Connector port=\"$APP_PORT\" protocol=\"HTTP/1.1\"|" "$CATALINA_HOME/conf/server.xml"
  echo "  server.xml 的 Connector 已由 $CUR_PORT 改为 $APP_PORT（原文件已备份）"
fi

echo "== 5/5 启动方式 =="
WIN_TC="$(cygpath -w "$CATALINA_HOME" 2>/dev/null || printf '%s' "$CATALINA_HOME")"
WIN_JH="$(cygpath -w "$JAVA_HOME" 2>/dev/null || printf '%s' "$JAVA_HOME")"
echo "  set JAVA_HOME=$WIN_JH"
echo "  set CATALINA_HOME=$WIN_TC"
echo "  call \"%CATALINA_HOME%\\bin\\catalina.bat\" run"
echo "  启动后：bash scripts/preflight.sh && bash scripts/verify.sh http://127.0.0.1:$APP_PORT/$APP_CONTEXT"

if [ "${1:-}" = "--start" ]; then
  echo "== 前台启动 Tomcat 9（Ctrl+C 停止）=="
  JAVA_HOME="$WIN_JH" CATALINA_HOME="$WIN_TC" cmd //c "\"$WIN_TC\\bin\\catalina.bat\" run"
fi
