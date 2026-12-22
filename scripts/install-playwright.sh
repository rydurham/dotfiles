#!/bin/bash

# Install Playwright's Chromium and register the Playwright MCP server with
# Claude Code, so Claude can drive a browser in any project
# https://github.com/microsoft/playwright-mcp
#
# Projects that keep their own Playwright tests still add @playwright/test as a
# devDependency; browsers are shared from ~/.cache/ms-playwright either way.
# Re-run after changing MCP_VERSION to move both to a new release.

set -euo pipefail

# Pinned so the browser build installed below is the one the server expects
MCP_VERSION=0.0.87

# The Playwright release this MCP version is built on
PLAYWRIGHT_VERSION=$(npm view "@playwright/mcp@$MCP_VERSION" dependencies.playwright)

# Chromium plus the system libraries it needs (asks for sudo)
npx -y "playwright@$PLAYWRIGHT_VERSION" install --with-deps chromium

# Ubuntu 23.10+ blocks unprivileged user namespaces (which Chrome's sandbox
# needs) for any binary without an AppArmor profile granting "userns". The
# system Chrome has one; Playwright's copy under ~/.cache does not, so agents
# end up passing --no-sandbox. Grant userns to just those binaries instead.
APPARMOR_PROFILE=/etc/apparmor.d/playwright-chromium
if [ "$(sysctl -n kernel.apparmor_restrict_unprivileged_userns 2> /dev/null || echo 0)" = "1" ]; then
    echo "Installing AppArmor profile so Playwright's Chromium can sandbox"
    sudo tee "$APPARMOR_PROFILE" > /dev/null << PROFILE
abi <abi/4.0>,
include <tunables/global>

profile playwright-chromium $HOME/.cache/ms-playwright/chromium-*/chrome-linux*/chrome flags=(unconfined) {
  userns,
}

profile playwright-chromium-headless $HOME/.cache/ms-playwright/chromium_headless_shell-*/chrome-headless-shell-linux*/chrome-headless-shell flags=(unconfined) {
  userns,
}
PROFILE
    sudo apparmor_parser -r "$APPARMOR_PROFILE"
fi

# MCP servers live in each profile's .claude.json, which Claude Code manages
# itself, so register with the CLI rather than linking a file. The personal
# profile uses the default (~/.claude.json); work sets CLAUDE_CONFIG_DIR (see
# bashrc.d/206.claude-aliases.sh). Remove first so a re-run updates the version.
#
# Headless, so no window opens; screenshots still work. Snapshots, logs and
# screenshots go to one cache folder instead of .playwright-mcp/ in each repo.
OUTPUT_DIR="$HOME/.cache/playwright-mcp"

register() {
    claude mcp remove --scope user playwright > /dev/null 2>&1 || true
    claude mcp add --scope user playwright -- \
        npx -y "@playwright/mcp@$MCP_VERSION" --browser chromium --headless \
        --output-dir "$OUTPUT_DIR"
}

echo "Registering Playwright MCP for the personal profile"
(unset CLAUDE_CONFIG_DIR; register)

echo "Registering Playwright MCP for the work profile"
CLAUDE_CONFIG_DIR="$HOME/.claude-fbg" register
