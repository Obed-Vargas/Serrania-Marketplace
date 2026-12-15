-- =====================================================================
--  SERRANÍA MARKETPLACE · Capa de seguridad de la aplicación
--  Complementa el esquema base (db/seeds/serrania_marketplace_db.sql)
--  MySQL 8.0+
--
--  Contenido:
--    * tb_access_logs      Registro de accesos y eventos de la app
--    * tb_login_attempts   Intentos de inicio de sesión (anti fuerza bruta)
--    * tb_app_settings     Parámetros operativos de la plataforma
--    * sessions            Sesiones persistentes (express-mysql-session)
-- =====================================================================

USE `db_serrania_marketplace`;

CREATE TABLE IF NOT EXISTS `tb_access_logs` (
  `ID` bigint unsigned NOT NULL AUTO_INCREMENT,
  `user_ID` int unsigned DEFAULT NULL,
  `email` varchar(100) DEFAULT NULL,
  `action` varchar(60) NOT NULL,
  `entity` varchar(60) DEFAULT NULL,
  `entity_ID` varchar(40) DEFAULT NULL,
  `result` enum('Exito','Fallo','Advertencia') NOT NULL DEFAULT 'Exito',
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` varchar(255) DEFAULT NULL,
  `detail` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  KEY `idx_access_logs_user` (`user_ID`),
  KEY `idx_access_logs_action_date` (`action`, `created_at`),
  KEY `idx_access_logs_created` (`created_at`),
  CONSTRAINT `fk_access_logs_user` FOREIGN KEY (`user_ID`) REFERENCES `tb_users` (`ID`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='Bitácora de eventos de la aplicación (login, CRUD, compras, seguridad)';

CREATE TABLE IF NOT EXISTS `tb_login_attempts` (
  `ID` bigint unsigned NOT NULL AUTO_INCREMENT,
  `email` varchar(100) NOT NULL,
  `ip_address` varchar(45) NOT NULL,
  `success` bit(1) NOT NULL DEFAULT b'0',
  `attempted_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  KEY `idx_login_attempts_email_date` (`email`, `attempted_at`),
  KEY `idx_login_attempts_ip_date` (`ip_address`, `attempted_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='Intentos de autenticación para detección de fuerza bruta';

CREATE TABLE IF NOT EXISTS `tb_app_settings` (
  `setting_key` varchar(60) NOT NULL,
  `setting_value` varchar(255) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`setting_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='Parámetros de operación (comisión, umbrales, etc.)';

CREATE TABLE IF NOT EXISTS `sessions` (
  `session_id` varchar(128) COLLATE utf8mb4_bin NOT NULL,
  `expires` int unsigned NOT NULL,
  `data` mediumtext COLLATE utf8mb4_bin,
  PRIMARY KEY (`session_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin
  COMMENT='Sesiones de la aplicación (express-mysql-session)';

INSERT INTO `tb_app_settings` (`setting_key`, `setting_value`, `description`) VALUES
  ('commission_default', '8.00', 'Comisión base de la plataforma (%)'),
  ('free_shipping_from', '1500.00', 'Envío gratis a partir de este subtotal (MXN)'),
  ('max_login_attempts', '5', 'Intentos fallidos antes de bloquear el acceso'),
  ('lockout_minutes', '15', 'Minutos de bloqueo por fuerza bruta'),
  ('support_email', 'hola@serrania.mx', 'Correo de atención a artesanos y clientes')
ON DUPLICATE KEY UPDATE `setting_value` = VALUES(`setting_value`);

-- Dirección interna del centro de acopio (respaldo logístico cuando un taller
-- todavía no captura su dirección). Pertenece a la cuenta administradora.
INSERT INTO `tb_user_addresses`
  (`ID`, `user_ID`, `region_ID`, `address_type`, `street`, `ext_number`, `neighborhood`, `postal_code`, `reference_notes`, `is_default`)
VALUES
  (12, 1, 6, 'Taller/Recolección', 'Centro de acopio Serranía', 'S/N', 'Centro', '73080',
   'Punto interno de consolidación logística', 1)
ON DUPLICATE KEY UPDATE `street` = VALUES(`street`);
