#!/bin/bash

# That's a Wrap: squash-merge a pull request with a short commit message.
#
# The commit subject is the PR title followed by the PR number. The commit
# body is the opening of the PR description: everything before the first
# Markdown heading, with HTML comments removed. Put review details such as
# testing notes under headings so they stay out of the git history:
#
#   Why the change was made and what it does.
#
#   ## Testing
#   Stays on the pull request only.
#
# Shows the message and asks for confirmation before merging, unless -y is
# given. Refuses to merge if the PR is not open, is a draft or has conflicts, if
# the opening of the description is empty, or if commits are pushed after the
# preview.
# Needs gh and jq.
#
# Usage: thats-a-wrap.sh [-n] [-y] [<number> | <url> | <branch>]
#   With no argument, uses the pull request for the current branch.
#   -n, --dry-run  Print the commit message and exit. Takes priority over -y.
#   -y, --yes      Merge without asking for confirmation.

set -euo pipefail

dry_run=0
assume_yes=0
target=()

while [[ $# -gt 0 ]]; do
    case "$1" in
        -n|--dry-run)
            dry_run=1
            shift
            ;;
        -y|--yes)
            assume_yes=1
            shift
            ;;
        -h|--help)
            sed -n '3,/^$/{/^$/!p}' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        -*)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
        *)
            [[ ${#target[@]} -eq 0 ]] || { echo "Only one pull request can be given" >&2; exit 1; }
            target=("$1")
            shift
            ;;
    esac
done

for cmd in gh jq; do
    command -v "$cmd" >/dev/null || { echo "$cmd is required" >&2; exit 1; }
done

# opening_section: print stdin up to the first Markdown heading, without HTML
# comments or surrounding blank lines. Lines inside code fences are kept as is.
opening_section() {
    awk '
        { sub(/\r$/, "") }

        !comment && /^ ? ? ?(```|~~~)/ { fence = !fence; emit($0); next }
        fence { emit($0); next }

        {
            line = $0
            kept = ""
            removed = 0
            while (line != "") {
                if (comment) {
                    removed = 1
                    end = index(line, "-->")
                    if (!end) break
                    line = substr(line, end + 3)
                    comment = 0
                } else {
                    start = index(line, "<!--")
                    if (!start) { kept = kept line; break }
                    kept = kept substr(line, 1, start - 1)
                    line = substr(line, start + 4)
                    comment = 1
                    removed = 1
                }
            }
            # Drop lines that held nothing but a comment
            if ((removed || comment) && kept ~ /^[ \t]*$/) next
            if (kept ~ /^ ? ? ?##?#?#?#?#?([ \t]|$)/) exit
            emit(kept)
        }

        # Hold back blank lines until more text follows
        function emit(text) {
            if (text ~ /^[ \t]*$/) {
                if (started) blanks++
                return
            }
            for (; blanks > 0; blanks--) print ""
            started = 1
            print text
        }
    '
}

fetch_pr() {
    gh pr view ${target[@]+"${target[@]}"} \
        --json number,title,body,url,state,isDraft,mergeable,baseRefName,headRefOid
}

pr=$(fetch_pr)

# GitHub works out mergeability in the background, so give it a few seconds
for _ in 1 2 3 4 5; do
    jq -e '.state == "OPEN" and .mergeable == "UNKNOWN"' <<< "$pr" >/dev/null || break
    sleep 2
    pr=$(fetch_pr)
done

number=$(jq -r .number <<< "$pr")
url=$(jq -r .url <<< "$pr")
base=$(jq -r .baseRefName <<< "$pr")
head=$(jq -r .headRefOid <<< "$pr")
subject="$(jq -r .title <<< "$pr") (#$number)"
body=$(jq -r '.body // ""' <<< "$pr" | opening_section)

if [[ -z "$body" ]]; then
    echo "No commit message: the description of $url is empty before its first heading." >&2
    echo "Add a short summary at the top of the description and run this again." >&2
    exit 1
fi

printf '%s\n\n----------\n%s\n\n%s\n----------\n\n' "$url" "$subject" "$body"

state=$(jq -r .state <<< "$pr")
problem=""
if [[ "$state" != "OPEN" ]]; then
    problem="the pull request is ${state,,}"
elif [[ "$(jq -r .isDraft <<< "$pr")" == "true" ]]; then
    problem="the pull request is a draft"
elif [[ "$(jq -r .mergeable <<< "$pr")" == "CONFLICTING" ]]; then
    problem="the pull request has conflicts with $base"
fi

if [[ $dry_run -eq 1 ]]; then
    [[ -z "$problem" ]] || echo "Note: this would not merge because $problem." >&2
    exit 0
fi

[[ -z "$problem" ]] || { echo "Not merging: $problem." >&2; exit 1; }

if [[ $assume_yes -eq 0 ]]; then
    reply=""
    read -r -p "Squash-merge #$number into $base? [y/N] " reply || true
    if [[ ! "$reply" =~ ^[Yy]([Ee][Ss])?$ ]]; then
        echo "Not merged."
        exit 1
    fi
fi

printf '%s\n' "$body" | gh pr merge "$url" --squash \
    --subject "$subject" --body-file - --match-head-commit "$head"
