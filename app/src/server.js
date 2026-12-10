const app = require('./app');
const env = require('./config/env');
const db = require('./db');

async function start() {
  try {
    await db.health();
    console.log(`[db] Conexión establecida con ${env.db.database} en ${env.db.host}:${env.db.port}`);
  } catch (error) {
    console.error('[db] No fue posible conectar a MySQL:', error.message);
    console.error('     Revisa app/.env y ejecuta db/scripts/init_local_mysql.ps1 si usas el entorno local.');
    process.exit(1);
  }

  app.listen(env.port, () => {
    console.log(`\n  serrania_marketplace_db`);
    console.log(`  http://localhost:${env.port}\n`);
  });
}

process.on('unhandledRejection', (reason) => console.error('[unhandledRejection]', reason));
process.on('uncaughtException', (error) => console.error('[uncaughtException]', error));

start();
