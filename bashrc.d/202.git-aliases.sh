list_all_branches() {
    for k in `git branch -a | perl -pe 's/^..(.*?)( ->.*)?$/\1/'`; do echo -e `git show --pretty=format:"%Cgreen%ci %Cblue%cr%Creset" $k -- | head -n 1`\\t$k; done | sort -r
}

# Usage: git_purge [-n|--dry-run] <branch>
# A dry run lists what would be deleted. It fetches and prunes, but does not
# switch branches, update the target or delete anything.
git_purge() {
    local arg BRANCH="" dry_run=""
    for arg in "$@"; do
        case "$arg" in
            -n|--dry-run) dry_run=1 ;;
            -*) echo "Unknown option: $arg" >&2; return 1 ;;
            *) BRANCH=$arg ;;
        esac
    done

    # has a branch been named?
    if [ -z "$BRANCH" ]; then
        echo "No branch specified"
        return
    fi
    echo "$BRANCH"

    # https://stevenharman.net/git-clean-delete-already-merged-branches
    # target is the commit that branches are compared against
    local target=HEAD
    if [ -z "$dry_run" ]; then
        # Delete nothing unless we actually get onto that branch
        git switch "$BRANCH" || return

        # Bring the branch up to date, so that recent merges are visible
        git fetch --prune origin
        git merge --ff-only '@{upstream}'
    else
        git rev-parse --verify --quiet "refs/heads/$BRANCH" > /dev/null || {
            echo "No local branch named $BRANCH" >&2
            return 1
        }
        git fetch --prune origin
        target="refs/heads/$BRANCH"
        # Compare against what a real run would fast-forward to
        if git merge-base --is-ancestor "$target" "$BRANCH@{upstream}" 2>/dev/null; then
            target=$(git rev-parse "$BRANCH@{upstream}")
        fi
    fi

    local branch track base squashed reply
    local merged=() candidates=() gone=()
    while read -r branch track; do
        case "$branch" in
            "$BRANCH"|main|master) continue ;;
        esac

        if git merge-base --is-ancestor "refs/heads/$branch" "$target"; then
            merged+=("$branch")
            continue
        fi

        # A squash merge leaves the branch looking unmerged. Squash it into a
        # temporary commit and ask whether that change is already here.
        # The placeholder identity covers repos where git has none configured
        if base=$(git merge-base "$target" "refs/heads/$branch") &&
            squashed=$(GIT_AUTHOR_NAME=purge GIT_AUTHOR_EMAIL=purge@localhost \
                GIT_COMMITTER_NAME=purge GIT_COMMITTER_EMAIL=purge@localhost \
                git commit-tree "refs/heads/$branch^{tree}" -p "$base" -m squash) &&
            [[ $(git cherry "$target" "$squashed") == -* ]]; then
            candidates+=("$branch")
        elif [[ $track == "[gone]" ]]; then
            gone+=("$branch")
        fi
    done < <(git for-each-ref refs/heads --format='%(refname:lstrip=2) %(upstream:track)')

    if [ -n "$dry_run" ]; then
        if [ $((${#merged[@]} + ${#candidates[@]} + ${#gone[@]})) -eq 0 ]; then
            echo "Dry run: nothing to delete"
            return
        fi
        if [ ${#merged[@]} -gt 0 ]; then
            echo "Dry run: would delete these merged branches:"
            printf '  %s\n' "${merged[@]}"
        fi
        if [ ${#candidates[@]} -gt 0 ]; then
            echo "Dry run: would ask about these squash-merged branches:"
            printf '  %s\n' "${candidates[@]}"
        fi
        if [ ${#gone[@]} -gt 0 ]; then
            echo "Dry run: would ask about these branches whose remote is gone:"
            printf '  %s\n' "${gone[@]}"
        fi
        return
    fi

    for branch in "${merged[@]}"; do
        git branch -d "$branch"
    done

    # The match is not proof of a merge, so ask before forcing the delete
    if [ ${#candidates[@]} -gt 0 ]; then
        echo "These branches look squash-merged into $BRANCH:"
        printf '  %s\n' "${candidates[@]}"
        read -r -n 1 -p "Delete them? [y/N] " reply
        echo
        if [[ $reply == [yY] ]]; then
            git branch -D "${candidates[@]}"
        fi
    fi

    # A deleted remote does not mean the work landed, so ask about these apart
    if [ ${#gone[@]} -gt 0 ]; then
        echo "These branches have a deleted remote, but were not found in $BRANCH."
        echo "They may hold the only copy of that work:"
        printf '  %s\n' "${gone[@]}"
        read -r -n 1 -p "Delete them? [y/N] " reply
        echo
        if [[ $reply == [yY] ]]; then
            git branch -D "${gone[@]}"
        fi
    fi
}

alias gs='git status --short --branch'
alias gba=list_all_branches
alias gp=git_purge
alias wrap=thats-a-wrap.sh
