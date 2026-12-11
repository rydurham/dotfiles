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
