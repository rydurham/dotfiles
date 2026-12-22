list_all_branches() {
    for k in `git branch -a | perl -pe 's/^..(.*?)( ->.*)?$/\1/'`; do echo -e `git show --pretty=format:"%Cgreen%ci %Cblue%cr%Creset" $k -- | head -n 1`\\t$k; done | sort -r
}

git_purge() {
    # have any arguments been passed?
    if [ $# -gt 0 ];then
        BRANCH=$1
        echo $BRANCH

        # https://stevenharman.net/git-clean-delete-already-merged-branches
        # Delete nothing unless we actually get onto that branch
        git switch "$BRANCH" || return

        # Bring the branch up to date, so that recent merges are visible
        git fetch --prune origin
        git merge --ff-only '@{upstream}'

        local branch base squashed reply
        local candidates=()
        while read -r branch; do
            case "$branch" in
                "$BRANCH"|main|master) continue ;;
            esac

            if git merge-base --is-ancestor "refs/heads/$branch" HEAD; then
                git branch -d "$branch"
                continue
            fi

            # A squash merge leaves the branch looking unmerged. Squash it into a
            # temporary commit and ask whether that change is already here.
            base=$(git merge-base HEAD "refs/heads/$branch") || continue
            # The placeholder identity covers repos where git has none configured
            squashed=$(GIT_AUTHOR_NAME=purge GIT_AUTHOR_EMAIL=purge@localhost \
                GIT_COMMITTER_NAME=purge GIT_COMMITTER_EMAIL=purge@localhost \
                git commit-tree "refs/heads/$branch^{tree}" -p "$base" -m squash) || continue
            if [[ $(git cherry HEAD "$squashed") == -* ]]; then
                candidates+=("$branch")
            fi
        done < <(git for-each-ref refs/heads --format='%(refname:lstrip=2)')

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
    else
        echo "No branch specified"
    fi
}

alias gs='git status --short --branch'
alias gba=list_all_branches
alias gp=git_purge
alias wrap=thats-a-wrap.sh
