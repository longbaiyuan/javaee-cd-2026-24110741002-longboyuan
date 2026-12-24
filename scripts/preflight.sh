#!/usr/bin/env bash
# ============================================================================
# 部署前/后置自检：五类故障分支自动诊断（实验七新增加固）
# 基线：JavaEE8 (javax.*) + Tomcat 9 + MySQL 8；用法：bash scripts/preflight.sh
# 读取 .env（git-ignored）；每项给出 PASS / FAIL 与可直接执行的处置命令。
# ============================================================================
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$ROOT/scripts/_env.sh"
load_dotenv "$ROOT"

CATALINA_HOME="${CATALINA_HOME:-/path/to/apache-tomcat-9.0.98}"
APP_CONTEXT="${APP_CONTEXT:-qimo}"
APP_PORT="${APP_PORT:-8080}"
MYSQL_HOST="${MYSQL_HOST:-127.0.0.1}"
MYSQL_PORT="${MYSQL_PORT:-3306}"
MYSQL_USER="${MYSQL_USER:-root}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-}"
MYSQL_BIN="${MYSQL_BIN:-mysql}"
SKIP_HTTP="${SKIP_HTTP:-0}"
SKIP_WAR="${SKIP_WAR:-0}"

PASS=0; FAIL=0
ok()   { printf '  [PASS] %-22s %s\n' "$1" "$2"; PASS=$((PASS+1)); }
bad()  { printf '  [FAIL] %-22s %s\n' "$1" "$2"; FAIL=$((FAIL+1)); }
warn() { printf '  [WARN] %-22s %s\n' "$1" "$2"; }

echo "== qimo 部署自检 | context=/$APP_CONTEXT port=$APP_PORT =="

# 1) 命名空间基线：源码里不允许出现 jakarta.* import（JavaEE8 判据）
if grep -R -l '^import jakarta\.' "$ROOT/src/main/java" >/dev/null 2>&1; then
  bad "JavaEE8 命名空间" "发现 jakarta.* import；执行 git grep -n '^import jakarta' 并改回 javax.*"
else
  ok "JavaEE8 命名空间" "src/main/java 全部为 javax.*（Tomcat 9 可加载）"
fi

# 2) Tomcat 版本不对：必须 9.0.x，10/11 是 jakarta.* 会直接 404
VER="$(grep -o 'Apache Tomcat Version [0-9][0-9.]*' "$CATALINA_HOME/RELEASE-NOTES" 2>/dev/null | head -1 | awk '{print $NF}')"
[ -z "$VER" ] && VER="$(unzip -p "$CATALINA_HOME/lib/catalina.jar" META-INF/MANIFEST.MF 2>/dev/null | grep -m1 '^Bundle-Version:' | awk '{print $2}')"
case "$VER" in
  9.0.*) ok "Tomcat 版本" "Apache Tomcat/$VER（符合 JavaEE8 基线）" ;;
  "")    bad "Tomcat 版本" "读不到版本；检查 CATALINA_HOME=$CATALINA_HOME，或执行 catalina.bat version" ;;
  10.*|11.*) bad "Tomcat 版本" "检测到 $VER；Tomcat 10+ 只认 jakarta.*，javax.* WAR 会全 404，必须换回 9.0.x" ;;
  *)     bad "Tomcat 版本" "检测到 $VER，不是课程要求的 9.0.x（8.5 是 JavaEE7/Servlet 3.1）；请换用 Tomcat 9.0.98" ;;
esac

# 3) 端口冲突：占用进程不是 java.exe(Tomcat) 即判为冲突
PORT_LINE="$(netstat -ano 2>/dev/null | grep -E "TCP[[:space:]].*:${APP_PORT}[[:space:]].*LISTENING" | head -1)"
if [ -z "$PORT_LINE" ]; then
  ok "端口 $APP_PORT" "空闲，可启动 Tomcat"
else
  PID="$(printf '%s' "$PORT_LINE" | awk '{print $NF}')"
  # Git Bash 会把 tasklist /FI 的 / 当路径转换，故直接过滤 tasklist 输出的第二列 PID
  IMG="$(tasklist 2>/dev/null | awk -v p="$PID" '$2==p {print $1; exit}')"
  case "$IMG" in
    *java*|*Java*) ok "端口 $APP_PORT" "已被 Tomcat(java.exe, PID $PID) 占用，属本次部署，忽略" ;;
    *)      bad "端口 $APP_PORT" "被非 Java 进程 PID $PID ($IMG) 占用；改 .env 的 APP_PORT 或 taskkill /PID $PID /F" ;;
  esac
fi

# 4) 数据库连接失败：口令/端口错误在这里就会被拦住
MYSQL_ARGS=(-h "$MYSQL_HOST" -P "$MYSQL_PORT" -u "$MYSQL_USER" -e "SELECT 1")
[ -n "$MYSQL_PASSWORD" ] && MYSQL_ARGS+=("-p$MYSQL_PASSWORD")
if "$MYSQL_BIN" "${MYSQL_ARGS[@]}" >/dev/null 2>&1; then
  ok "数据库连接" "$MYSQL_HOST:$MYSQL_PORT 以 $MYSQL_USER 连接成功"
else
  bad "数据库连接" "连不上 $MYSQL_HOST:$MYSQL_PORT；检查 MySQL 服务、.env 的 MYSQL_PASSWORD / MYSQL_PORT"
fi

# 5) WAR 包未解压：部署后 webapps/<context>/WEB-INF 必须存在
if [ "$SKIP_WAR" = "1" ]; then
  warn "WAR 解压" "部署前跳过；启动后重跑本脚本确认"
elif [ -d "$CATALINA_HOME/webapps/$APP_CONTEXT/WEB-INF" ]; then
  ok "WAR 解压" "webapps/$APP_CONTEXT/WEB-INF 已生成"
else
  bad "WAR 解压" "未生成 webapps/$APP_CONTEXT/；看 logs/catalina.*.log，确认 WAR 完整且 webapps 可写"
fi

# 6) 上下文路径错误：WAR 名决定 context，健康检查必须 200
if [ "$SKIP_HTTP" = "1" ]; then
  warn "上下文路径" "启动前跳过 HTTP 检查；启动后再跑一次本脚本"
else
  CODE="$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$APP_PORT/$APP_CONTEXT/health.jsp" 2>/dev/null)"
  case "$CODE" in
    200) ok "上下文路径 /$APP_CONTEXT" "health.jsp 返回 HTTP 200" ;;
    404) bad "上下文路径 /$APP_CONTEXT" "HTTP 404；WAR 名应为 $APP_CONTEXT.war，或访问了 / 根路径" ;;
    *)   warn "上下文路径 /$APP_CONTEXT" "HTTP $CODE（应用可能未启动）；启动后重跑" ;;
  esac
fi

echo "== 结果：PASS=$PASS FAIL=$FAIL =="
[ "$FAIL" -eq 0 ] || {
  echo "存在 $FAIL 项失败，按上面 [FAIL] 行的处置命令修复后重跑；详见 DEPLOY.md §7.1"
  exit 1
}
echo "全部通过：可继续执行 bash scripts/deploy.sh 或访问 http://127.0.0.1:$APP_PORT/$APP_CONTEXT/login.html"
