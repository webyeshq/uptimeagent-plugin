#!/usr/bin/env bash
# Builds the ChatGPT plugin package for OpenAI's plugin directory: the manifests in openai/ at
# the ZIP's root, with the skill, README, licence and logo from claude/. One skill, one README and
# one logo serve both plugins, so the two listings cannot drift.
#
#   scripts/build-openai-zip.sh [out.zip]   default dist/uptimeagent-openai.zip
#
# Upload the ZIP at platform.openai.com/plugins. dist/ is git-ignored. Finder's .DS_Store files
# are left out. Needs zip and python3.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
out=${1:-"$root/dist/uptimeagent-openai.zip"}
case $out in /*) ;; *) out="$PWD/$out" ;; esac

# The logo is what openai/plugin.json's ./assets/logo.png points at once packed.
for f in claude/LICENSE claude/README.md claude/assets/logo.png claude/.claude-plugin/plugin.json \
  openai/plugin.json openai/mcp.json; do
  if [ ! -f "$root/$f" ]; then
    echo "$f is missing: the ChatGPT package needs it" >&2
    exit 1
  fi
done

# The two plugins' versions rise together (README "Releasing a new version"), and this
# repository has no CI to catch a half-raised release, so check here, before the upload.
version_of() { python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["version"])' "$1"; }
claude_version=$(version_of "$root/claude/.claude-plugin/plugin.json")
openai_version=$(version_of "$root/openai/plugin.json")
if [ "$claude_version" != "$openai_version" ]; then
  echo "the versions differ: claude/.claude-plugin/plugin.json has $claude_version," \
    "openai/plugin.json has $openai_version; raise both to the same version" >&2
  exit 1
fi

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

cp -R "$root/claude/skills" "$root/claude/assets" "$stage/"
cp "$root/claude/README.md" "$root/claude/LICENSE" "$stage/"
cp "$root/openai/plugin.json" "$root/openai/mcp.json" "$stage/"

mkdir -p "$(dirname "$out")"
rm -f "$out"
(cd "$stage" && zip -qrX "$out" . -x '*.DS_Store')
echo "$out"
