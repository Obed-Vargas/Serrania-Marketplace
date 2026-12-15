const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');
const { pipeline } = require('stream/promises');
const { createGunzip } = require('zlib');
const crypto = require('crypto');
const env = require('../src/config/env');

async function main() {
  const backup = process.argv[2];
  if (!backup || !process.env.BACKUP_ENCRYPTION_KEY) throw new Error('Uso: npm run db:restore -- <archivo.srnbackup> (configura BACKUP_ENCRYPTION_KEY).');
  const file = path.resolve(backup);
  const size = (await fs.promises.stat(file)).size;
  if (size < 52) throw new Error('Respaldo inválido.');
  const fd = await fs.promises.open(file, 'r');
  const head = Buffer.alloc(32);
  const tail = Buffer.alloc(16);
  await fd.read(head, 0, 32, 0);
  await fd.read(tail, 0, 16, size - 16);
  await fd.close();
  if (head.toString('ascii', 0, 4) !== 'SRN1') throw new Error('Formato de respaldo no reconocido.');

  const key = crypto.scryptSync(process.env.BACKUP_ENCRYPTION_KEY, head.subarray(4, 20), 32);
  const decipher = crypto.createDecipheriv('aes-256-gcm', key, head.subarray(20, 32));
  decipher.setAuthTag(tail);
  const temp = path.join(os.tmpdir(), `serrania-restore-${crypto.randomUUID()}.gz`);
  try {
    await pipeline(fs.createReadStream(file, { start: 32, end: size - 17 }), decipher, fs.createWriteStream(temp, { mode: 0o600, flags: 'wx' }));
    const mysql = spawn('mysql', ['--host', env.db.host, '--port', String(env.db.port), '--user', env.db.user, env.db.database], {
      env: { ...process.env, MYSQL_PWD: env.db.password }, stdio: ['pipe', 'inherit', 'inherit']
    });
    const exited = new Promise((resolve, reject) => {
      mysql.once('error', reject);
      mysql.once('close', (code) => code === 0 ? resolve() : reject(new Error(`mysql terminó con código ${code}`)));
    });
    await Promise.all([pipeline(fs.createReadStream(temp), createGunzip(), mysql.stdin), exited]);
    console.log(`Respaldo restaurado: ${path.basename(file)}`);
  } finally {
    await fs.promises.rm(temp, { force: true });
  }
}

main().catch((error) => { console.error(`[restore] ${error.message}`); process.exitCode = 1; });
