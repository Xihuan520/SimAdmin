#!/usr/bin/env bash
set -u

TEST_ROOT=/home/user/SimAdmin-test-automation-20270102
WORK=/home/user/SimAdmin-mirror-20270101/work
BIN="$TEST_ROOT/target/debug/simadmin"
TS=$(date -u +%Y%m%dT%H%M%SZ)
DATA="$TEST_ROOT/runtime/api-smoke-$TS"
LOG="$TEST_ROOT/logs/api-smoke-$TS.log"
RESULT="$TEST_ROOT/results/api-smoke-latest.json"
PORT="${SIMADMIN_SMOKE_PORT:-18080}"
BASE="http://127.0.0.1:${PORT}"
PASSWORD="${SIMADMIN_SMOKE_PASSWORD:-Smoke-$(date +%s)-A1!}"

mkdir -p "$DATA" "$TEST_ROOT/logs" "$TEST_ROOT/results"
cat > "$DATA/config.json" <<'JSON'
{
  "security": {
    "password_protection_enabled": true
  }
}
JSON

WWW_LINK="$(dirname "$BIN")/www"
if [ -f "$WORK/frontend/dist/index.html" ]; then
  ln -sfn "$WORK/frontend/dist" "$WWW_LINK"
fi

extract_json_field() {
  local file="$1" field="$2"
  python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); cur=d
for part in sys.argv[2].split("."):
    if isinstance(cur, dict): cur=cur.get(part)
    else: raise SystemExit(1)
print("" if cur is None else str(cur).lower() if isinstance(cur,bool) else cur)' "$file" "$field"
}

request() {
  local name="$1" method="$2" path="$3" body="${4:-}" cookie="${5:-}"
  local code_file="$DATA/${name}.code" body_file="$DATA/${name}.json"
  local args=(--silent --show-error --max-time 10 -X "$method" -o "$body_file" -w '%{http_code}')
  if [ -n "$body" ]; then
    args+=(-H 'Content-Type: application/json' --data "$body")
  fi
  if [ -n "$cookie" ]; then
    args+=(-b "$cookie" -c "$cookie")
  fi
  local code
  code=$(curl "${args[@]}" "$BASE$path" || true)
  echo "$code" > "$code_file"
  echo "[$name] $method $path -> $code"
  if [ -f "$body_file" ]; then
    python3 -m json.tool "$body_file" >/dev/null 2>&1 && sed -n '1,40p' "$body_file" || head -c 500 "$body_file"
  fi
  echo
  printf '%s' "$code"
}

assert_code() {
  local name="$1" expected="$2" actual
  actual=$(cat "$DATA/${name}.code")
  if [ "$actual" != "$expected" ]; then
    echo "ASSERT_FAIL $name expected=$expected actual=$actual" >&2
    return 1
  fi
}

assert_field() {
  local file="$1" field="$2" expected="$3" actual
  actual=$(extract_json_field "$file" "$field")
  if [ "$actual" != "$expected" ]; then
    echo "ASSERT_FAIL $file $field expected=$expected actual=$actual" >&2
    return 1
  fi
}

PID=""
DBUS_PID=""
cleanup() {
  if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then
    kill -TERM "$PID" 2>/dev/null || true
    for _ in $(seq 1 20); do kill -0 "$PID" 2>/dev/null || break; sleep 0.2; done
    kill -KILL "$PID" 2>/dev/null || true
  fi
  if [ -n "$DBUS_PID" ] && kill -0 "$DBUS_PID" 2>/dev/null; then
    kill -TERM "$DBUS_PID" 2>/dev/null || true
    sleep 0.3
    kill -KILL "$DBUS_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT

{
  echo "[api-smoke] $(date -u +%Y-%m-%dT%H:%M:%SZ) data=$DATA binary=$BIN"
  [ -x "$BIN" ] || { echo "missing binary: $BIN"; exit 2; }

  cat > "$DATA/dbus.conf" <<DBUS_EOF
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-BUS Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>system</type>
  <listen>unix:path=$DATA/system-bus.sock</listen>
  <auth>EXTERNAL</auth>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
</busconfig>
DBUS_EOF
  dbus-daemon --config-file="$DATA/dbus.conf" --nofork --print-address \
    > "$DATA/dbus.address" 2> "$DATA/dbus.err" &
  DBUS_PID=$!
  for _ in $(seq 1 40); do
    [ -S "$DATA/system-bus.sock" ] && break
    kill -0 "$DBUS_PID" 2>/dev/null || { echo "dbus failed"; cat "$DATA/dbus.err"; exit 5; }
    sleep 0.1
  done
  DBUS_ADDRESS="$(tail -n 1 "$DATA/dbus.address")"
  [ -n "$DBUS_ADDRESS" ] || { echo "missing dbus address"; cat "$DATA/dbus.err"; exit 5; }
  echo "[api-smoke] dbus=$DBUS_ADDRESS"

  SIMADMIN_DATA_DIR="$DATA" \
  DBUS_SYSTEM_BUS_ADDRESS="$DBUS_ADDRESS" \
  RUST_LOG="${RUST_LOG:-info}" \
  "$BIN" --host 127.0.0.1 --port "$PORT" > "$DATA/server.log" 2>&1 &
  PID=$!

  ready=0
  for i in $(seq 1 60); do
    if curl --silent --fail --max-time 2 "$BASE/api/health" >/dev/null 2>&1; then ready=1; break; fi
    if ! kill -0 "$PID" 2>/dev/null; then echo "server exited early"; tail -100 "$DATA/server.log"; exit 3; fi
    sleep 0.5
  done
  [ "$ready" = 1 ] || { echo "server not ready"; tail -100 "$DATA/server.log"; exit 4; }

  failures=0
  request health GET /api/health >/dev/null || failures=$((failures+1))
  assert_code health 200 || failures=$((failures+1))

  request frontend_index GET / >/dev/null || failures=$((failures+1))
  assert_code frontend_index 200 || failures=$((failures+1))
  if ! grep -q '<div id="root">' "$DATA/frontend_index.json"; then
    echo "ASSERT_FAIL frontend root element missing" >&2
    failures=$((failures+1))
  fi
  JS_ASSET=$(python3 -c 'import re,sys; html=open(sys.argv[1],encoding="utf-8").read(); m=re.search(r"(?:src|href)=\"(/assets/[^\"]+\.js)\"",html); print(m.group(1) if m else "")' "$DATA/frontend_index.json")
  if [ -n "$JS_ASSET" ]; then
    request frontend_asset GET "$JS_ASSET" >/dev/null || failures=$((failures+1))
    assert_code frontend_asset 200 || failures=$((failures+1))
  else
    echo "ASSERT_FAIL frontend JavaScript asset not found" >&2
    failures=$((failures+1))
  fi

  request auth_initial GET /api/auth/status >/dev/null || failures=$((failures+1))
  assert_code auth_initial 200 || failures=$((failures+1))
  assert_field "$DATA/auth_initial.json" data.configured false || failures=$((failures+1))
  assert_field "$DATA/auth_initial.json" data.settings.password_protection_enabled true || failures=$((failures+1))

  request protected_before_setup GET /api/notifications/config >/dev/null || failures=$((failures+1))
  assert_code protected_before_setup 401 || failures=$((failures+1))

  COOKIE="$DATA/cookies.txt"
  request setup POST /api/auth/setup "{\"password\":\"$PASSWORD\"}" "$COOKIE" >/dev/null || failures=$((failures+1))
  assert_code setup 200 || failures=$((failures+1))
  [ -s "$COOKIE" ] || { echo "ASSERT_FAIL setup cookie missing"; failures=$((failures+1)); }

  request auth_after_setup GET /api/auth/status "" "$COOKIE" >/dev/null || failures=$((failures+1))
  assert_code auth_after_setup 200 || failures=$((failures+1))
  assert_field "$DATA/auth_after_setup.json" data.configured true || failures=$((failures+1))
  assert_field "$DATA/auth_after_setup.json" data.authenticated true || failures=$((failures+1))

  request notification_config GET /api/notifications/config "" "$COOKIE" >/dev/null || failures=$((failures+1))
  assert_code notification_config 200 || failures=$((failures+1))

  request network_interfaces GET /api/network/interfaces "" "$COOKIE" >/dev/null || failures=$((failures+1))
  assert_code network_interfaces 200 || failures=$((failures+1))

  request wrong_login POST /api/auth/login "{\"password\":\"wrong-password\"}" >/dev/null || failures=$((failures+1))
  assert_code wrong_login 401 || failures=$((failures+1))

  request correct_login POST /api/auth/login "{\"password\":\"$PASSWORD\"}" "$DATA/login-cookies.txt" >/dev/null || failures=$((failures+1))
  assert_code correct_login 200 || failures=$((failures+1))
  [ -s "$DATA/login-cookies.txt" ] || { echo "ASSERT_FAIL login cookie missing"; failures=$((failures+1)); }

  status=passed
  [ "$failures" -eq 0 ] || status=failed
  cat > "$RESULT" <<EOF
{
  "status":"$status",
  "failures":$failures,
  "base_url":"$BASE",
  "data_dir":"$DATA",
  "log":"$LOG",
  "server_log":"$DATA/server.log",
  "checked":["health","frontend_index","frontend_javascript_asset","auth_status","setup_401_before_setup","setup_cookie","authenticated_status","notification_config","network_interfaces","wrong_login_401","correct_login_cookie"]
}
EOF
  echo "[api-smoke] status=$status failures=$failures result=$RESULT"
  exit "$failures"
} 2>&1 | tee "$LOG"
