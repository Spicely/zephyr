#!/bin/bash
{
set -euo pipefail

# 捕获中断/终止信号，立即退出防止继续上传或发送通知
ABRT_FLAG=false
BUILD_MARKER=""
cleanup_temp() {
  [[ -n "${BUILD_MARKER:-}" && -f "${BUILD_MARKER:-}" ]] && rm -f "$BUILD_MARKER" || true
}
cleanup_on_abort() {
  ABRT_FLAG=true
  cleanup_temp
  echo ""
  echo "🛑 检测到任务被手动停止 (SIGINT/SIGTERM/SIGHUP)，已取消后续上传与通知！"
  exit 130
}
trap cleanup_temp EXIT
trap cleanup_on_abort INT TERM HUP

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

# 默认参数（由 tool/create.dart 自动同步项目信息，也可通过命令行或环境变量覆盖）
APP_DISPLAY_NAME="Zephyr"
FLAVOR="zephyr"
OBS_PROJECT="zephyr"
ENV_TYPE="prod"
CONFIG_FILE=""
SKIP_BUILD=false
SKIP_NOTIFY=false
CHECK_OBS_ONLY=false
DRY_RUN=false
NO_CLEAN=false
ALLOW_EXAMPLE=false
CREDENTIALS_PATH=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --env)
      ENV_TYPE="$2"
      shift 2
      ;;
    --flavor)
      FLAVOR="$2"
      shift 2
      ;;
    --config)
      CONFIG_FILE="$2"
      shift 2
      ;;
    --project)
      OBS_PROJECT="$2"
      shift 2
      ;;
    --credentials)
      CREDENTIALS_PATH="$2"
      shift 2
      ;;
    --skip-build)
      SKIP_BUILD=true
      shift 1
      ;;
    --skip-notify)
      SKIP_NOTIFY=true
      shift 1
      ;;
    --check-obs)
      CHECK_OBS_ONLY=true
      shift 1
      ;;
    --dry-run)
      DRY_RUN=true
      shift 1
      ;;
    --no-clean)
      NO_CLEAN=true
      shift 1
      ;;
    --allow-example)
      ALLOW_EXAMPLE=true
      shift 1
      ;;
    *)
      echo "未知参数: $1" >&2
      exit 1
      ;;
  esac
done

case "$ENV_TYPE" in
  prod|release)
    ENV_TYPE="prod"
    ENV_LABEL="正式服"
    ;;
  test)
    ENV_TYPE="test"
    ENV_LABEL="测试服"
    ;;
  dev)
    ENV_TYPE="dev"
    ENV_LABEL="开发服"
    ;;
  *)
    ENV_LABEL="$ENV_TYPE"
    ;;
esac

if [[ -z "$CONFIG_FILE" ]]; then
  CONFIG_FILE="$PROJECT_ROOT/config/${ENV_TYPE}.json"
fi

resolve_base_python() {
  if command -v python3 >/dev/null 2>&1; then
    echo "python3"
  elif command -v python >/dev/null 2>&1; then
    echo "python"
  else
    echo "❌ 未找到 python3/python，请先安装 Python 3 后再运行。" >&2
    exit 1
  fi
}

resolve_obs_python() {
  local base_python
  base_python=$(resolve_base_python)

  if "$base_python" -c "import obs" >/dev/null 2>&1; then
    echo "$base_python"
    return 0
  fi

  local venv_dir="$SCRIPT_DIR/.venv-obs"
  local venv_python="$venv_dir/bin/python"
  if [[ -x "$venv_python" ]] && "$venv_python" -c "import obs" >/dev/null 2>&1; then
    echo "$venv_python"
    return 0
  fi

  echo "📦 正在准备华为云 OBS Python SDK (esdk-obs-python==3.26.6)..." >&2
  if "$base_python" -m venv "$venv_dir" >/dev/null 2>&1 && [[ -x "$venv_python" ]]; then
    if "$venv_python" -m pip install --disable-pip-version-check -q -r "$SCRIPT_DIR/requirements-obs.txt" >&2 \
      && "$venv_python" -c "import obs" >/dev/null 2>&1; then
      echo "$venv_python"
      return 0
    fi
  fi

  if "$base_python" -m pip install --user --disable-pip-version-check -q -r "$SCRIPT_DIR/requirements-obs.txt" >&2; then
    if "$base_python" -c "import obs" >/dev/null 2>&1; then
      echo "$base_python"
      return 0
    fi
  fi

  echo "❌ 自动安装 esdk-obs-python==3.26.6 失败，请手动执行: $base_python -m pip install esdk-obs-python==3.26.6" >&2
  exit 1
}

check_obs_ready() {
  local obs_python="$1"
  local args=("$SCRIPT_DIR/obs_apk_upload.py" --check-config --project "$OBS_PROJECT")
  if [[ -n "$CREDENTIALS_PATH" ]]; then
    args+=(--credentials "$CREDENTIALS_PATH")
  fi

  local check_json
  if ! check_json=$("$obs_python" "${args[@]}"); then
    echo "❌ 华为云 OBS 上传配置未就绪，已取消后续操作。" >&2
    exit 1
  fi

  "$obs_python" - "$check_json" <<'EOF'
import json
import sys

info = json.loads(sys.argv[1])
print(
    f"☁️ 华为云 OBS 配置就绪: bucket={info['bucket']}, "
    f"prefix={info['prefix']}/{info['project']}, "
    f"credentialSource={info['credentialSource']}"
)
EOF
}

load_notify_env_file() {
  local env_file="$1"
  [[ -f "$env_file" ]] || return 0
  while IFS= read -r raw_line || [[ -n "$raw_line" ]]; do
    local line="${raw_line%$'\r'}"
    line="${line#"${line%%[![:space:]]*}"}"
    [[ -z "$line" || "$line" == \#* || "$line" != *=* ]] && continue
    local key="${line%%=*}"
    local val="${line#*=}"
    key="${key%"${key##*[![:space:]]}"}"
    val="${val#"${val%%[![:space:]]*}"}"
    val="${val%"${val##*[![:space:]]}"}"
    if [[ ${#val} -ge 2 && ( ( "${val:0:1}" == '"' && "${val: -1}" == '"' ) || ( "${val:0:1}" == "'" && "${val: -1}" == "'" ) ) ]]; then
      val="${val:1:${#val}-2}"
    fi
    case "$key" in
      DINGTALK_WEBHOOK_URL)
        [[ -z "${DINGTALK_WEBHOOK_URL:-}" ]] && DINGTALK_WEBHOOK_URL="$val"
        ;;
      DINGTALK_AT_MOBILES)
        [[ -z "${DINGTALK_AT_MOBILES:-}" ]] && DINGTALK_AT_MOBILES="$val"
        ;;
    esac
  done < "$env_file"
}

release_stale_gradle_cache_locks() {
  command -v lsof >/dev/null 2>&1 || return 0

  local gradle_home="${GRADLE_USER_HOME:-$HOME/.gradle}"
  local wrapper_props="$PROJECT_ROOT/android/gradle/wrapper/gradle-wrapper.properties"
  local expected_ver=""

  if [[ -f "$wrapper_props" ]]; then
    expected_ver=$(sed -nE 's#^distributionUrl=.*gradle-([0-9][0-9A-Za-z._-]*)-(all|bin)\.zip.*#\1#p' "$wrapper_props" | head -n 1 || true)
  fi

  local lock_file pid cmd ver log_file last_state
  local checked_pids=""
  for lock_file in \
    "$gradle_home/caches/modules-2/modules-2.lock" \
    "$gradle_home/caches/journal-1/journal-1.lock"; do
    [[ -f "$lock_file" ]] || continue
    while IFS= read -r pid; do
      [[ -n "$pid" ]] || continue
      case " $checked_pids " in
        *" $pid "*) continue ;;
      esac
      checked_pids="$checked_pids $pid"

      cmd=$(ps -p "$pid" -o command= 2>/dev/null || true)
      [[ "$cmd" == *"org.gradle.launcher.daemon.bootstrap.GradleDaemon"* ]] || continue
      ver=$(printf '%s\n' "$cmd" | awk '{print $NF}')

      if [[ -n "$expected_ver" && "$ver" == "$expected_ver" && "$cmd" != *"redhat.java"* ]]; then
        continue
      fi

      log_file="$gradle_home/daemon/$ver/daemon-$pid.out.log"
      last_state=$({ grep -E "Marking the daemon as (idle|busy)" "$log_file" 2>/dev/null || true; } | tail -n 1 | grep -oE "(idle|busy)" || true)
      if [[ "$last_state" == "idle" ]]; then
        echo "🧹 检测到空闲的冲突 Gradle Daemon (PID=$pid, Gradle $ver, 期望 ${expected_ver:-unknown})，正在释放..."
        kill -TERM "$pid" 2>/dev/null || true
        for _ in 1 2 3 4 5 6 7 8 9 10; do
          kill -0 "$pid" 2>/dev/null || break
          sleep 0.5
        done
      else
        echo "⚠️ 检测到其他 Gradle Daemon (PID=$pid, Gradle $ver, 状态=${last_state:-unknown}) 正在占用缓存锁，跳过终止..."
      fi
    done < <(lsof -t "$lock_file" 2>/dev/null || true)
  done
}

BASE_PYTHON=$(resolve_base_python)

if [[ "$CHECK_OBS_ONLY" == "true" ]]; then
  OBS_PYTHON=$(resolve_obs_python)
  check_obs_ready "$OBS_PYTHON"
  exit 0
fi

# 读取环境配置中的渠道与 AppId（仅用于展示与通知摘要）
CHANNEL=""
APP_ID=""
if [[ -f "$CONFIG_FILE" ]]; then
  read -r CHANNEL APP_ID < <("$BASE_PYTHON" - "$CONFIG_FILE" <<'EOF'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as fh:
    data = json.load(fh)
print(data.get("CHANNEL_ANDROID", ""), data.get("APP_ID_ANDROID", ""))
EOF
  )
fi

if [[ "$ENV_TYPE" == "prod" && "$SKIP_BUILD" == "false" ]]; then
  VERIFY_ARGS=("$SCRIPT_DIR/verify_config.py" --env prod --config "$CONFIG_FILE")
  if [[ "$ALLOW_EXAMPLE" == "true" ]]; then
    VERIFY_ARGS+=(--allow-example)
  fi
  "$BASE_PYTHON" "${VERIFY_ARGS[@]}"
fi

if [[ "$DRY_RUN" == "true" ]]; then
  OBS_PYTHON="$BASE_PYTHON"
else
  OBS_PYTHON=$(resolve_obs_python)
  check_obs_ready "$OBS_PYTHON"
fi

echo "=========================================="
echo "🚀 开始处理 ${APP_DISPLAY_NAME} APK (${ENV_LABEL} | FLAVOR=${FLAVOR} | CHANNEL=${CHANNEL:-N/A} | ID=${APP_ID:-N/A})"
echo "=========================================="

APK_DIR="$PROJECT_ROOT/build/app/outputs/apk/${FLAVOR}/release"
FLUTTER_APK_DIR="$PROJECT_ROOT/build/app/outputs/flutter-apk"

# 1. 编译 APK
if [[ "$SKIP_BUILD" == "false" ]]; then
  echo "📦 正在执行 Flutter 打包 (config=$CONFIG_FILE)..."
  rm -f "$APK_DIR"/*.apk 2>/dev/null || true

  release_stale_gradle_cache_locks
  BUILD_MARKER=$(mktemp)

  if [[ "$NO_CLEAN" == "false" ]]; then
    if ! flutter clean; then
      echo "❌ flutter clean 失败，取消后续操作！" >&2
      exit 1
    fi
  fi

  if ! flutter pub get || ! flutter build apk --release \
    --flavor "$FLAVOR" \
    --target lib/main.dart \
    --dart-define-from-file="$CONFIG_FILE" \
    --split-debug-info=build/symbols \
    --obfuscate; then
    echo "❌ Flutter 编译未成功完成，取消上传与通知！" >&2
    exit 1
  fi

  if [[ "$ABRT_FLAG" == "true" ]]; then
    echo "❌ 编译已被中止，取消上传与通知！" >&2
    exit 1
  fi
else
  echo "⏭️ 已跳过编译步骤，直接使用最新产物..."
fi

# 2. 查找最新生成的 APK 并校验产物有效性
APK_PATH=$(ls -t "$APK_DIR"/*.apk 2>/dev/null | head -n 1 || true)
if [[ -z "$APK_PATH" ]]; then
  APK_PATH=$(ls -t "$FLUTTER_APK_DIR"/app-"${FLAVOR}"-release.apk "$FLUTTER_APK_DIR"/*.apk 2>/dev/null | head -n 1 || true)
fi

if [[ -z "$APK_PATH" || ! -f "$APK_PATH" || ! -s "$APK_PATH" ]]; then
  echo "❌ 未找到有效的 APK 文件，取消后续操作: $APK_DIR" >&2
  exit 1
fi

if [[ "$SKIP_BUILD" == "false" && -n "${BUILD_MARKER:-}" ]]; then
  if [[ ! "$APK_PATH" -nt "$BUILD_MARKER" ]]; then
    echo "❌ 检测到 APK 并非本次编译新生成产物，可能编译已被中止，取消后续操作！" >&2
    exit 1
  fi
fi

ORIG_FILENAME=$(basename "$APK_PATH")
APK_SIZE=$(du -h "$APK_PATH" | awk '{print $1}')
echo "✅ 找到 APK: $ORIG_FILENAME ($APK_SIZE)"

# 3. 本地归档备份到 dist/apks
DIST_DIR="$PROJECT_ROOT/dist/apks"
mkdir -p "$DIST_DIR"

TIMESTAMP=$(date '+%Y%m%d_%H%M%S')
VERSION_STR=$(grep -E '^version:' "$PROJECT_ROOT/pubspec.yaml" | awk '{print $2}' | tr -d '\r' | tr '+' '_' || true)
[[ -z "$VERSION_STR" ]] && VERSION_STR="latest"

SAFE_FILENAME="${FLAVOR}_${VERSION_STR}_${ENV_TYPE}_${TIMESTAMP}.apk"
LATEST_FILENAME="${FLAVOR}_${ENV_TYPE}_latest.apk"

cp "$APK_PATH" "$DIST_DIR/$ORIG_FILENAME"
cp "$APK_PATH" "$DIST_DIR/$SAFE_FILENAME"
cp "$APK_PATH" "$DIST_DIR/$LATEST_FILENAME"
echo "📂 已本地备份 APK 到: $DIST_DIR/$SAFE_FILENAME"

# 4. 上传 APK 至华为云 OBS
echo "☁️ 正在上传 APK 至华为云 OBS (project=$OBS_PROJECT)..."
UPLOAD_ARGS=("$SCRIPT_DIR/obs_apk_upload.py" --file "$APK_PATH" --project "$OBS_PROJECT")
if [[ -n "$CREDENTIALS_PATH" ]]; then
  UPLOAD_ARGS+=(--credentials "$CREDENTIALS_PATH")
fi
if [[ "$DRY_RUN" == "true" ]]; then
  UPLOAD_ARGS+=(--dry-run)
fi

if ! UPLOAD_JSON=$("$OBS_PYTHON" "${UPLOAD_ARGS[@]}"); then
  echo "❌ 华为云 OBS 上传失败，取消发送通知！" >&2
  exit 1
fi

read -r DOWNLOAD_URL OBJECT_KEY < <("$OBS_PYTHON" - "$UPLOAD_JSON" <<'EOF'
import json
import sys

data = json.loads(sys.argv[1])
print(data.get("downloadUrl", ""), data.get("objectKey", ""))
EOF
)

if [[ -z "$DOWNLOAD_URL" ]]; then
  echo "❌ 未获取到华为云 OBS 下载地址，取消发送通知！" >&2
  exit 1
fi

echo "✅ OBS 对象名: $OBJECT_KEY"
echo "🌐 公网下载地址 (华为云 OBS): $DOWNLOAD_URL"

# 5. 发送钉钉通知（可选：未配置 Webhook 或 --skip-notify 时自动跳过）
load_notify_env_file "$SCRIPT_DIR/.notify.env"
load_notify_env_file "$HOME/.zephyr_notify.env"

if [[ "$SKIP_NOTIFY" == "true" || "$DRY_RUN" == "true" || -z "${DINGTALK_WEBHOOK_URL:-}" ]]; then
  echo "ℹ️ 未配置 DINGTALK_WEBHOOK_URL 或已跳过通知，跳过钉钉通知。"
  exit 0
fi

GIT_CHANGES=$(git log -n 3 --pretty=format:"- %s (%h - %an)" 2>/dev/null || echo "- 暂无 Git 提交记录")
BUILD_TIME=$(date '+%Y-%m-%d %H:%M:%S')

echo "📨 正在发送钉钉群通知..."
RESPONSE=$("$OBS_PYTHON" - "$DINGTALK_WEBHOOK_URL" "$APP_DISPLAY_NAME" "$ENV_LABEL" "$VERSION_STR" "${CHANNEL:-N/A}" "$APK_SIZE" "$BUILD_TIME" "$DOWNLOAD_URL" "$GIT_CHANGES" "${DINGTALK_AT_MOBILES:-}" <<'EOF'
import json
import sys
import urllib.request

webhook_url, app_name, env_label, version_str, channel, apk_size, build_time, download_url, git_changes, raw_mobiles = sys.argv[1:11]
version_display = version_str.replace("_", "+")
at_mobiles = [m.strip() for m in raw_mobiles.split(",") if m.strip()]
at_text = " ".join(f"@{m}" for m in at_mobiles)
at_block = f"{at_text}\n\n" if at_text else ""

markdown_text = (
    f"### 🚀 {app_name} APK 打包完成 ({env_label})\n\n"
    f"{at_block}"
    f"- **版本信息**: `{version_display}` (`{channel}`)\n"
    f"- **安装包大小**: `{apk_size}`\n"
    f"- **打包时间**: {build_time}\n\n"
    f"#### 📝 最新变更内容 (最近3条提交)\n"
    f"{git_changes}\n\n"
    f"### 📥 [点击直接下载 APK 安装包]({download_url})\n"
)

payload = {
    "msgtype": "markdown",
    "markdown": {
        "title": f"{app_name} APK 构建更新通知 ({env_label})",
        "text": markdown_text,
    },
    "at": {
        "atMobiles": at_mobiles,
        "isAtAll": False,
    },
}

req = urllib.request.Request(
    webhook_url,
    data=json.dumps(payload).encode("utf-8"),
    headers={"Content-Type": "application/json; charset=utf-8"},
    method="POST",
)

with urllib.request.urlopen(req, timeout=15) as resp:
    print(resp.read().decode("utf-8"))
EOF
)

echo "📨 钉钉接口返回: $RESPONSE"
if echo "$RESPONSE" | grep -q '"errcode":0'; then
  echo "🎉 打包、上传华为云 OBS 并发送钉钉通知全部完成！"
else
  echo "⚠️ 钉钉通知可能未成功发送，请检查机器人安全设置。" >&2
  exit 1
fi
exit 0
}
