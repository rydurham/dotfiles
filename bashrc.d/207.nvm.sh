# define the nvm command in every interactive shell. --no-use leaves $PATH alone,
# so a subshell keeps the node version it inherited. Login shells pick the
# default version in profile.d/207-path-node.sh
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh" --no-use
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
