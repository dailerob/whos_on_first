#!/usr/bin/env bash
# Rerun everything into rebuilt/ and compare with the saved results.
cd "$(dirname "$0")" && mkdir -p rebuilt || exit 1
fail=0
same() { if cmp -s "$1" "$2"; then echo "SAME     $2"; else echo "DIFFERS  $2"; fail=1; fi; }
python3 whos_on_first_check.py > rebuilt/check_output.txt
same rebuilt/check_output.txt expected/check_output.txt
python3 whos_on_first_check_v1.py > rebuilt/check_v1_output.txt
same rebuilt/check_v1_output.txt expected/check_v1_output.txt
if python3 build_side_by_side.py Whos_on_First.pdf rebuilt; then
  same rebuilt/script_transcript.txt script_transcript.txt
  same rebuilt/Whos_on_First_side_by_side.png Whos_on_First_side_by_side.png
else
  echo "Image step failed: see the requirements in HANDOFF.md"; fail=1
fi
exit $fail
