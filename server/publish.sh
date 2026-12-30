#!/usr/bin/env bash
# Tests the game, then sends GitHub a new version tag. GitHub builds it and makes the release.
# Use: row publish            the next small version, 0.1.0 to 0.1.1
#      row publish 0.2.0      a version you choose
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."

stop() { echo "$1" >&2; exit 1; }

branch="$(git branch --show-current)"
[ -n "$branch" ] || stop "Switch to a branch first."
[ -z "$(git status --porcelain)" ] || stop "Some changes are not committed yet. Commit them first, so the release matches the project."
git fetch --quiet --tags origin
! git rev-parse --quiet --verify "origin/$branch" > /dev/null || git merge-base --is-ancestor "origin/$branch" HEAD || stop "GitHub has changes you do not have. Run: git pull"

latest="$(git tag --list 'v*' --sort=-v:refname | head -n 1)"
if [ -n "${1:-}" ]; then
	version="${1#v}"
elif [ -n "$latest" ]; then
	version="$(echo "${latest#v}" | awk -F. '{print $1 "." $2 "." $3 + 1}')"
else
	version="$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot)"
fi
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || stop "A version looks like 0.2.0, not: $version"
[ -z "$(git tag --list "v$version")" ] || stop "Version $version already exists."

echo "Testing..."
./row test

echo
echo "This sends the branch $branch to GitHub and releases v$version${latest:+ (the last one was $latest)}."
read -r -p "Go ahead? [y/N] " answer
[[ "$answer" = [yY]* ]] || stop "Nothing was sent."
git tag -a "v$version" -m "v$version"
if ! git push --atomic origin "$branch" "v$version"; then
	git tag -d "v$version" > /dev/null
	stop "GitHub did not accept it, so nothing was released."
fi
echo "GitHub is building it now. Watch with: gh run watch"
