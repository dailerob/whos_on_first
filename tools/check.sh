#!/usr/bin/env bash
# Check every formalization whose toolchain is installed. Exit status is non-zero
# if any check that ran failed; a missing toolchain is reported and skipped.
#
# Overrides: COQC=/path/to/coqc, BEND=/path/to/bend, RATTLE_REPO=~/rattle
cd "$(dirname "$0")/.." || exit 1
root=$(pwd)
fail=0
pass() { printf 'PASS  %s\n' "$1"; }
bad()  { printf 'FAIL  %s\n' "$1"; fail=1; }
skip() { printf 'SKIP  %s (%s)\n' "$1" "$2"; }

# Lean
[ -d "$HOME/.elan/bin" ] && PATH="$HOME/.elan/bin:$PATH"
if command -v lake >/dev/null; then
  if (cd lean && lake build >/dev/null 2>&1); then pass "Lean"; else bad "Lean"; (cd lean && lake build | tail -20); fi
else skip "Lean" "no lake: install elan"; fi

# Rocq
COQC=${COQC:-$(command -v coqc || ls /c/Rocq-Platform*/bin/coqc.exe 2>/dev/null | head -1)}
if [ -n "$COQC" ]; then
  out=$(cd rocq && "$COQC" -Q . WhosOnFirst WhosOnFirst.v 2>&1)
  if [ $? -eq 0 ] && [ "$(grep -c 'Closed under the global context' <<<"$out")" -eq 3 ]; then
    pass "Rocq (no axioms)"
  else bad "Rocq"; echo "$out" | tail -20; fi
else skip "Rocq" "no coqc"; fi

# Bend
BEND=${BEND:-$(command -v bend)}
if [ -f bend/PROOF.bend ] && [ -n "$BEND" ]; then
  out=$(cd bend && "$BEND" PROOF.bend --verdict 2>&1)
  if grep -q 'ALL PROOFS CHECK' <<<"$out"; then pass "Bend (--verdict)"; else bad "Bend"; echo "$out" | tail -20; fi
elif [ ! -f bend/PROOF.bend ]; then skip "Bend" "bend/PROOF.bend not written yet"
else skip "Bend" "no bend"; fi

# Rattle
RATTLE_REPO=${RATTLE_REPO:-$HOME/rattle}
if [ ! -f rattle/BUILD.bazel ] && [ ! -f rattle/MODULE.bazel ]; then skip "Rattle" "rattle/ not written yet"
elif [ ! -x "$RATTLE_REPO/rattle/build/rattle" ]; then skip "Rattle" "no compiler at $RATTLE_REPO/rattle/build/rattle"
elif [ -x rattle/check.sh ]; then
  if rattle/check.sh; then pass "Rattle"; else bad "Rattle"; fi
else skip "Rattle" "rattle/check.sh not written yet"; fi

exit $fail
