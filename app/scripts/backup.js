const fs = require('fs');
const path = require('path');
const { spawn } = require('child_process');
const { once } = require('events');
const { pipeline } = require('stream/promises');
const { createGzip } = require('zlib');
const crypto = require('crypto');
const env = require('../src/config/env');

async function main() {
  const targets = [path.resolve(env.appRoot, '..', 'db', 'backups'), process.env.BACKUP_SECONDARY_DIR, process.env.BACKUP_OFFSITE_DIR];
  if (!process.env.BACKUP_ENCRYPTION_KEY || targets.some((p) => !p)) throw new Error('Configura BACKUP_ENCRYPTION_KEY, BACKUP_SECONDARY_DIR y BACKUP_OFFSITE_DIR.');
  const resolved = targets.map((p) => path.resolve(p));
  if (new Set(resolved).size !== 3) throw new Error('Los tres destinos de respaldo deben ser rutas diferentes.');

  const salt = crypto.randomBytes(16);
  const iv = crypto.randomBytes(12);
  const key = crypto.scryptSync(process.env.BACKUP_ENCRYPTION_KEY, salt, 32);
  const cipher = crypto.createCipheriv('aes-256-gcm', key, iv);
  const stamp = new Date().toISOString().replace(/[:.]/g, '-');
  const name = `${env.db.database}-${stamp}.srnbackup`;
  const primary = path.join(resolved[0], name);
  const temp = `${primary}.tmp`;
  await Promise.all(resolved.map((dir) => fs.promises.mkdir(dir, { recursive: true, mode: 0o700 })));
  const out = fs.createWriteStream(temp, { mode: 0o600 });
  out.write(Buffer.concat([Buffer.from('SRN1'), salt, iv]));

  const dump = spawn('mysqldump', [
    '--single-transaction', '--routines', '--triggers', '--hex-blob',
    '--host', env.db.host, '--port', String(env.db.port), '--user', env.db.user, env.db.database
  ], { env: { ...process.env, MYSQL_PWD: env.db.password }, stdio: ['ignore', 'pipe', 'inherit'] });
  const completed = once(dump, 'close').then(([code]) => { if (code !== 0) throw new Error(`mysqldump terminó con código ${code}`); });
  await pipeline(dump.stdout, createGzip(), cipher, out);
  await completed;
  await fs.promises.appendFile(temp, cipher.getAuthTag());
  await fs.promises.rename(temp, primary);
  await Promise.all(resolved.slice(1).map((dir) => fs.promises.copyFile(primary, path.join(dir, name))));
  console.log(`Respaldo cifrado creado en 3 destinos: ${name}`);
}

main().catch((error) => { console.error(`[backup] ${error.message}`); process.exitCode = 1; });
