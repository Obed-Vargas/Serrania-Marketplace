# Unidad II — Gestión de amenazas cibernéticas

Evaluación inicial cualitativa para Serranía Marketplace. La probabilidad es una estimación (1 rara, 5 muy probable); el impacto va de 1 menor a 5 crítico. **Riesgo = probabilidad × impacto**: 1–4 bajo, 5–9 medio, 10–16 alto y 17–25 crítico. Revalidar trimestralmente y después de incidentes o cambios relevantes.

| Amenaza / activo | Prob. | Impacto | Riesgo | Controles y evidencia | Tratamiento pendiente |
|---|---:|---:|---:|---|---|
| Fuerza bruta/robo de cuentas de clientes y administradores | 4 | 4 | **16 Alto** | Límite de login y bloqueo por intentos; [security.js](../app/src/middleware/security.js), [auditService.js](../app/src/services/auditService.js) | Alertar al responsable ante picos; evaluar MFA para administración. |
| Acceso indebido a pedidos, perfiles o datos personales | 3 | 5 | **15 Alto** | Middleware de autenticación/roles: [auth.js](../app/src/middleware/auth.js); auditoría: [auditService.js](../app/src/services/auditService.js) | Revisar permisos en cada cambio de rutas y registrar revisiones. |
| Caída o pérdida de la base de datos | 3 | 5 | **15 Alto** | Respaldos cifrados y restauración: [backup.js](../app/scripts/backup.js), [restore.js](../app/scripts/restore.js) | Programar ejecuciones, separar medios y documentar pruebas de restauración. |
| Vulnerabilidad conocida en dependencias Node/Python | 3 | 4 | **12 Alto** | Escaneo automatizado en CI, actualizaciones Dependabot y comando `npm run audit:deps`; configuración en `.github/` | Corregir hallazgos según severidad y anotar resolución en el changelog. |
| Inyección o manipulación de datos | 2 | 5 | **10 Alto** | Consultas parametrizadas y validaciones en rutas/servicios | Revisar entradas y consultas en el análisis de cada cambio. |
| Exposición de datos durante transmisión | 2 | 5 | **10 Alto** | Redirección HTTPS y cookies seguras en producción; [app.js](../app/src/app.js), proxy HTTPS exigido en [env.js](../app/src/config/env.js) | Mantener TLS válido y verificar que el API solo sea accesible tras el proxy TLS. |

Estos valores son la evaluación base del proyecto, no estadísticas de incidentes ni un análisis externo. Actualizar puntuaciones, responsable y fecha en revisiones futuras.

## Revisión de dependencias y CVE

- Node: `cd app && npm ci && npm run audit:deps` (usa `package-lock.json`).
- Python: `pip-audit -r API/api/requirements.txt`.
- GitHub Actions ejecuta ambas revisiones en cambios y semanalmente; Dependabot propone actualizaciones para npm, pip y Docker. Un resultado con vulnerabilidades moderadas o mayores debe generar una corrección o una excepción documentada con responsable y fecha límite.

## Registro y monitoreo

La aplicación guarda accesos y resultados de login en `tb_access_logs` y `tb_login_attempts`; el panel administrativo los muestra en Bitácora y Seguridad. Revisar fallos agrupados por IP a diario y conservar la evidencia según la política interna.

## Mantenimiento y parches

Registrar cada actualización en [CHANGELOG.md](../CHANGELOG.md): fecha, componentes/versión, CVE o motivo, cambio, responsable y resultado de verificación. Revisar semanalmente alertas de dependencias y aplicar parches críticos con prioridad.
