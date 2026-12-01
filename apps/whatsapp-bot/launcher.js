'use strict';

const { spawnSync } = require('node:child_process');
const path = require('node:path');

const script = path.join(__dirname, 'bootstrap.sh');
const result = spawnSync('bash', [script], { stdio: 'inherit', env: process.env });
if (result.error) {
  console.error('Could not start the WhatsApp bot:', result.error.message);
  process.exit(1);
}
process.exit(result.status === null ? 1 : result.status);
