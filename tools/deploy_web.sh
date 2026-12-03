#!/usr/bin/env bash
# Export the Web build and deploy it to Netlify, which serves it at
# https://back2earth.pp.ua. Owner: D (release).
# Pushing to main does this automatically (.github/workflows/deploy-web.yml);
# this script is for deploying by hand.
#
#   GODOT=/path/to/Godot_v4.7.2-stable_console.exe tools/deploy_web.sh
#
# Needs: the pinned Godot with its export templates, Node (for npx), and
# NETLIFY_AUTH_TOKEN + NETLIFY_SITE_ID in .env (gitignored; copy .env.example).
# The ECHO backend is deployed separately: see server/DEPLOY.md.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ -f .env ]; then
  set -a; . ./.env; set +a
fi
: "${NETLIFY_AUTH_TOKEN:?Set NETLIFY_AUTH_TOKEN in .env (see .env.example)}"
: "${NETLIFY_SITE_ID:?Set NETLIFY_SITE_ID in .env (see .env.example)}"
export NETLIFY_AUTH_TOKEN NETLIFY_SITE_ID

GODOT="${GODOT:-godot}"
OUT=build/web

rm -rf "$OUT"
mkdir -p "$OUT"
"$GODOT" --headless --path . --export-release "Web" "$OUT/index.html"
cp web/favicon.ico "$OUT/favicon.ico"   # pixel-art Earth (tools/make_logo.py)
ls -l "$OUT"

npx --yes netlify-cli@27.20.0 deploy --prod --dir "$OUT" --no-build --message "manual $(git rev-parse --short HEAD)"
