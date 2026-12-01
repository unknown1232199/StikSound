# StikSound WhatsApp sound-sticker bot

This folder deploys the private WhatsApp sound-sticker bot alongside the StikSound monorepo. It does not modify the web, desktop, extension, or CLI workspaces.

## Runtime

The deploy script checks out the pinned upstream bot release into an ignored runtime folder, applies the local sender allowlist patch, installs production dependencies, and starts the bot.

- Trigger: send a video with caption `!a`.
- Output: animated WhatsApp sticker with synchronized audio.
- Temporary media is deleted after each job (`SAVE_OUTPUTS=0`).
- Only phone numbers listed in `ALLOWED_NUMBERS` are processed. An empty list rejects everyone.
- Session data is private and must never be committed or shared.

The upstream implementation uses an unofficial WhatsApp Web client. It may break or result in account restrictions; use a secondary number.

## Wispbyte environment

Set these environment variables in the server:

- `ALLOWED_NUMBERS`: comma-separated sender phone numbers with country code, digits only (Argentina example format: `54911...`). Include your main number, your mother's and your sister's.
- `COMMAND=!a`
- `MAX_SECONDS=25`
- `MAX_PARALLEL_JOBS=1`
- `SAVE_OUTPUTS=0`
- `SESSION_DIR=/home/container/whatsapp_session`

Do not put QR codes, pairing codes, or session files in GitHub.
