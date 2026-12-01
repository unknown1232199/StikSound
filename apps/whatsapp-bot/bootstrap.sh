#!/usr/bin/env bash
set -euo pipefail

ROOT="/home/container"
APP="$ROOT/apps/whatsapp-bot"
RUNTIME="$ROOT/whatsapp-bot-runtime"
UPSTREAM="https://github.com/DavidRamirez206/whatsapp-sound-sticker-bot.git"
VERSION="v1.2.0"

mkdir -p "$ROOT"
if [ ! -d "$RUNTIME/.git" ]; then
  rm -rf "$RUNTIME"
  git clone --depth 1 --branch "$VERSION" "$UPSTREAM" "$RUNTIME"
else
  git -C "$RUNTIME" fetch --depth 1 origin "refs/tags/$VERSION:refs/tags/$VERSION"
  git -C "$RUNTIME" checkout --force "$VERSION"
fi

node "$APP/patch-allowlist.js" "$RUNTIME/src/bot.js"

cd "$RUNTIME"
npm ci --omit=dev --ignore-scripts --no-audit --no-fund
npm install --no-save --omit=dev --ignore-scripts --no-audit --no-fund ffmpeg-static ffprobe-static

export FFMPEG_PATH="$(node -p "require('ffmpeg-static')")"
export FFPROBE_PATH="$(node -p "require('ffprobe-static').path")"
export SESSION_DIR="$ROOT/whatsapp_session"
export SAVE_OUTPUTS=0
export MAX_PARALLEL_JOBS="${MAX_PARALLEL_JOBS:-1}"

exec node index.js
