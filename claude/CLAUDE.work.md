# CLAUDE.md

Personal instructions for Claude Code, applied across all projects.

- When generating a standalone markdown file that isn't a plan-mode plan (which already goes to `plansDirectory`), save it to `~/Markdown` unless told otherwise.
- Never add `Co-Authored-By: Claude` trailers or "Generated with Claude" text to git commit messages or PR bodies. Attribution is deliberately disabled in settings; only add an attribution line if the session explicitly supplies one.
- Open every PR description with a short plain-prose summary of what changed and why (one to three sentences), above any Markdown heading, including a repo template's first heading. `thats-a-wrap.sh` uses that opening as the squash-merge commit body. Put testing notes, upgrade steps and caveats under headings below it. Don't add a "Summary" section or otherwise repeat the opening; further detail about the changes goes under a specific heading, only if it adds something.
