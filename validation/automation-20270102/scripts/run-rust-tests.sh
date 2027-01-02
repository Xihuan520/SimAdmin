#!/usr/bin/env bash
# 非破坏性 Rust 测试：工具链、缓存和 target 全部放在独立数据盘目录。
set -u

W=/home/user/SimAdmin-mirror-20270101/work
T=/home/user/SimAdmin-test-automation-20270102
TS="$(date -u +%Y%m%dT%H%M%SZ)"
LOG="$T/logs/rust-tests-${TS}.log"
STATUS="$T/results/rust-tests-latest.json"
mkdir -p "$T/logs" "$T/results" "$T/toolchains" "$T/cargo-cache" "$T/target"

export RUSTUP_HOME="$T/toolchains/rustup"
export CARGO_HOME="$T/cargo-cache"
export CARGO_TARGET_DIR="$T/target"
export CARGO_BUILD_JOBS=1
export CARGO_PROFILE_DEV_DEBUG=0
export CARGO_NET_GIT_FETCH_WITH_CLI=true
export PATH="$CARGO_HOME/bin:$PATH"
export RUST_BACKTRACE=1

echo "[$(date -Is)] rust test runner start" | tee "$LOG"
finish() {
  local rc=$?
  python3 - "$STATUS" "$rc" "$TS" "$LOG" <<'PY'
import json, pathlib, sys, datetime
p=pathlib.Path(sys.argv[1]); rc=int(sys.argv[2]); ts=sys.argv[3]; log=sys.argv[4]
p.parent.mkdir(parents=True,exist_ok=True)
p.write_text(json.dumps({
 'status':'passed' if rc==0 else 'failed',
 'exit_code':rc,
 'started_or_ended_at':datetime.datetime.now(datetime.timezone.utc).isoformat(),
 'run_id':ts,
 'log':log,
 'isolation':{'rustup_home':'/home/user/SimAdmin-test-automation-20270102/toolchains/rustup','cargo_home':'/home/user/SimAdmin-test-automation-20270102/cargo-cache','target_dir':'/home/user/SimAdmin-test-automation-20270102/target'}
},ensure_ascii=False,indent=2)+'\n')
PY
  echo "[$(date -Is)] rust test runner exit=$rc log=$LOG" | tee -a "$LOG"
  exit "$rc"
}
trap finish EXIT

if [ ! -x "$CARGO_HOME/bin/rustc" ]; then
  echo "[$(date -Is)] installing minimal Rust toolchain" | tee -a "$LOG"
  curl -fL --retry 3 https://sh.rustup.rs -o "$T/rustup-init.sh"
  sh "$T/rustup-init.sh" -y --profile minimal --default-toolchain stable --no-modify-path 2>&1 | tee -a "$LOG"
fi

rustc --version 2>&1 | tee -a "$LOG"
cargo --version 2>&1 | tee -a "$LOG"
cd "$W"

echo "[$(date -Is)] cargo fmt check (non-fatal to test collection)" | tee -a "$LOG"
if cargo fmt --all -- --check 2>&1 | tee -a "$LOG"; then
  FMT_RC=0
else
  FMT_RC=${PIPESTATUS[0]}
  echo "FMT_EXIT=$FMT_RC" | tee -a "$LOG"
fi

echo "[$(date -Is)] cargo test workspace locked" | tee -a "$LOG"
cargo test --workspace --locked --no-fail-fast --jobs 1 2>&1 | tee -a "$LOG"
TEST_RC=${PIPESTATUS[0]}
echo "TEST_EXIT=$TEST_RC" | tee -a "$LOG"
exit "$TEST_RC"
