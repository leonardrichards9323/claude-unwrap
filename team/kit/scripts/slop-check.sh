#!/usr/bin/env bash
# Slop check for prose: the deterministic half of the slop gate (standards/GATES.md).
# Synced from the Home Repo team/kit. Do not edit here.
#
# Greps Markdown, text and HTML files for the written tells of generative AI output.
# Only bash and grep; no network, no model. The same patterns are meant for a Vale style
# later (Vale uses RE2, which accepts all of them). Rules at level "error" fail the check;
# "warning" rules are printed and do not fail, because they also hit honest writing.
#
# Usage: slop-check.sh [--warnings] [--all] [path...]
#   path...     files or folders to check. Default: Markdown, txt and html files changed
#               against the default branch (origin/HEAD, else main), plus untracked ones.
#   --all       every tracked .md, .txt, .html file in the repo.
#   --warnings  also print warning-level hits (never fail on them).
# Exit 0 clean, 1 at least one error-level hit, 2 usage.
# Skipped: fenced code blocks are NOT skipped (keep it simple); docs/audits/, mods/vendor/,
# skills/vendor/, node_modules/ and anything under a folder named vendor are skipped. A line
# that contains the marker "slop-ok" is ignored (for a list of banned words, say).
set -u
export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C

mode=changed; show_warn=0; paths=()
while [ $# -gt 0 ]; do
  case "$1" in
    --all) mode=all ;;
    --warnings) show_warn=1 ;;
    -h|--help) sed -n '2,20p' "$0"; exit 2 ;;
    *) paths+=("$1"); mode=given ;;
  esac
  shift
done

# name<TAB>level<TAB>regex. Case-insensitive ERE. Keep each regex under 200 characters.
rules='dash	error	\xe2\x80\x94|\xe2\x80\x93
sycophant-opener	error	^(great|excellent|fantastic|wonderful|good) (question|point|idea|catch)|^(certainly|absolutely|of course|sure thing)[!,.]
stock-vocabulary	error	\b(delv(e|es|ed|ing)|tapestry|multifaceted|pivotal|myriad|realm of|seamless(ly)?|holistic|elevate your)\b
throat-clearing	error	\b(it(.s| is) (important|worth|crucial|essential) to (note|remember|mention|understand)|it should be noted|needless to say)\b
filler-summary	error	^(in (summary|conclusion)|to sum up|to summari[sz]e|overall|ultimately|in essence)[,:]
scene-setting	error	\b(in today.s (fast-paced|digital|ever-changing|competitive)|ever-evolving|rapidly evolving|ever-changing landscape|in the (world|realm) of)\b
chat-leftovers	error	\b(i hope this helps|let me know if|feel free to|as an ai\b|happy to help|here is (a|the) (revised|updated))\b
emoji	error	\xe2\x9c\x85|\xe2\x9d\x8c|\xf0\x9f\x9a\x80|\xe2\x9c\xa8|\xf0\x9f\x92\xa1|\xf0\x9f\x8e\xaf|\xf0\x9f\x94\xa5|\xf0\x9f\x93\x8c|\xe2\x9a\xa1|\xf0\x9f\x8c\x9f|\xf0\x9f\x92\xaa|\xf0\x9f\x91\x89
not-x-but-y	warning	\b(isn.t|is not|not just|not only|not merely|wasn.t)\b[^.!?]{1,60}[,;] ?(it.s|it is|but|this is)\b
puffery	warning	\b(game-?changer|cutting-edge|world-class|best-in-class|state-of-the-art|groundbreaking|revolutionary|transformative|next-level|unlock(s|ed|ing)? (the )?(power|potential))\b
setup-phrase	warning	\b(here.s the (thing|catch|kicker)|the (truth|reality) is|let.s (dive|unpack|break (it|this) down)|let me (be clear|explain))\b
generic-heading	warning	^#{1,6} (introduction|overview|conclusion|summary|key (takeaways|points)|final thoughts|getting started|why it matters)[[:space:]]*$
copula-dodging	warning	\b(serves as|stands as|acts as|is a testament to|plays an? (crucial|vital|key|pivotal|important) role)\b
whether-you	warning	\bwhether you(.re| are) [^.,]{1,50} or [^.,]{1,50}[,.]'

skip_rx='(^|/)(docs/audits|mods/vendor|skills/vendor|node_modules|vendor)/'
text_rx='\.(md|markdown|txt|html|htm)$'

list_files() {
  case "$mode" in
    all) git ls-files 2>/dev/null ;;
    changed)
      local base
      base=$(git rev-parse --abbrev-ref origin/HEAD 2>/dev/null) || base=""
      [ -n "$base" ] && git rev-parse -q --verify "$base" >/dev/null 2>&1 || base=main
      git rev-parse -q --verify "$base" >/dev/null 2>&1 || base=""
      if [ -n "$base" ]; then
        git diff --name-only --diff-filter=ACMR "$(git merge-base "$base" HEAD 2>/dev/null || echo HEAD)" -- 2>/dev/null
        git diff --name-only --diff-filter=ACMR -- 2>/dev/null
        git diff --name-only --cached --diff-filter=ACMR -- 2>/dev/null
      else
        git ls-files 2>/dev/null
      fi
      git ls-files --others --exclude-standard 2>/dev/null ;;
    given)
      local p
      for p in "${paths[@]}"; do
        if [ -d "$p" ]; then find "$p" -type f 2>/dev/null; elif [ -f "$p" ]; then printf '%s\n' "$p"; fi
      done ;;
  esac | grep -E "$text_rx" | grep -Ev "$skip_rx" | sort -u
}

errors=0; warnings=0; checked=0
while IFS= read -r f; do
  [ -f "$f" ] || continue
  checked=$((checked + 1))
  while IFS=$'\t' read -r name level rx; do
    [ -n "$name" ] || continue
    [ "$level" = error ] || [ $show_warn -eq 1 ] || continue
    case "$name" in dash|emoji) rx=$(printf '%b' "$rx") ;; esac   # only these two carry byte escapes
    hits=$(grep -n -i -E -e "$rx" -- "$f" 2>/dev/null | grep -v 'slop-ok' | head -n 5)
    [ -n "$hits" ] || continue
    if [ "$level" = error ]; then errors=$((errors + 1)); else warnings=$((warnings + 1)); fi
    printf '%s [%s] %s\n' "$f" "$level" "$name"
    printf '%s\n' "$hits" | cut -c1-160 | sed 's/^/    /'
  done <<<"$rules"
done < <(list_files)

echo "slop-check: $checked file(s), $errors error rule hit(s), $warnings warning rule hit(s)"
[ $errors -eq 0 ] && exit 0 || exit 1
