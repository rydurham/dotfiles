#!/bin/bash

# Configure Git
git config --global user.name "Ryan C. Durham"
git config --global user.email ryan@stagerightlabs.com
git config --global core.editor hx
git config --global push.default simple
git config --global push.autoSetupRemote true
git config --global pull.rebase true
git config --global branch.autoSetupMerge simple
git config --global init.defaultBranch main

# Sign commits and tags with GPG.
# user.signingkey is deliberately left unset: git then asks gpg for the key
# matching the committer's "Name <email>", so repos that override user.email
# locally sign with the matching key automatically. Each email needs its own
# GPG key with a matching uid.
# https://docs.github.com/en/authentication/managing-commit-signature-verification/generating-a-new-gpg-key
git config --global commit.gpgsign true
git config --global tag.gpgsign true

# Repos under ~/Workbench/firebrand/ use the work identity. The include file
# holds the work email and is kept out of this (public) repo; create it by hand:
#   printf '[user]\n\temail = <work email>\n' > ~/.gitconfig-firebrand
# Git silently skips the include if the file is missing.
git config --global includeIf."gitdir:~/Workbench/firebrand/".path ~/.gitconfig-firebrand
