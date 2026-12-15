const db = require('../src/db');
const { query } = db;
const { encryptField } = require('../src/services/cryptoService');

async function main() {
  const rows = await query(`SELECT ID, payout_account FROM tb_artisan_profiles
    WHERE payout_account IS NOT NULL AND payout_account NOT LIKE 'enc:v1:%'`);
  for (const row of rows) {
    await query('UPDATE tb_artisan_profiles SET payout_account = ? WHERE ID = ?', [encryptField(row.payout_account), row.ID]);
  }
  console.log(`Cuentas de cobro cifradas: ${rows.length}`);
}

main().catch((error) => { console.error(`[protect-data] ${error.message}`); process.exitCode = 1; })
  .finally(() => db.pool.end());
