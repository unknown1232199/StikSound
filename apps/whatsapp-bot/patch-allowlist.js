'use strict';

const fs = require('node:fs');
const file = process.argv[2];
if (!file) throw new Error('Usage: node patch-allowlist.js /path/to/src/bot.js');

let source = fs.readFileSync(file, 'utf8');
const marker = '/* STIKSOUND_PRIVATE_ALLOWLIST */';
if (source.includes(marker)) {
  console.log('Private sender allowlist already installed.');
  process.exit(0);
}

const anchor = '        if (!message || !message.message || !message.key) return;';
if (!source.includes(anchor)) {
  throw new Error('Upstream bot handler changed; refusing to start without the privacy allowlist.');
}

const guard = `${anchor}
        ${marker}
        const allowedNumbers = new Set(
            (process.env.ALLOWED_NUMBERS || '')
                .split(',')
                .map((value) => value.replace(/\\D/g, ''))
                .filter(Boolean)
        );
        const senderJid = message.key.participantAlt || message.key.remoteJidAlt ||
            message.key.participant || message.key.remoteJid || '';
        const senderNumber = String(senderJid).split('@')[0].split(':')[0].replace(/\\D/g, '');
        if (allowedNumbers.size === 0 || !allowedNumbers.has(senderNumber)) return;`;

source = source.replace(anchor, guard);
fs.writeFileSync(file, source);
console.log('Private sender allowlist installed.');
