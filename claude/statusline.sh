#!/usr/bin/env bash
input=$(cat)
dir=$(printf '%s' "$input" | jq -r '.workspace.current_dir // .cwd // empty')
[ -z "$dir" ] && dir=$PWD
cyan=$'\033[0;36m'; red=$'\033[0;31m'; green=$'\033[0;32m'; reset=$'\033[0m'
out="${cyan}$(basename "$dir")${reset}"
if git -C "$dir" --no-optional-locks rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git -C "$dir" --no-optional-locks symbolic-ref --short -q HEAD \
    || git -C "$dir" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  marker=""
  git -C "$dir" --no-optional-locks diff --no-ext-diff --quiet 2>/dev/null || marker="*"
  git -C "$dir" --no-optional-locks diff --no-ext-diff --cached --quiet 2>/dev/null || marker="${marker}+"
  [ -n "$(git -C "$dir" --no-optional-locks ls-files --others --exclude-standard 2>/dev/null | head -1)" ] && marker="${marker}?"
  if [ -n "$marker" ]; then color=$red; else color=$green; fi
  out="${out} · ${color}${branch}${marker}${reset}"
fi
dim=$'\033[2m'
model=$(printf '%s' "$input" | jq -r '.model.display_name // empty')
ctx=$(printf '%s' "$input" | jq -r '.context_window.used_percentage // empty')
[ -n "$model" ] && out="${out} · ${dim}${model}${reset}"
if [ -n "$ctx" ]; then
  ctx=$(printf '%.0f' "$ctx")
  if [ "$ctx" -ge 70 ]; then cc=$red; elif [ "$ctx" -ge 35 ]; then cc=$'\033[0;33m'; else cc=$dim; fi
  out="${out} · ${cc}ctx ${ctx}%${reset}"
fi
five=$(printf '%s' "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
if [ -n "$five" ]; then
  five=$(printf '%.0f' "$five")
  if [ "$five" -ge 80 ]; then fc=$red; elif [ "$five" -ge 50 ]; then fc=$'\033[0;33m'; else fc=$dim; fi
  out="${out} ${fc}(5h ${five}%)${reset}"
fi
case "${CLAUDE_CONFIG_DIR:-$HOME/.claude}" in
  *claude-fbg*) out="${out} · "$'\033[0;94m'"fbg${reset}" ;;
  *)            out="${out} · "$'\033[0;90m'"personal${reset}" ;;
esac
printf '%s\n' "$out"
