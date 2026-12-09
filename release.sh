#!/bin/bash
# Usage: ./release.sh 1.0.1 "що нового"
# Builds Mac + Windows, signs them for the auto-updater and publishes a GitHub release.
set -euo pipefail
cd "$(dirname "$0")"

REPO="cathwatch/WordBar"
NEW="${1:?usage: ./release.sh <version> [notes]}"
NOTES="${2:-}"
TAG="v$NEW"
CUR="$(tr -d '[:space:]' < VERSION)"

die() { echo "error: $*" >&2; exit 1; }

[[ "$NEW" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "version must look like 1.2.3"
[[ "$(printf '%s\n%s\n' "$CUR" "$NEW" | sort -V | tail -1)" == "$NEW" ]] || die "$NEW is older than current $CUR"
git rev-parse -q --verify "refs/tags/$TAG" >/dev/null && die "tag $TAG already exists"
[[ -z "$(git status --porcelain -- . ':!VERSION')" ]] || die "commit your changes first — the release must match the repo"
[[ -f "$HOME/.config/wordbar/update_ed25519" ]] || die "update signing key missing (cd windows && go run ./cmd/release keygen)"
# Without a stable certificate every update would silently drop the Accessibility permission
security find-identity -v -p codesigning | grep -q "WordBar Local Signing" || die "run ./make-cert.sh first"
gh auth status >/dev/null 2>&1 || die "gh is not logged in"

echo "$NEW" > VERSION
./build.sh
(cd windows && ./build.sh)
rm -f build/WordBar-mac.zip
ditto -c -k --keepParent build/WordBar.app build/WordBar-mac.zip
(cd windows && go run ./cmd/release sign -version "$NEW" \
    -windows build/WordBar.exe -mac ../build/WordBar-mac.zip \
    -base-url "https://github.com/$REPO/releases/download/$TAG" \
    -notes "$NOTES" -out ../build/latest.json)

if ! git diff --quiet -- VERSION; then
    git add VERSION
    git commit -m "Release $NEW"
fi
git tag "$TAG"
git push origin HEAD "$TAG"
gh release create "$TAG" --repo "$REPO" --title "WordBar $NEW" --notes "${NOTES:-WordBar $NEW}" \
    build/WordBar-mac.zip windows/build/WordBar.exe build/latest.json
echo "Released $TAG — apps will pick it up within 6 hours (or via «Перевірити оновлення»)"
