#!/usr/bin/env bash
# Install the pstack skills (pstack-swarm, pstack-swarm-refactor, statechart) for IBM Bob.
# Run ./install.sh --help for the options.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS=(pstack-swarm pstack-swarm-refactor statechart)

target="$HOME/.bob/skills"
mode=copy
force=0
uninstall=0

usage() {
  cat <<'EOF'
Install the pstack skills (pstack-swarm, pstack-swarm-refactor, statechart) for IBM Bob.

Usage:
  ./install.sh                          install globally into ~/.bob/skills
  ./install.sh --project DIR            install into DIR/.bob/skills (that project only)
  ./install.sh --link                   symlink the skills instead of copying them
  ./install.sh --force                  replace installed skills that differ from this repo
  ./install.sh --uninstall [--project DIR]
                                        remove the skills from the target

Options combine, for example: ./install.sh --project ~/code/myapp --link

Nothing is deleted. A replaced or removed copy moves to skill-backups/ next to
the skills folder. It sits outside skills/ so Bob does not load it as a second
skill with the same name.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --project)
      if [ $# -lt 2 ]; then echo "error: --project needs a directory" >&2; exit 2; fi
      if [ ! -d "$2" ]; then echo "error: not a directory: $2" >&2; exit 2; fi
      target="$(cd "$2" && pwd)/.bob/skills"
      shift 2
      ;;
    --link) mode=link; shift ;;
    --force) force=1; shift ;;
    --uninstall) uninstall=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "error: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

backups="$(dirname "$target")/skill-backups"
stamp="$(date +%Y%m%d-%H%M%S)"

exists() { [ -e "$1" ] || [ -L "$1" ]; }

# True when the target already holds what this run would install.
is_current() {
  local src="$1" dst="$2"
  if [ "$mode" = link ]; then
    [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]
  else
    [ -d "$dst" ] && [ ! -L "$dst" ] && diff -rq "$src" "$dst" >/dev/null
  fi
}

# Check every skill before touching anything, so a conflict changes nothing.
if [ "$uninstall" -eq 0 ]; then
  conflicts=0
  for name in "${SKILLS[@]}"; do
    src="$REPO/skills/$name"
    dst="$target/$name"
    if exists "$dst" && ! is_current "$src" "$dst"; then
      if [ "$force" -eq 1 ]; then
        echo "will replace $dst (old copy goes to $backups)"
      else
        echo "conflict: $dst exists and differs from this repo." >&2
        conflicts=1
      fi
    fi
  done
  if [ "$conflicts" -eq 1 ]; then
    echo "nothing changed. Re-run with --force to replace the differing skills." >&2
    exit 1
  fi
  mkdir -p "$target"
fi

for name in "${SKILLS[@]}"; do
  src="$REPO/skills/$name"
  dst="$target/$name"

  if [ "$uninstall" -eq 1 ]; then
    if exists "$dst"; then
      mkdir -p "$backups"
      mv "$dst" "$backups/$name-$stamp"
      echo "removed $name (kept in $backups/$name-$stamp)"
    else
      echo "not installed: $name"
    fi
    continue
  fi

  if is_current "$src" "$dst"; then
    echo "already installed: $name"
    continue
  fi

  if exists "$dst"; then
    mkdir -p "$backups"
    mv "$dst" "$backups/$name-$stamp"
    echo "replaced $name (old copy kept in $backups/$name-$stamp)"
  fi

  if [ "$mode" = link ]; then
    ln -s "$src" "$dst"
    echo "linked $name -> $src"
  else
    cp -Rp "$src" "$dst"
    echo "installed $name -> $dst"
  fi
done

echo
if [ "$uninstall" -eq 1 ]; then
  echo "Done. Removed from: $target"
else
  echo "Done. Installed into: $target"
  echo "Check Bob Settings > Skills to confirm they are listed. Start a new conversation to load them."
fi
