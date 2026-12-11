# Serrania-Marketplace
Marketplace para los artesanos de la sierra norte 

## Seguridad y respaldos

- Matriz de amenazas y CVE: [docs/gestion-amenazas.md](docs/gestion-amenazas.md). Cambios y parches: [CHANGELOG.md](CHANGELOG.md).
- OWASP y guía de pentest autorizado: [docs/ethical-hacking-pentest.md](docs/ethical-hacking-pentest.md).
- Monitoreo, respuesta a incidentes y reporte post-ataque: [docs/unidad-iv-operaciones.md](docs/unidad-iv-operaciones.md).
- Producción requiere `BASE_URL=https://...`, `TRUST_PROXY=1` detrás de un proxy TLS, `FORCE_HTTPS=1` para la API híbrida y claves secretas únicas (`SESSION_SECRET`, `FIELD_ENCRYPTION_KEY`). El proxy TLS debe ser el único acceso público al API. No reutilices claves de desarrollo.
- En una base ya existente, ejecuta `node app/scripts/protect-data.js` con la clave de cifrado configurada y aplica `db/scripts/02_privacy_audit.sql` para cifrar cuentas de cobro y redactar los registros personales antiguos.
- Las contraseñas usan PBKDF2-SHA256 con sal aleatoria; hashes heredados SHA-256 y contraseñas en texto plano se rechazan. Las cuentas antiguas deben restablecer su contraseña antes del despliegue.
- AES-256-GCM cifra los datos; Base64url solo codifica el texto cifrado para almacenarlo y no se considera una protección.
- Los respaldos se generan cifrados con AES-256-GCM y gzip: configura `BACKUP_ENCRYPTION_KEY`, `BACKUP_SECONDARY_DIR` y `BACKUP_OFFSITE_DIR`, y ejecuta `cd app && npm run db:backup`. Programa el comando (por ejemplo, cada 6 horas) en el servidor. Mantén tres copias en al menos dos medios distintos y una fuera del sitio; la aplicación comprueba rutas distintas, pero el operador debe garantizar su separación física y probar `npm run db:restore -- <archivo.srnbackup>` periódicamente.
- Las contraseñas demo de los seeds son `Serrania#2026`; no las uses en producción. Cambia las claves demo antes de exponer una instalación.
- Direcciones eliminadas se borran o anonimizan si están ligadas a pedidos; los registros de auditoría omiten datos personales. La cuenta de cobro se elimina desde el perfil del artesano.


# Creacion de la apu hibrida
