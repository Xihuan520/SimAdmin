#!/usr/bin/env bash
set -u

TEST_ROOT=/home/user/SimAdmin-test-automation-20270102
FRONTEND=/home/user/SimAdmin-mirror-20270101/work/frontend
TS=$(date -u +%Y%m%dT%H%M%SZ)
LOG="$TEST_ROOT/logs/frontend-checks-${TS}.log"
RESULT="$TEST_ROOT/results/frontend-checks-latest.json"
mkdir -p "$TEST_ROOT/logs" "$TEST_ROOT/results" "$TEST_ROOT/pnpm-home" "$TEST_ROOT/pnpm-store"

export PNPM_HOME="$TEST_ROOT/pnpm-home"
export XDG_DATA_HOME="$TEST_ROOT/xdg-data"
export npm_config_cache="$TEST_ROOT/npm-cache"
export NODE_OPTIONS="${NODE_OPTIONS:-} --max-old-space-size=2048"
mkdir -p "$XDG_DATA_HOME" "$npm_config_cache"
export PATH="$PNPM_HOME:$PATH"

cd "$FRONTEND" || exit 2

declare -A RC=( [install]=null [lint]=null [typecheck]=null [build]=null )
status="running"

run_step() {
  local name="$1"; shift
  echo
  echo "===== $name $(date -u +%Y-%m-%dT%H:%M:%SZ) ====="
  "$@"
  local code=$?
  RC["$name"]=$code
  echo "[$name] exit=$code"
  return "$code"
}

{
  echo "[frontend] node=$(node --version 2>&1) npm=$(npm --version 2>&1) pnpm=$(pnpm --version 2>&1)"
  echo "[frontend] dir=$FRONTEND"
  echo "[frontend] commit=$(git -C /home/user/SimAdmin-mirror-20270101/work rev-parse HEAD)"

  run_step install pnpm install --frozen-lockfile
  INSTALL_RC=$?
  if [ "$INSTALL_RC" -eq 0 ]; then
    run_step lint pnpm run lint
    LINT_RC=$?
    run_step typecheck pnpm run type-check
    TYPE_RC=$?
    run_step build pnpm run build:full
    BUILD_RC=$?
  else
    LINT_RC=99; TYPE_RC=99; BUILD_RC=99
  fi

  if [ "$INSTALL_RC" -eq 0 ] && [ "$LINT_RC" -eq 0 ] && [ "$TYPE_RC" -eq 0 ] && [ "$BUILD_RC" -eq 0 ]; then
    status=passed
  else
    status=failed
  fi

  cat > "$RESULT" <<EOF
{
  "status": "$status",
  "log": "$LOG",
  "commit": "$(git -C /home/user/SimAdmin-mirror-20270101/work rev-parse HEAD)",
  "exit_codes": {
    "install": $INSTALL_RC,
    "lint": $LINT_RC,
    "typecheck": $TYPE_RC,
    "build": $BUILD_RC
  }
}
EOF
  echo "[frontend] status=$status result=$RESULT"
} 2>&1 | tee "$LOG"

exit 0
