#!/usr/bin/env bash
# Tests for review-inputs.sh: the waiver hand-over (2026-12-07). gh is a stub on PATH that
# answers from files, so nothing here reaches GitHub.
. "$(dirname "$0")/lib.sh"
ri="$kit_scripts/review-inputs.sh"
head=1111111111111111111111111111111111111111; base=2222222222222222222222222222222222222222
acc=3333333333333333333333333333333333333333
mkdir -p "$T/bin"
cat > "$T/bin/gh" <<'STUB'
#!/usr/bin/env bash
# gh api <path> [flags]: answers by path.
[ "$1" = api ] || exit 1; shift
path=""; for a in "$@"; do case "$a" in repos/*) path=$a ;; esac; done
case "$path" in
  repos/o/r/pulls/5) case "$*" in *.head.sha*) echo "$STUB_HEAD" ;; *) echo "$STUB_BASE" ;; esac ;;
  repos/o/r/compare/*) echo "diff --git a/app/x.py b/app/x.py" ;;
  repos/o/r/pulls/5/commits) echo "[]" ;;
  repos/o/r/issues/7) echo '{"title":"t","body":"b"}' ;;
  repos/o/r/pulls/5/files) echo "app/x.py" ;;
  repos/o/r) echo main ;;
  "repos/o/r/contents/stations.md?ref=main") printf '%s\n' "acceptance-folder: $STUB_FOLDER" ;;
  "repos/o/r/contents/tests/acceptance/red-proof-waiver-7.md?ref=$STUB_ACC")
    if [ -n "$STUB_FAIL" ]; then echo "$STUB_FAIL" >&2; exit 1; fi
    [ -n "$STUB_WAIVER" ] && echo "$STUB_WAIVER" || { echo "gh: Not Found (HTTP 404)" >&2; exit 1; } ;;
  *) exit 1 ;;
esac
STUB
chmod +x "$T/bin/gh"
export PATH="$T/bin:$PATH" STUB_HEAD=$head STUB_BASE=$base STUB_ACC=$acc STUB_FOLDER=tests/acceptance STUB_WAIVER="" STUB_FAIL=""
run() { out=$(bash "$ri" "$@" 2>&1); rc=$?; folder=$(printf '%s\n' "$out" | sed -n 's/^folder: //p'); }

run o/r 5 7; expect_rc 0 $rc "three arguments still work"; expect_has "$out" "head: $head" "prints the head"; expect_has "$out" "waiver: no" "no acceptance head, no waiver"
run o/r 5 7 "$acc"; expect_rc 0 $rc "an acceptance head with no waiver file"; expect_has "$out" "waiver: no" "says no"
[ ! -e "$folder/waiver.md" ] && ok || no "an empty waiver.md was left behind"
STUB_WAIVER="Refactor only." run o/r 5 7 "$acc"; expect_rc 0 $rc "a waiver on the acceptance head"; expect_has "$out" "waiver: yes" "says yes"
[ "$(cat "$folder/waiver.md" 2>/dev/null)" = "Refactor only." ] && ok || no "waiver.md does not hold the Tester's reason"
run o/r 5 7 not-a-sha; expect_rc 2 $rc "a malformed acceptance head stops the script"
STUB_WAIVER="x" STUB_FOLDER='../../etc' run o/r 5 7 "$acc"; expect_rc 2 $rc "an acceptance folder that leaves the repo stops the script"
STUB_FAIL="gh: Bad Gateway (HTTP 502)" run o/r 5 7 "$acc"; expect_rc 2 $rc "a fetch that fails for another reason than a missing file stops the script"
STUB_WAIVER=$(printf 'w%.0s' $(seq 1 3000)) run o/r 5 7 "$acc"; [ "$(wc -c < "$folder/waiver.md")" -le 2000 ] && ok || no "waiver.md is not cut to 2000 bytes"
finish
