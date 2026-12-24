#!/usr/bin/env bash
# 公共 .env 加载器：命令行/CI 已显式设置的环境变量优先，.env 只补默认值。
# 这样既能「一处配置」，又能用 APP_CONTEXT=wrong bash scripts/preflight.sh 做故障注入。
load_dotenv() {
  local root="$1" file line key val
  file="$root/.env"
  [ -f "$file" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    case "$line" in ''|\#*) continue ;; esac
    key="${line%%=*}"
    [ "$key" = "$line" ] && continue
    val="${line#*=}"
    key="$(printf '%s' "$key" | tr -d '[:space:]')"
    val="${val#\"}"; val="${val%\"}"
    val="${val#\'}"; val="${val%\'}"
    if [ -z "${!key+x}" ]; then
      export "$key=$val"
    fi
  done < "$file"
}
