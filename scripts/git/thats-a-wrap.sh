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
# Opens the message in $VISUAL or $EDITOR (vi if neither is set) before merging,
# unless -y is given. The first line is the commit subject and the rest is the
# body. A warning about uncommitted changes goes at the top of the file, in lines
# starting with "# wrap: " that are removed afterwards. Saving the file confirms the merge with the edited message; closing the
# editor without saving cancels it. If the subject was edited, the pull request
# title is updated to match, without the trailing " (#number)". Refuses to merge if the PR is not open, is a draft or has conflicts, if
# any CI check is pending, failed or cancelled, if the repository does not allow
# squash merging, if the opening of the description is empty, or if commits are
# pushed after the preview. A PR with no CI checks is not blocked.
#
# After merging, if the current directory is a checkout of the PR's repository,
# switches to the base branch, fast-forwards it and deletes the local copy of the
# merged branch. The branch is kept if it has commits that are not in the PR, or
# if it is main, master or the default branch. Cleanup problems are reported but
# do not change the exit status. Uncommitted changes can stop the switch, so the
# script warns about them before merging, and if the switch fails it says that the
# merge went through and how to finish the cleanup by hand.
# Needs gh and jq.
#
# Usage: thats-a-wrap.sh [-n] [-y] [<number> | <url> | <branch>]
#   With no argument, uses the pull request for the current branch.
#   -n, --dry-run  Print the commit message and exit. Takes priority over -y.
#   -y, --yes      Merge with the message as it is, without opening the editor.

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
        --json number,title,body,url,state,isDraft,mergeable,baseRefName,headRefName,headRefOid
}

# ci_problem: print why the checks on the pull request block a merge. Prints
# nothing if they all passed or were skipped, or if there are none.
ci_problem() {
    local checks
    if ! checks=$(gh pr checks "$url" --json name,bucket 2>&1); then
        # gh treats a pull request without any checks as an error
        [[ "$checks" == *"no checks reported"* ]] ||
            echo "the CI status could not be read: $checks"
        return
    fi
    jq -r '
        def names(f): [.[] | select(f) | .name] | join(", ");
        names(.bucket == "fail" or .bucket == "cancel") as $failed
        | names(.bucket | IN("pass", "skipping", "fail", "cancel") | not) as $pending
        | if $failed != "" then "CI failed: \($failed)"
          elif $pending != "" then "CI is pending: \($pending)"
          else empty end
    ' <<< "$checks"
}

# find_remote: print the name of the git remote for the PR's repository.
find_remote() {
    local slug name address
    slug=${url%/pull/*}
    slug=${slug#*://*/}
    for name in $(git remote); do
        address=$(git remote get-url "$name")
        address=${address%/}
        address=${address%.git}
        # Match on owner/repo only, so that SSH host aliases work
        if [[ "${address,,}" == *[:/]"${slug,,}" ]]; then
            echo "$name"
            return
        fi
    done
    return 1
}

# clean_up: switch to the base branch, update it and delete the local copy of the
# merged branch. The merge has already happened, so failures are only reported.
clean_up() {
    local remote default
    if [[ "$(git rev-parse --is-inside-work-tree 2>/dev/null)" != "true" ]] ||
        ! remote=$(find_remote); then
        echo "Not in a checkout of this repository; no local cleanup."
        return
    fi

    git fetch --quiet "$remote" ||
        { echo "Could not fetch from $remote; no local cleanup." >&2; return; }

    if git show-ref --verify --quiet "refs/heads/$base"; then
        git switch "$base"
    else
        git switch -c "$base" --track "$remote/$base"
    fi || {
        echo "The pull request is merged; only the local cleanup was skipped." >&2
        echo "Could not switch to $base. To finish by hand, commit or stash your changes, then run:" >&2
        echo "  git switch $base && git merge --ff-only $remote/$base && git branch -D $branch" >&2
        return
    }

    git merge --ff-only "$remote/$base" ||
        echo "Could not fast-forward $base; update it by hand." >&2

    git show-ref --verify --quiet "refs/heads/$branch" || return 0
    default=$(git symbolic-ref --quiet --short "refs/remotes/$remote/HEAD") || default=""
    case "$branch" in
        "$base"|main|master|"${default#"$remote/"}") return 0 ;;
    esac

    # The PR head may be missing locally if someone else pushed to the branch
    git cat-file -e "$head^{commit}" 2>/dev/null ||
        git fetch --quiet "$remote" "refs/pull/$number/head" || true

    # A squash merge leaves the branch looking unmerged to git, so compare it
    # with the PR head before forcing the delete
    if git merge-base --is-ancestor "refs/heads/$branch" "$head" 2>/dev/null; then
        git branch -D "$branch" || echo "Could not delete $branch." >&2
    else
        echo "Keeping $branch: it has commits that are not in the pull request." >&2
    fi
}

# dirty_tree_note: print a warning if uncommitted changes could stop the cleanup
# after the merge from switching to the base branch. Prints nothing otherwise.
dirty_tree_note() {
    [[ "$(git rev-parse --is-inside-work-tree 2>/dev/null)" == "true" ]] || return 0
    find_remote >/dev/null || return 0
    [[ "$(git branch --show-current)" != "$base" ]] || return 0
    [[ -n "$(git status --porcelain --untracked-files=no)" ]] || return 0
    echo "Note: you have uncommitted changes, which can stop the switch to $base after the merge."
    echo "The merge will still go ahead; you may need to finish the cleanup by hand."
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
branch=$(jq -r .headRefName <<< "$pr")
title=$(jq -r .title <<< "$pr")
subject="$title (#$number)"
body=$(jq -r '.body // ""' <<< "$pr" | opening_section)

if [[ -z "$body" ]]; then
    echo "No commit message: the description of $url is empty before its first heading." >&2
    echo "Add a short summary at the top of the description and run this again." >&2
    exit 1
fi

# The editor shows the message itself, so only print it when there is no editor
if [[ $dry_run -eq 1 || $assume_yes -eq 1 ]]; then
    printf '%s\n\n----------\n%s\n\n%s\n----------\n\n' "$url" "$subject" "$body"
fi

state=$(jq -r .state <<< "$pr")
# Ask about the pull request's repository, which may not be the current one
squash_allowed=$(gh repo view "${url%/pull/*}" --json squashMergeAllowed --jq .squashMergeAllowed)
problem=""
if [[ "$state" != "OPEN" ]]; then
    problem="the pull request is ${state,,}"
elif [[ "$(jq -r .isDraft <<< "$pr")" == "true" ]]; then
    problem="the pull request is a draft"
elif [[ "$(jq -r .mergeable <<< "$pr")" == "CONFLICTING" ]]; then
    problem="the pull request has conflicts with $base"
elif [[ "$squash_allowed" != "true" ]]; then
    problem="the repository does not allow squash merging"
fi
[[ -n "$problem" ]] || problem=$(ci_problem)

if [[ $dry_run -eq 1 ]]; then
    [[ -z "$problem" ]] || echo "Note: this would not merge because $problem." >&2
    exit 0
fi

[[ -z "$problem" ]] || { echo "Not merging: $problem." >&2; exit 1; }

note=$(dirty_tree_note)

if [[ $assume_yes -eq 1 ]]; then
    [[ -z "$note" ]] || echo "$note"
else
    editor=${VISUAL:-${EDITOR:-vi}}
    message_file=$(mktemp --suffix=.md)
    trap 'rm -f "$message_file"' EXIT
    # The editor takes over the terminal, so a warning has to be in the file to
    # be seen. Lines starting with "# wrap: " are removed after the editor closes.
    [[ -z "$note" ]] || { sed 's/^/# wrap: /' <<< "$note"; echo; } > "$message_file"
    printf '%s\n\n%s\n' "$subject" "$body" >> "$message_file"
    # Start from an old timestamp, so that any save counts as a change, even one
    # that writes the same text
    touch -d '2000-01-01' "$message_file"
    before=$(stat -c %.9Y "$message_file")

    if ! sh -c "$editor \"\$1\"" sh "$message_file"; then
        echo "The editor failed. Not merged." >&2
        exit 1
    fi
    if [[ "$(stat -c %.9Y "$message_file")" == "$before" ]]; then
        echo "Not saved. Not merged."
        exit 1
    fi

    # Also drop the blank line that separated the warning from the subject
    edited=$(grep -v '^# wrap: ' "$message_file" | sed '/./,$!d' || true)
    subject=$(head -n 1 <<< "$edited")
    body=$(tail -n +2 <<< "$edited" | sed '/./,$!d')
    if [[ -z "${subject//[[:space:]]/}" ]]; then
        echo "Not merging: the commit subject is empty." >&2
        exit 1
    fi
    # The pull request title follows the edited subject, without the number
    title=${subject% (#$number)}

    # Checks can start or change while the editor is open
    problem=$(ci_problem)
    [[ -z "$problem" ]] || { echo "Not merging: $problem." >&2; exit 1; }
fi

printf '%s\n' "$body" | gh pr merge "$url" --squash \
    --subject "$subject" --body-file - --match-head-commit "$head"

# Keep the pull request title in line with an edited subject. Failing to do so
# is only reported, because the merge has already happened.
if [[ "$title" != "$(jq -r .title <<< "$pr")" ]]; then
    gh pr edit "$url" --title "$title" >/dev/null ||
        echo "Could not update the title of #$number." >&2
fi

# gh also succeeds when it only queues the pull request for merging
if [[ "$(gh pr view "$url" --json state --jq .state)" != "MERGED" ]]; then
    echo "#$number is not confirmed as merged; no local cleanup." >&2
    exit 0
fi

clean_up
