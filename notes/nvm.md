# Managing Node versions with nvm

## Setup

- `scripts/install-nvm.sh` installs or updates nvm, installs the latest Node LTS and makes it the default.
- `scripts/install-pnpm.sh` installs or updates pnpm, which is managed separately from nvm.
- `profile.d/207-path-node.sh` loads nvm. Open a new login shell after a fresh install.

## Everyday commands

```bash
nvm ls                     # installed versions and aliases
nvm ls-remote --lts        # available LTS releases
nvm current                # version in use in this shell
nvm install 24             # install the newest 24.x and switch to it
nvm install --lts          # install the newest LTS and switch to it
nvm use 24                 # switch this shell only
nvm uninstall 22.13.1      # remove a version
```

## Default version

New shells use the `default` alias.

```bash
nvm alias default 24.22.2  # exactly this version
nvm alias default 24       # newest installed 24.x
```

Running `scripts/install-nvm.sh` resets the default to the latest LTS.

## Per-project versions

Put the version in a `.nvmrc` file at the project root, then run `nvm install` or `nvm use` from that directory. Switching is not automatic on `cd`.

```bash
echo "24" > .nvmrc
```

## Global packages

Global packages belong to a single Node version.

- Packages listed in `nvm/default-packages` are installed by `nvm install`.
- To copy everything else from an older version:

```bash
nvm install --lts --reinstall-packages-from=24.22.2
```

## Helix

`helix/languages.toml` has a hardcoded path to `@vue/typescript-plugin` inside one Node version's directory. Update it when changing versions, and before uninstalling the version it points to.
