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
        git branch --merged "$BRANCH" --format='%(refname:short)' | grep -vxF -- "$BRANCH" | xargs -r -n 1 git branch -d
        git remote prune origin
    else
        echo "No branch specified"
    fi
}

alias gs='git status --short --branch'
alias gba=list_all_branches
alias gp=git_purge
alias wrap=thats-a-wrap.sh
