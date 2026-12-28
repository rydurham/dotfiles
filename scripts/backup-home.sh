#!/bin/bash
# Back up $HOME to the restic repository on the NAS, then prune old snapshots.
# Run daily by systemd/backup-home.timer.
#
# Needs the mount from fstab (see notes/synology-smb-mount.md, share
# jean-claude) and the repository password in ~/.config/restic/password (600).
set -euo pipefail

DOTFILES=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)
MOUNT=${BACKUP_MOUNT:-/mnt/jean-claude-backup}
SOURCE=${BACKUP_SOURCE:-$HOME}
export RESTIC_REPOSITORY=$MOUNT/restic
export RESTIC_PASSWORD_FILE=${RESTIC_PASSWORD_FILE:-$HOME/.config/restic/password}
state=${BACKUP_STATE:-$HOME/.local/state/backup-home}
max_age_days=7

mkdir -p "$state"
# Start the clock on first run, so a NAS that is never reachable still gets noticed
[ -e "$state/last-success" ] || touch "$state/last-success"

# Listing the folder triggers the automount. An unreachable NAS is skipped, but
# not forever
if ! timeout 60 ls "$MOUNT" > /dev/null 2>&1; then
    if [ -n "$(find "$state/last-success" -mtime +$max_age_days)" ]; then
        echo "NAS unreachable and no backup for over $max_age_days days" >&2
        exit 1
    fi
    echo "NAS unreachable, skipping"
    exit 0
fi

if [ ! -f "$RESTIC_REPOSITORY/config" ]; then
    echo "No restic repository at $RESTIC_REPOSITORY. Is the share mounted?" >&2
    exit 1
fi

# Removes only stale locks, such as one left by an interrupted run
restic unlock

status=0
restic backup "$SOURCE" --exclude-caches --exclude-file="$DOTFILES/restic/excludes" || status=$?
# 3 means a snapshot was saved but some files could not be read
if [ "$status" -ne 0 ] && [ "$status" -ne 3 ]; then
    exit "$status"
fi

restic forget --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune
touch "$state/last-success"

if [ "$status" -eq 3 ]; then
    echo "Some files could not be read" >&2
    exit 3
fi
