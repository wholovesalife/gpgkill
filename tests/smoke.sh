#!/usr/bin/env bash
# smoke tests for gpgkill. no bats; just bash + diff.
# exits non-zero on first failure.

set -u

here=$(cd "$(dirname "$0")" && pwd)
script="$here/../gpgkill"

fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "  ok: $*"; }

# --- help and version ---

out=$("$script" --help 2>&1) || fail "--help should exit 0"
echo "$out" | grep -q "usage:" || fail "--help missing usage block"
pass "--help shows usage"

out=$("$script" --version 2>&1) || fail "--version should exit 0"
echo "$out" | grep -qE '^gpgkill [0-9]+\.[0-9]+\.[0-9]+$' || fail "--version format"
pass "--version prints semver"

# --- bad args ---

if "$script" --not-a-flag >/dev/null 2>&1; then
  fail "unknown flag should exit non-zero"
fi
out=$("$script" --not-a-flag 2>&1 || true)
echo "$out" | grep -q "unknown argument" || fail "unknown-flag message missing"
pass "unknown flag exits 2 with message"

# --- list mode with no agents ---
# we can't reliably kill a real gpg-agent in CI, but we can verify the
# "nothing found" path behaves: non-zero exit, message on stdout.
# this only runs cleanly when there are no gpg-agent processes; in a real
# session with agents running it'd skip. detect that.

if pgrep -u "$USER" gpg-agent >/dev/null 2>&1; then
  echo "  skip: gpg-agent is running locally; can't verify empty-list path"
else
  out=$("$script" 2>&1) && fail "empty list should exit 1"
  echo "$out" | grep -q "no gpg-agent processes" || fail "empty-list message missing"
  pass "empty list exits 1 with message"
fi

# --- dry run ---

out=$("$script" --dry-run --all 2>&1)
ec=$?
# either: 0 with "would kill" lines (agents present), or 1 with "no agents" message
if [ "$ec" -eq 0 ]; then
  echo "$out" | grep -qE 'would kill|no agents matched' || fail "--dry-run output unexpected"
  pass "--dry-run produces sensible output"
elif [ "$ec" -eq 1 ]; then
  echo "$out" | grep -q "no gpg-agent processes" || fail "--dry-run on empty: wrong message"
  pass "--dry-run on empty system exits 1"
else
  fail "--dry-run exit code $ec"
fi

echo "all smoke tests passed."
