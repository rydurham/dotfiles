# Merge with the repository's commit email. GitHub otherwise uses the
# account's primary email for a merge commit. git config resolves the
# includeIf rules, so a merge uses the same identity as the commits.
gh() {
    if [ "$1" = "pr" ] && [ "$2" = "merge" ]; then
        local arg email
        for arg in "$@"; do
            case "$arg" in
                -A | --author-email | --author-email=*) command gh "$@"; return ;;
            esac
        done
        email=$(git config user.email 2>/dev/null)
        if [ -n "$email" ]; then
            command gh "$@" --author-email "$email"
            return
        fi
    fi
    command gh "$@"
}
