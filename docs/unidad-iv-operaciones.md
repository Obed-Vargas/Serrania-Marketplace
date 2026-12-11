# Unidad IV — Herramientas de análisis y reporteo

Procedimiento operativo de Serranía Marketplace. El sistema registra y muestra eventos; el responsable de operación realiza la vigilancia y activa este procedimiento. No se afirma que exista alertamiento automático externo.

## Monitoreo de sistemas y vigilancia continua

1. Al iniciar, el servidor web verifica la conexión con MySQL y registra éxito o error en consola: [server.js](../app/src/server.js#L5).
2. La API expone `/health` y comprueba PostgreSQL y MongoDB: [main.py](../API/api/app/main.py#L30).
3. El operador revisa cada jornada `/admin/seguridad` (intentos fallidos y agrupación por IP) y `/admin/bitacora` (eventos de aplicación y base de datos): [admin.js](../app/src/routes/admin.js#L231).
4. Ante indisponibilidad o incremento de fallos, registrar hora, servicio, síntoma y responsable en el informe de incidente de abajo. Las alertas automáticas externas deben configurarse en el entorno de despliegue.

## Estrategia de defensa y respuesta ante incidentes

1. **Detectar y registrar:** anotar hora local y UTC, alerta, sistemas y cuentas posiblemente afectadas; guardar capturas y exportar logs relevantes sin editarlos.
2. **Clasificar:** P1 si hay acceso confirmado a cuentas/datos o caída general; P2 si hay actividad sospechosa repetida o degradación parcial; P3 para eventos aislados sin impacto confirmado.
3. **Contener:** revocar sesiones o deshabilitar las cuentas afectadas; bloquear el origen en el proxy/firewall; aislar solo el componente comprometido. No borrar logs ni evidencia.
4. **Erradicar y recuperar:** corregir la causa, rotar credenciales/secretos comprometidos, desplegar parche revisado y restaurar desde respaldo cifrado si hace falta. Validar `/health`, acceso por roles y flujos críticos.
5. **Cerrar:** completar el reporte post-incidente, asignar responsables y fechas a acciones pendientes, y actualizar la matriz de riesgos y el changelog.

## Reporte y comunicación post-ataque

Guardar un reporte interno con: ID y severidad; fechas de detección, contención y recuperación; sistemas/datos posiblemente afectados; evidencia y logs preservados; causa confirmada o hipótesis; acciones tomadas; impacto conocido y desconocido; recuperación validada; tareas, responsables y vencimientos. Separar hechos confirmados de hipótesis.

Comunicar primero al responsable del sistema y a la dirección por el canal interno aprobado. Si puede haber datos de usuarios afectados, preparar un aviso claro con qué ocurrió, qué información podría estar involucrada, qué medidas se tomaron y cómo pedir ayuda; dirección autoriza el envío por el canal oficial. No divulgar secretos, datos de terceros ni conclusiones no verificadas.

### Plantilla de informe

```text
ID / severidad:
Detectado (hora local y UTC) / reportado por:
Sistemas y periodo afectados:
Hechos confirmados / hipótesis:
Impacto conocido / por confirmar:
Evidencia preservada y ubicación:
Contención / corrección / recuperación:
Validaciones posteriores:
Comunicaciones aprobadas y fecha:
Acciones pendientes — responsable — fecha límite:
Matriz de riesgos y changelog actualizados: sí/no
```
