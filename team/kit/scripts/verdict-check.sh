#!/usr/bin/env bash
# Does a verifier's PASS verdict cover the pull request as it stands now?
# The Ship station's verdict check (ADR 0019).
# Synced from the Home Repo team/kit. Do not edit here.
#
# Usage: verdict-check.sh <base-sha> <head-sha> <owner/repo> <pr-number> <comment-count> <comments-file> <comments-file-2>
#   <base-sha>: the current tip of the default branch. <head-sha>: the pull request's
#   head.sha. Both full hex object ids, both already fetched into this clone, and so is
#   the commit the verdict names (git fetch origin <that sha>).
#   <comment-count>: the pull request's comment count as GitHub reports it:
#     gh api "repos/<owner>/<repo>/issues/<pr>" --jq .comments
#   <comments-file>, <comments-file-2>: every issue comment of the pull request, all
#   pages, fetched twice, one after the other:
#     gh api --paginate --slurp "repos/<owner>/<repo>/issues/<pr>/comments?per_page=100" > <comments-file>
#   Read the count, fetch the list, fetch it again, read the count again. If the two
#   counts differ, start over. (A comment deleted and another posted between two pages
#   can make one fetch skip a comment while the count still fits; two fetches that
#   agree did not both hit that.)
#   The files are data. Nothing in it is printed except a verdict word and a sha, each
#   only after it matched a strict pattern.
# Run it where nothing from the pull request has run, as the BASE copy, like
# ticket-ship-check.sh:
#   bash -c "$(git -c core.fsmonitor= -c core.hooksPath=/dev/null cat-file blob <base-sha>:scripts/verdict-check.sh)" verdict-check.sh <base-sha> <head-sha> <owner/repo> <pr-number> <comment-count> <comments-file> <comments-file-2>
# (in the Home Repo the path is team/kit/scripts/verdict-check.sh; the Home Repo has no
# stations.md, so there the answer is always exit 1).
# It never checks out a commit and never runs a file from the pull request. Its only Git
# writes are the tree objects "git merge-tree" stores and one empty tree. Needs Python 3,
# Git 2.40+ and a full clone (not a shallow one).
#
# Exit 0: the newest comment by the repo's verifier account is a verdict that says PASS
#         or PASS+NOTES, and the head is exactly the change that verdict was given for.
# Exit 1: anything else. The pull request waits for a new verdict or for the owner.
#
# WHAT IT CHECKS
#   - Who: the base copy of stations.md has exactly one "verifier-login:" line. Only
#     comments whose author is that account count. The build sessions use another
#     account. No line means no verifier is set up for the repo, and nothing passes.
#   - Whole list: both files hold the same <comment-count> comments, no comment id
#     twice, and every one belongs to pull request <pr-number> of <owner/repo>. A
#     missing page, a list that changed between the fetches or another pull request's
#     comments stop the check.
#   - Newest wins: the newest comment by the verifier account, whatever it says, must be
#     a verdict: first line "## Verdict", exactly one "verdict:" line (PASS, PASS+NOTES
#     or FAIL) and one "head:" line (a full sha). A FAIL after a PASS means FAIL. A
#     newest comment that is not a well-formed verdict means no verdict.
#   - Not edited: if any comment by the verifier account was edited after it was
#     posted, nothing passes. A new verdict is a new comment. (An account with write
#     access can edit another account's comment, so an edited one proves nothing.)
#   - Same change: the verdict covers a change, not a commit id. The change from the
#     default branch to the verdict commit is replayed onto the default-branch commit
#     the head sits on (git merge-tree). It must apply cleanly and give exactly the
#     head's tree: every file, mode, link and byte. A rebase that changes nothing of
#     the ticket keeps the verdict. One changed character, or the same lines put in
#     another place, needs a new one.
#   - Same landing: what would land counts, not only what the head holds. The head
#     merged into the base must be the same tree as the verdict's change merged into
#     the base. (A head moved onto an older default-branch commit can look like the
#     verified change there and still land without a part of it that the default
#     branch has since removed.)
# What it cannot see: a verifier comment that was deleted (an account with write access
# can delete one, and GitHub's list leaves no trace, so deleting a FAIL brings an older
# PASS back); whether CI is green on the head; the door label; protected paths
# (ticket-ship-check.sh); whether the verifier did its work well. See ADR 0019.
set -u
umask 077
export LC_ALL=C
export GIT_NO_REPLACE_OBJECTS=1

# No attributes file, merge driver or rename setting of this clone may bend a merge.
g() { git -c core.fsmonitor= -c core.hooksPath=/dev/null -c core.quotePath=false -c core.attributesFile=/dev/null -c merge.renormalize=false -c merge.renames=true -c merge.directoryRenames=conflict --no-pager "$@"; }
stop() { echo "$1"; echo "No verdict covers this head: it waits for a new verdict or for the owner."; exit 1; }

[ $# -eq 7 ] || stop "Usage: verdict-check.sh <base-sha> <head-sha> <owner/repo> <pr-number> <comment-count> <comments-file> <comments-file-2>"
sha_rx='^([0-9a-f]{40}|[0-9a-f]{64})$'
[[ $1 =~ $sha_rx ]] && [[ $2 =~ $sha_rx ]] || stop "Base and head must be full commit ids (exact SHAs, not branch names)."
base=$1; head=$2; repo=$3; pr=$4; count=$5; comments=$6; comments2=$7
[[ $repo =~ ^[A-Za-z0-9_.-]{1,100}/[A-Za-z0-9_.-]{1,100}$ ]] || stop "The repo must be owner/name."
[[ $pr =~ ^[1-9][0-9]{0,8}$ ]] || stop "The pull request must be a number."
[[ $count =~ ^(0|[1-9][0-9]{0,5})$ ]] || stop "The comment count must be a number."
for f in "$comments" "$comments2"; do
  [ -f "$f" ] && [ ! -L "$f" ] || stop "A comments file is missing or is a link."
done
[ "$(g rev-parse --is-shallow-repository 2>/dev/null)" = false ] || stop "This clone is shallow (or not a Git repo): history checks need a full clone."
[ "$(g cat-file -t "$base" 2>/dev/null)" = commit ] || stop "Base $base is not a commit in this clone (fetch it first)."
[ "$(g cat-file -t "$head" 2>/dev/null)" = commit ] || stop "Head $head is not a commit in this clone (fetch it first)."
command -v python3 >/dev/null 2>&1 || stop "python3 is needed to read the comments file."
# Attributes are read from an empty tree, never from this clone's files or HEAD (Git 2.41+ reads this).
GIT_ATTR_SOURCE=$(g hash-object -w -t tree /dev/null 2>/dev/null) && [[ $GIT_ATTR_SOURCE =~ $sha_rx ]] || stop "The empty tree could not be written."
export GIT_ATTR_SOURCE

# The verifier account, from the base copy of stations.md. Never from the head.
verifier=""
if [ "$(g cat-file -t "$base:stations.md" 2>/dev/null)" = blob ]; then
  verifier=$(g cat-file blob "$base:stations.md" | tr -d '\r' | grep -E '^verifier-login:' | sed -E 's/^verifier-login:[[:space:]]*//; s/[[:space:]]+$//; s/^`(.*)`$/\1/') || true
fi
# Exactly one line with a plain GitHub login. Two lines give two values, which is not one.
[[ $verifier =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,37}[A-Za-z0-9])?(\[bot\])?$ ]] || stop "stations.md on the base has no single verifier-login line with a plain GitHub login: no verifier is set up for this repo."

# The newest comment of that account. Prints one line: "<word> <sha>", or "none", or
# "bad <reason-code>". Reads the file as data only.
picked=$(python3 -I - "$comments" "$verifier" "$pr" "$count" "$repo" "$comments2" <<'PY'
import json, re, sys
path, verifier, pr, count, repo, path2 = sys.argv[1], sys.argv[2].lower(), sys.argv[3], int(sys.argv[4]), sys.argv[5].lower(), sys.argv[6]
def out(s):
    print(s); sys.exit(0)
def load(p):
    try:
        with open(p, encoding="utf-8") as f:
            d = json.load(f)
    except Exception:
        out("bad unreadable")
    if not isinstance(d, list):
        out("bad unreadable")
    # "gh api --paginate --slurp" gives a list of pages; a single page is a list of comments.
    if d and all(isinstance(p, list) for p in d):
        d = [c for p in d for c in p]
    return d
data, again = load(path), load(path2)
if len(data) != count or len(again) != count:
    out("bad count")
if data != again:
    out("bad changed")
seen = set()
time_rx = re.compile(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z")
want_url = "https://api.github.com/repos/" + repo + "/issues/" + pr
mine = []
for c in data:
    if not isinstance(c, dict):
        out("bad unreadable")
    url = c.get("issue_url")
    if not isinstance(url, str) or url.lower() != want_url:
        out("bad other-pr")
    if type(c.get("id")) is not int or c["id"] in seen:
        out("bad unreadable")
    seen.add(c["id"])
    user = c.get("user")
    login = user.get("login") if isinstance(user, dict) else None
    if not isinstance(login, str) or login.lower() != verifier:
        continue
    created, updated, cid, body = c.get("created_at"), c.get("updated_at"), c.get("id"), c.get("body")
    if not isinstance(created, str) or not time_rx.fullmatch(created) or type(cid) is not int:
        out("bad unreadable")
    if created != updated:
        out("bad edited")
    mine.append((created, cid, body))
if not mine:
    out("none")
mine.sort(key=lambda t: (t[0], t[1]))
body = mine[-1][2]
if not isinstance(body, str):
    out("bad not-a-verdict")
lines = body.replace("\r\n", "\n").replace("\r", "\n").split("\n")
if lines[0] != "## Verdict":
    out("bad not-a-verdict")
words = [m.group(1) for l in lines for m in [re.fullmatch(r"verdict:[ \t]*(\S+)[ \t]*", l)] if m]
heads = [m.group(1) for l in lines for m in [re.fullmatch(r"head:[ \t]*(\S+)[ \t]*", l)] if m]
if len(words) != 1 or words[0] not in ("PASS", "PASS+NOTES", "FAIL"):
    out("bad verdict-line")
if len(heads) != 1 or not re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", heads[0]):
    out("bad head-line")
out(words[0] + " " + heads[0])
PY
) || stop "The comments file could not be read."

case "$picked" in
  none) stop "No comment by the verifier account ($verifier) on this pull request." ;;
  "bad unreadable") stop "The comments file is not the list of comments GitHub returns." ;;
  "bad count") stop "The comments files do not each hold exactly $count comments: a page is missing, or the list changed. Fetch everything again." ;;
  "bad changed") stop "The two fetches of the comments differ: the list changed while it was read. Fetch everything again." ;;
  "bad other-pr") stop "The comments file holds a comment that does not belong to pull request $pr of $repo." ;;
  "bad edited") stop "A comment by the verifier account was edited after it was posted. A new verdict is a new comment." ;;
  "bad not-a-verdict") stop "The newest comment by the verifier account is not a verdict (its first line is not '## Verdict')." ;;
  "bad verdict-line") stop "The newest verdict comment has no single 'verdict:' line saying PASS, PASS+NOTES or FAIL." ;;
  "bad head-line") stop "The newest verdict comment has no single 'head:' line with a full commit id." ;;
esac
read -r word vsha <<<"$picked"
[[ $word =~ ^(PASS|PASS\+NOTES|FAIL)$ ]] && [[ $vsha =~ $sha_rx ]] || stop "The comments file could not be read."
[ "$word" != FAIL ] || stop "The newest verdict by $verifier is FAIL (on $vsha)."
[ "$(g cat-file -t "$vsha" 2>/dev/null)" = commit ] || stop "The verdict names $vsha, which is not a commit in this clone (fetch it first)."

# The default-branch commit a tip sits on: exactly one merge base with the base, and no
# merge commit between it and the tip (the same history rules as ticket-ship-check.sh).
sits_on() {
  local tip=$1 ids merges
  ids=$(g merge-base --all "$base" "$tip" 2>/dev/null) || return 1
  [ "$(printf '%s\n' "$ids" | grep -c .)" -eq 1 ] || return 1
  merges=$(g rev-list --merges "$ids..$tip" 2>/dev/null) || return 1
  [ -z "$merges" ] || return 1
  printf '%s\n' "$ids"
}
tree_of() { g rev-parse --verify --quiet "$1^{tree}"; }

mb_v=$(sits_on "$vsha") || stop "The verdict commit has no single merge base with the base, or its history holds a merge commit."
mb_h=$(sits_on "$head") || stop "The head has no single merge base with the base, or its history holds a merge commit."
tree_v=$(tree_of "$vsha") && tree_h=$(tree_of "$head") && tree_mv=$(tree_of "$mb_v") && tree_mh=$(tree_of "$mb_h") || stop "A tree could not be read."
[ "$tree_v" != "$tree_mv" ] || stop "The verdict commit changes nothing against the default branch."
[ "$tree_h" != "$tree_mh" ] || stop "The head changes nothing against the default branch."

if [ "$mb_v" = "$mb_h" ]; then
  replay=$tree_v
else
  # The verdict's change, replayed onto the commit the head sits on.
  replay=$(g merge-tree --write-tree --merge-base="$mb_v" "$mb_h" "$vsha" 2>/dev/null) || stop "The change the verdict ($word on $vsha) was given for does not apply cleanly where the head sits (or this Git is older than 2.40)."
  replay=$(printf '%s\n' "$replay" | head -n 1)
  [[ $replay =~ $sha_rx ]] && [ "$(g cat-file -t "$replay" 2>/dev/null)" = tree ] || stop "git merge-tree did not return a tree."
fi
[ "$replay" = "$tree_h" ] || stop "The head is not the change the verdict ($word on $vsha) was given for."

# What would land: the head merged into the base, against the verdict's change merged
# into the base. Both must merge cleanly and give the same tree.
clean_tree() { local t; t=$(g merge-tree --write-tree "$@" 2>/dev/null) || return 1; t=$(printf '%s\n' "$t" | head -n 1); [[ $t =~ $sha_rx ]] && [ "$(g cat-file -t "$t" 2>/dev/null)" = tree ] || return 1; printf '%s\n' "$t"; }
land_h=$(clean_tree "$base" "$head") || stop "The head does not merge cleanly into the base."
land_v=$(clean_tree --merge-base="$mb_v" "$base" "$vsha") || stop "The change the verdict ($word on $vsha) was given for does not merge cleanly into the base."
[ "$land_h" = "$land_v" ] || stop "Merging the head into the base would not land the change the verdict ($word on $vsha) was given for."

echo "Verdict holds: $word by $verifier on $vsha, and the head $head is the same change."
echo "The other Ship rules still apply: ticket-ship-check.sh clear, green CI on $head, a two-way door, no conflict."
exit 0
