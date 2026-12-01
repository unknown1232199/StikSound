#!/usr/bin/env bash
set -euo pipefail

ROOT="/home/container"
APP="$ROOT/apps/whatsapp-bot"
RUNTIME="$APP/vendor"
DEPS_MARKER="$ROOT/.stiksound-whatsapp-deps"

if [ ! -f "$RUNTIME/package.json" ] || [ ! -f "$RUNTIME/index.js" ] || [ ! -f "$RUNTIME/src/bot.js" ]; then
  echo "Vendored WhatsApp bot files are missing. Deploy the repository's GitHub Actions sync first."
  exit 1
fi

node "$APP/patch-allowlist.js" "$RUNTIME/src/bot.js"

cd "$RUNTIME"

node -e '
const fs = require("node:fs");
const file = "package.json";
const pkg = JSON.parse(fs.readFileSync(file, "utf8"));
pkg.allowScripts = { ...(pkg.allowScripts || {}), "@whiskeysockets/baileys@7.0.0-rc14": true, "protobufjs@7.6.6": true, "ffmpeg-static@5.3.0": true };
fs.writeFileSync(file, JSON.stringify(pkg, null, 2) + "\n");
'

FINGERPRINT="$(node -p "process.versions.node.split('.')[0]")-$(sha256sum package.json package-lock.json | sha256sum | cut -d' ' -f1)"
FFMPEG_BIN=""
FFPROBE_BIN=""
if [ -d node_modules ]; then
  FFMPEG_BIN="$(node -e "try { process.stdout.write(require('ffmpeg-static') || '') } catch {}")"
  FFPROBE_BIN="$(node -e "try { process.stdout.write(require('ffprobe-static').path || '') } catch {}")"
fi

if [ ! -d node_modules ] || [ ! -f "$DEPS_MARKER" ] || [ "$(cat "$DEPS_MARKER")" != "$FINGERPRINT" ]; then
  echo "Installing WhatsApp bot production dependencies..."
  npm ci --omit=dev --ignore-scripts --no-audit --no-fund
fi

if [ -z "$FFMPEG_BIN" ] || [ ! -x "$FFMPEG_BIN" ] || [ -z "$FFPROBE_BIN" ] || [ ! -x "$FFPROBE_BIN" ]; then
  echo "Installing FFmpeg and FFprobe binaries..."
  npm rebuild --foreground-scripts @whiskeysockets/baileys protobufjs ffmpeg-static ffprobe-static
fi

FFMPEG_BIN="$(node -e "process.stdout.write(require('ffmpeg-static') || '')")"
FFPROBE_BIN="$(node -e "process.stdout.write(require('ffprobe-static').path || '')")"
if [ -z "$FFMPEG_BIN" ] || [ ! -x "$FFMPEG_BIN" ] || [ -z "$FFPROBE_BIN" ] || [ ! -x "$FFPROBE_BIN" ]; then
  echo "FFmpeg/FFprobe binaries are missing after installation."
  exit 1
fi
printf '%s' "$FINGERPRINT" > "$DEPS_MARKER"

export FFMPEG_PATH="$FFMPEG_BIN"
export FFPROBE_PATH="$FFPROBE_BIN"
export SESSION_DIR="$ROOT/whatsapp_session"
export SAVE_OUTPUTS=0
export MAX_PARALLEL_JOBS="${MAX_PARALLEL_JOBS:-1}"

exec node index.js
