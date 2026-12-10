# autoMode settings are kept out of the repo in git-ignored files. Claude Code
# only reads autoMode from user settings or --settings, so pass them as a flag.
__claude_dotfiles=$(dirname "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")")

if [ -f "$__claude_dotfiles/claude/automode.personal.local.json" ]; then
    alias claude="claude --settings $__claude_dotfiles/claude/automode.personal.local.json"
fi

if [ -f "$__claude_dotfiles/claude/automode.work.local.json" ]; then
    alias shannon="CLAUDE_CONFIG_DIR=~/.claude-fbg command claude --settings $__claude_dotfiles/claude/automode.work.local.json"
else
    alias shannon='CLAUDE_CONFIG_DIR=~/.claude-fbg command claude'
fi

unset __claude_dotfiles
