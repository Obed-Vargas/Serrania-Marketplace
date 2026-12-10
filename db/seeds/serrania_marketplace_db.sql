-- =====================================================================
--  SERRANÍA MARKETPLACE  -  Marketplace para Artesanos de la Sierra Norte de Puebla
--  Equipo BitMasters  |  UTXJ  |  Formulación de Proyectos de Tecnología (7° B)
--  Motor: MySQL 8.0+ (InnoDB, utf8mb4)
--
--  Contenido:
--    * 1 tabla de bitácora  (tb_logs)
--    * 24 tablas de negocio (tbc_ catálogos, tb_ principales, tbd_ detalle/pivote)
--    * 72 triggers  (3 por tabla: AFTER INSERT / UPDATE / DELETE -> tb_logs)
--    * 24 vistas de trazabilidad (vw_trazabilidad_<tabla>, una por tabla)
--    * Datos de prueba ficticios (al insertarse, los triggers llenan tb_logs)
--
--  Convenciones (igual que el ejemplo db_test_7b):
--    ID, status bit(1), creation_date, last_update; operaciones: Create/Update/Delete.
--  Cómo ejecutar:  mysql --default-character-set=utf8mb4 -u root -p < serrania_marketplace_db.sql
--                  (o abrir el archivo en MySQL Workbench y ejecutarlo completo)
-- =====================================================================

DROP DATABASE IF EXISTS `db_serrania_marketplace`;
CREATE DATABASE `db_serrania_marketplace` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE `db_serrania_marketplace`;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ---------------------------------------------------------------------
-- 1. BITÁCORA CENTRAL
-- ---------------------------------------------------------------------

DROP TABLE IF EXISTS `tb_logs`;
CREATE TABLE `tb_logs` (
  `ID` int NOT NULL AUTO_INCREMENT,
  `table_name` varchar(80) NOT NULL,
  `table_operation` enum('Create','Read','Update','Delete') DEFAULT NULL,
  `db_users` varchar(80) NOT NULL,
  `operation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `table_description` mediumtext NOT NULL,
  `operation_status` bit(1) DEFAULT b'1',
  PRIMARY KEY (`ID`),
  KEY `idx_logs_table_date` (`table_name`, `operation_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Bitácora central de operaciones (alimentada por triggers)';

-- ---------------------------------------------------------------------
-- 2. CATÁLOGOS (tbc_)
-- ---------------------------------------------------------------------

DROP TABLE IF EXISTS `tbc_roles`;
CREATE TABLE `tbc_roles` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(40) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_roles_name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Catálogo de roles (Administrador, Artesano, Cliente)';

DROP TABLE IF EXISTS `tbc_regions`;
CREATE TABLE `tbc_regions` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(100) NOT NULL,
  `state` varchar(60) NOT NULL DEFAULT 'Puebla',
  `region_type` enum('Municipio','Comunidad','Centro de acopio','Ciudad destino') NOT NULL DEFAULT 'Municipio',
  `latitude` decimal(9,6) DEFAULT NULL,
  `longitude` decimal(9,6) DEFAULT NULL,
  `is_collection_hub` bit(1) NOT NULL DEFAULT b'0',
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_regions_name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Catálogo de municipios, comunidades, centros de acopio y ciudades destino';

DROP TABLE IF EXISTS `tbc_categories`;
CREATE TABLE `tbc_categories` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(120) NOT NULL,
  `description` text DEFAULT NULL,
  `sup_id_category` int unsigned DEFAULT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_categories_name` (`name`),
  KEY `idx_categories_sup_id_category` (`sup_id_category`),
  CONSTRAINT `fk_categories_sup_id_category` FOREIGN KEY (`sup_id_category`) REFERENCES `tbc_categories` (`ID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Catálogo jerárquico de categorías de artesanías';

DROP TABLE IF EXISTS `tbc_craft_techniques`;
CREATE TABLE `tbc_craft_techniques` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(120) NOT NULL,
  `description` text DEFAULT NULL,
  `main_material` varchar(120) DEFAULT NULL,
  `origin_region_ID` int unsigned DEFAULT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_craft_techniques_name` (`name`),
  KEY `idx_craft_techniques_origin_region_ID` (`origin_region_ID`),
  CONSTRAINT `fk_craft_techniques_origin_region_ID` FOREIGN KEY (`origin_region_ID`) REFERENCES `tbc_regions` (`ID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Catálogo de técnicas artesanales tradicionales';

DROP TABLE IF EXISTS `tbc_payment_methods_types`;
CREATE TABLE `tbc_payment_methods_types` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(80) NOT NULL,
  `code` varchar(30) NOT NULL,
  `is_cash` bit(1) NOT NULL DEFAULT b'0',
  `description` varchar(255) DEFAULT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_payment_methods_types_name` (`name`),
  UNIQUE KEY `uq_payment_methods_types_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Catálogo de métodos de pago aceptados (tarjeta, OXXO Pay, SPEI, wallet)';

DROP TABLE IF EXISTS `tbc_shipping_carriers`;
CREATE TABLE `tbc_shipping_carriers` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(100) NOT NULL,
  `carrier_type` enum('Nacional','Local','Recolección propia') NOT NULL DEFAULT 'Nacional',
  `contact_phone` varchar(20) DEFAULT NULL,
  `api_available` bit(1) NOT NULL DEFAULT b'0',
  `base_rate` decimal(10,2) NOT NULL DEFAULT '0.00',
  `rate_per_kg` decimal(10,2) NOT NULL DEFAULT '0.00',
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_shipping_carriers_name` (`name`),
  CONSTRAINT `chk_shipping_carriers_1` CHECK (base_rate >= 0),
  CONSTRAINT `chk_shipping_carriers_2` CHECK (rate_per_kg >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Catálogo de paqueterías y operadores logísticos';

-- ---------------------------------------------------------------------
-- 3. TABLAS PRINCIPALES Y DE DETALLE (tb_ / tbd_)
-- ---------------------------------------------------------------------

DROP TABLE IF EXISTS `tb_users`;
CREATE TABLE `tb_users` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `email` varchar(100) NOT NULL,
  `nick` varchar(50) NOT NULL,
  `password` varchar(255) NOT NULL,
  `role_ID` int unsigned NOT NULL,
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  `last_login` datetime DEFAULT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_users_email` (`email`),
  UNIQUE KEY `uq_users_nick` (`nick`),
  KEY `idx_users_role_ID` (`role_ID`),
  CONSTRAINT `fk_users_role_ID` FOREIGN KEY (`role_ID`) REFERENCES `tbc_roles` (`ID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Cuentas de acceso (artesanos, clientes y administradores)';

DROP TABLE IF EXISTS `tb_people`;
CREATE TABLE `tb_people` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `user_ID` int unsigned NOT NULL,
  `first_name` varchar(80) NOT NULL,
  `last_name` varchar(80) NOT NULL,
  `second_last_name` varchar(80) DEFAULT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `birth_date` date DEFAULT NULL,
  `native_language` varchar(60) DEFAULT NULL,
  `prefers_large_text` bit(1) NOT NULL DEFAULT b'0',
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_people_user_ID` (`user_ID`),
  CONSTRAINT `fk_people_user_ID` FOREIGN KEY (`user_ID`) REFERENCES `tb_users` (`ID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Datos personales y de accesibilidad del usuario';

DROP TABLE IF EXISTS `tb_user_addresses`;
CREATE TABLE `tb_user_addresses` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `user_ID` int unsigned NOT NULL,
  `region_ID` int unsigned NOT NULL,
  `address_type` enum('Envío','Facturación','Taller/Recolección') NOT NULL DEFAULT 'Envío',
  `street` varchar(150) NOT NULL,
  `ext_number` varchar(20) NOT NULL,
  `int_number` varchar(20) DEFAULT NULL,
  `neighborhood` varchar(120) NOT NULL,
  `postal_code` varchar(10) NOT NULL,
  `reference_notes` text DEFAULT NULL,
  `is_default` bit(1) NOT NULL DEFAULT b'0',
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  KEY `idx_user_addresses_user_ID` (`user_ID`),
  KEY `idx_user_addresses_region_ID` (`region_ID`),
  CONSTRAINT `fk_user_addresses_user_ID` FOREIGN KEY (`user_ID`) REFERENCES `tb_users` (`ID`),
  CONSTRAINT `fk_user_addresses_region_ID` FOREIGN KEY (`region_ID`) REFERENCES `tbc_regions` (`ID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Direcciones de envío, facturación y taller/recolección';

DROP TABLE IF EXISTS `tb_artisan_profiles`;
CREATE TABLE `tb_artisan_profiles` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `user_ID` int unsigned NOT NULL,
  `region_ID` int unsigned NOT NULL,
  `workshop_name` varchar(150) NOT NULL,
  `biography` text NOT NULL,
  `cultural_story` text DEFAULT NULL,
  `profile_photo_url` varchar(500) DEFAULT NULL,
  `commission_percent` decimal(5,2) NOT NULL DEFAULT '8.00',
  `payout_method` enum('Transferencia SPEI','Retiro en efectivo','OXXO') NOT NULL DEFAULT 'Transferencia SPEI',
  `payout_account` varchar(30) DEFAULT NULL,
  `verified` bit(1) NOT NULL DEFAULT b'0',
  `verification_date` datetime DEFAULT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_artisan_profiles_user_ID` (`user_ID`),
  KEY `idx_artisan_profiles_region_ID` (`region_ID`),
  CONSTRAINT `fk_artisan_profiles_user_ID` FOREIGN KEY (`user_ID`) REFERENCES `tb_users` (`ID`),
  CONSTRAINT `fk_artisan_profiles_region_ID` FOREIGN KEY (`region_ID`) REFERENCES `tbc_regions` (`ID`),
  CONSTRAINT `chk_artisan_profiles_1` CHECK (commission_percent BETWEEN 0 AND 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Perfil comercial y cultural del artesano (taller, comisión, forma de cobro)';

DROP TABLE IF EXISTS `tb_products`;
CREATE TABLE `tb_products` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `artisan_ID` int unsigned NOT NULL,
  `sku` varchar(40) NOT NULL,
  `name` varchar(150) NOT NULL,
  `description` text NOT NULL,
  `price` decimal(12,2) NOT NULL,
  `stock` int unsigned NOT NULL DEFAULT 0,
  `weight_kg` decimal(8,3) NOT NULL DEFAULT '0.500',
  `dimensions_cm` varchar(40) DEFAULT NULL,
  `materials` varchar(255) DEFAULT NULL,
  `publication_status` enum('Borrador','Publicado','Pausado','Agotado') NOT NULL DEFAULT 'Borrador',
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_products_sku` (`sku`),
  KEY `idx_products_artisan_ID` (`artisan_ID`),
  CONSTRAINT `fk_products_artisan_ID` FOREIGN KEY (`artisan_ID`) REFERENCES `tb_artisan_profiles` (`ID`),
  CONSTRAINT `chk_products_1` CHECK (price > 0),
  CONSTRAINT `chk_products_2` CHECK (weight_kg > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Productos artesanales publicados por los artesanos (incluye borradores)';

DROP TABLE IF EXISTS `tbd_products_categories`;
CREATE TABLE `tbd_products_categories` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `product_ID` int unsigned NOT NULL,
  `category_ID` int unsigned NOT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_products_categories_product_ID_category_ID` (`product_ID`, `category_ID`),
  KEY `idx_products_categories_category_ID` (`category_ID`),
  CONSTRAINT `fk_products_categories_product_ID` FOREIGN KEY (`product_ID`) REFERENCES `tb_products` (`ID`),
  CONSTRAINT `fk_products_categories_category_ID` FOREIGN KEY (`category_ID`) REFERENCES `tbc_categories` (`ID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Categorías asignadas a cada producto';

DROP TABLE IF EXISTS `tb_product_images`;
CREATE TABLE `tb_product_images` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `product_ID` int unsigned NOT NULL,
  `image_url` varchar(500) NOT NULL,
  `alt_text` varchar(200) DEFAULT NULL,
  `is_main` bit(1) NOT NULL DEFAULT b'0',
  `sort_order` tinyint unsigned NOT NULL DEFAULT 0,
  `file_size_kb` int unsigned DEFAULT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  KEY `idx_product_images_product_ID` (`product_ID`),
  CONSTRAINT `fk_product_images_product_ID` FOREIGN KEY (`product_ID`) REFERENCES `tb_products` (`ID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Fotografías optimizadas de cada producto';

DROP TABLE IF EXISTS `tb_authenticity_certificates`;
CREATE TABLE `tb_authenticity_certificates` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `product_ID` int unsigned NOT NULL,
  `technique_ID` int unsigned NOT NULL,
  `qr_code` varchar(64) NOT NULL,
  `qr_url` varchar(255) NOT NULL,
  `creator_story` text NOT NULL,
  `collective_property_notice` varchar(255) DEFAULT NULL,
  `issue_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_authenticity_certificates_product_ID` (`product_ID`),
  UNIQUE KEY `uq_authenticity_certificates_qr_code` (`qr_code`),
  KEY `idx_authenticity_certificates_technique_ID` (`technique_ID`),
  CONSTRAINT `fk_authenticity_certificates_product_ID` FOREIGN KEY (`product_ID`) REFERENCES `tb_products` (`ID`),
  CONSTRAINT `fk_authenticity_certificates_technique_ID` FOREIGN KEY (`technique_ID`) REFERENCES `tbc_craft_techniques` (`ID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Ficha digital con código QR único por pieza';

DROP TABLE IF EXISTS `tb_carts`;
CREATE TABLE `tb_carts` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `user_ID` int unsigned NOT NULL,
  `cart_status` enum('Activo','Convertido','Abandonado') NOT NULL DEFAULT 'Activo',
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  KEY `idx_carts_user_ID` (`user_ID`),
  CONSTRAINT `fk_carts_user_ID` FOREIGN KEY (`user_ID`) REFERENCES `tb_users` (`ID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Carritos de compra de los clientes';

DROP TABLE IF EXISTS `tbd_cart_items`;
CREATE TABLE `tbd_cart_items` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `cart_ID` int unsigned NOT NULL,
  `product_ID` int unsigned NOT NULL,
  `quantity` int unsigned NOT NULL,
  `unit_price` decimal(12,2) NOT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_cart_items_cart_ID_product_ID` (`cart_ID`, `product_ID`),
  KEY `idx_cart_items_product_ID` (`product_ID`),
  CONSTRAINT `fk_cart_items_cart_ID` FOREIGN KEY (`cart_ID`) REFERENCES `tb_carts` (`ID`),
  CONSTRAINT `fk_cart_items_product_ID` FOREIGN KEY (`product_ID`) REFERENCES `tb_products` (`ID`),
  CONSTRAINT `chk_cart_items_1` CHECK (quantity > 0),
  CONSTRAINT `chk_cart_items_2` CHECK (unit_price >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Productos agregados a cada carrito';

DROP TABLE IF EXISTS `tb_orders`;
CREATE TABLE `tb_orders` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `buyer_ID` int unsigned NOT NULL,
  `shipping_address_ID` int unsigned NOT NULL,
  `subtotal` decimal(12,2) NOT NULL DEFAULT '0.00',
  `shipping_total` decimal(12,2) NOT NULL DEFAULT '0.00',
  `commission_total` decimal(12,2) NOT NULL DEFAULT '0.00',
  `total` decimal(12,2) NOT NULL DEFAULT '0.00',
  `order_status` enum('Pendiente de pago','Pagado','En preparación','Enviado','Entregado','Cancelado','Devuelto') NOT NULL DEFAULT 'Pendiente de pago',
  `notes` text DEFAULT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  KEY `idx_orders_buyer_ID` (`buyer_ID`),
  KEY `idx_orders_shipping_address_ID` (`shipping_address_ID`),
  CONSTRAINT `fk_orders_buyer_ID` FOREIGN KEY (`buyer_ID`) REFERENCES `tb_users` (`ID`),
  CONSTRAINT `fk_orders_shipping_address_ID` FOREIGN KEY (`shipping_address_ID`) REFERENCES `tb_user_addresses` (`ID`),
  CONSTRAINT `chk_orders_1` CHECK (subtotal >= 0),
  CONSTRAINT `chk_orders_2` CHECK (shipping_total >= 0),
  CONSTRAINT `chk_orders_3` CHECK (commission_total >= 0),
  CONSTRAINT `chk_orders_4` CHECK (total >= 0),
  CONSTRAINT `chk_orders_5` CHECK (ROUND(total, 2) = ROUND(subtotal + shipping_total, 2))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Pedidos de compra confirmados por los clientes';

DROP TABLE IF EXISTS `tbd_order_items`;
CREATE TABLE `tbd_order_items` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `order_ID` int unsigned NOT NULL,
  `product_ID` int unsigned NOT NULL,
  `artisan_ID` int unsigned NOT NULL,
  `quantity` int unsigned NOT NULL,
  `unit_price` decimal(12,2) NOT NULL,
  `commission_percent` decimal(5,2) NOT NULL DEFAULT '0.00',
  `commission_amount` decimal(12,2) NOT NULL DEFAULT '0.00',
  `item_status` enum('Pendiente','Aceptado','Preparando','Enviado','Entregado','Cancelado') NOT NULL DEFAULT 'Pendiente',
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  KEY `idx_order_items_order_ID` (`order_ID`),
  KEY `idx_order_items_product_ID` (`product_ID`),
  KEY `idx_order_items_artisan_ID` (`artisan_ID`),
  CONSTRAINT `fk_order_items_order_ID` FOREIGN KEY (`order_ID`) REFERENCES `tb_orders` (`ID`),
  CONSTRAINT `fk_order_items_product_ID` FOREIGN KEY (`product_ID`) REFERENCES `tb_products` (`ID`),
  CONSTRAINT `fk_order_items_artisan_ID` FOREIGN KEY (`artisan_ID`) REFERENCES `tb_artisan_profiles` (`ID`),
  CONSTRAINT `chk_order_items_1` CHECK (quantity > 0),
  CONSTRAINT `chk_order_items_2` CHECK (unit_price >= 0),
  CONSTRAINT `chk_order_items_3` CHECK (commission_percent BETWEEN 0 AND 100),
  CONSTRAINT `chk_order_items_4` CHECK (commission_amount >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Detalle de productos por pedido, con comisión por artesano';

DROP TABLE IF EXISTS `tb_payments`;
CREATE TABLE `tb_payments` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `order_ID` int unsigned NOT NULL,
  `payment_method_type_ID` int unsigned NOT NULL,
  `gateway` enum('Stripe','Mercado Pago') NOT NULL DEFAULT 'Stripe',
  `amount` decimal(12,2) NOT NULL,
  `currency` varchar(3) NOT NULL DEFAULT 'MXN',
  `payment_status` enum('Pendiente','Autorizado','Pagado','Fallido','Reembolsado') NOT NULL DEFAULT 'Pendiente',
  `external_reference` varchar(100) DEFAULT NULL,
  `is_sandbox` bit(1) NOT NULL DEFAULT b'1',
  `paid_at` datetime DEFAULT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_payments_external_reference` (`external_reference`),
  KEY `idx_payments_order_ID` (`order_ID`),
  KEY `idx_payments_payment_method_type_ID` (`payment_method_type_ID`),
  CONSTRAINT `fk_payments_order_ID` FOREIGN KEY (`order_ID`) REFERENCES `tb_orders` (`ID`),
  CONSTRAINT `fk_payments_payment_method_type_ID` FOREIGN KEY (`payment_method_type_ID`) REFERENCES `tbc_payment_methods_types` (`ID`),
  CONSTRAINT `chk_payments_1` CHECK (amount > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Pagos asociados a pedidos (sandbox en esta etapa)';

DROP TABLE IF EXISTS `tb_payment_transactions`;
CREATE TABLE `tb_payment_transactions` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `payment_ID` int unsigned NOT NULL,
  `event_type` enum('Intento','Autorización','Captura','Rechazo','Reembolso') NOT NULL DEFAULT 'Intento',
  `amount` decimal(12,2) NOT NULL,
  `result` enum('Exitosa','Fallida','Pendiente') NOT NULL DEFAULT 'Pendiente',
  `response_code` varchar(30) DEFAULT NULL,
  `response_message` varchar(255) DEFAULT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  KEY `idx_payment_transactions_payment_ID` (`payment_ID`),
  CONSTRAINT `fk_payment_transactions_payment_ID` FOREIGN KEY (`payment_ID`) REFERENCES `tb_payments` (`ID`),
  CONSTRAINT `chk_payment_transactions_1` CHECK (amount >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Eventos de la pasarela por cada pago (intento, autorización, captura, etc.)';

DROP TABLE IF EXISTS `tb_shipment_consolidations`;
CREATE TABLE `tb_shipment_consolidations` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `origin_region_ID` int unsigned NOT NULL,
  `destination_region_ID` int unsigned NOT NULL,
  `planned_date` date NOT NULL,
  `total_weight_kg` decimal(10,3) NOT NULL DEFAULT '0.000',
  `estimated_cost` decimal(12,2) NOT NULL DEFAULT '0.00',
  `estimated_savings` decimal(12,2) NOT NULL DEFAULT '0.00',
  `route_summary` text DEFAULT NULL,
  `consolidation_status` enum('Propuesta','Confirmada','En tránsito','Completada','Cancelada') NOT NULL DEFAULT 'Propuesta',
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  KEY `idx_shipment_consolidations_origin_region_ID` (`origin_region_ID`),
  KEY `idx_shipment_consolidations_destination_region_ID` (`destination_region_ID`),
  CONSTRAINT `fk_shipment_consolidations_origin_region_ID` FOREIGN KEY (`origin_region_ID`) REFERENCES `tbc_regions` (`ID`),
  CONSTRAINT `fk_shipment_consolidations_destination_region_ID` FOREIGN KEY (`destination_region_ID`) REFERENCES `tbc_regions` (`ID`),
  CONSTRAINT `chk_shipment_consolidations_1` CHECK (total_weight_kg >= 0),
  CONSTRAINT `chk_shipment_consolidations_2` CHECK (estimated_cost >= 0),
  CONSTRAINT `chk_shipment_consolidations_3` CHECK (estimated_savings >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Agrupación de pedidos por región para abaratar el envío (HU06)';

DROP TABLE IF EXISTS `tb_shipments`;
CREATE TABLE `tb_shipments` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `order_ID` int unsigned NOT NULL,
  `carrier_ID` int unsigned NOT NULL,
  `consolidation_ID` int unsigned DEFAULT NULL,
  `origin_address_ID` int unsigned NOT NULL,
  `destination_address_ID` int unsigned NOT NULL,
  `tracking_number` varchar(60) DEFAULT NULL,
  `shipping_cost` decimal(10,2) NOT NULL DEFAULT '0.00',
  `shipment_status` enum('Generada','Recolectada','En tránsito','Entregada','Incidencia','Cancelada') NOT NULL DEFAULT 'Generada',
  `shipped_at` datetime DEFAULT NULL,
  `delivered_at` datetime DEFAULT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_shipments_tracking_number` (`tracking_number`),
  KEY `idx_shipments_order_ID` (`order_ID`),
  KEY `idx_shipments_carrier_ID` (`carrier_ID`),
  KEY `idx_shipments_consolidation_ID` (`consolidation_ID`),
  KEY `idx_shipments_origin_address_ID` (`origin_address_ID`),
  KEY `idx_shipments_destination_address_ID` (`destination_address_ID`),
  CONSTRAINT `fk_shipments_order_ID` FOREIGN KEY (`order_ID`) REFERENCES `tb_orders` (`ID`),
  CONSTRAINT `fk_shipments_carrier_ID` FOREIGN KEY (`carrier_ID`) REFERENCES `tbc_shipping_carriers` (`ID`),
  CONSTRAINT `fk_shipments_consolidation_ID` FOREIGN KEY (`consolidation_ID`) REFERENCES `tb_shipment_consolidations` (`ID`),
  CONSTRAINT `fk_shipments_origin_address_ID` FOREIGN KEY (`origin_address_ID`) REFERENCES `tb_user_addresses` (`ID`),
  CONSTRAINT `fk_shipments_destination_address_ID` FOREIGN KEY (`destination_address_ID`) REFERENCES `tb_user_addresses` (`ID`),
  CONSTRAINT `chk_shipments_1` CHECK (shipping_cost >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Guías de envío por pedido y taller de origen';

DROP TABLE IF EXISTS `tb_artisan_payouts`;
CREATE TABLE `tb_artisan_payouts` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `artisan_ID` int unsigned NOT NULL,
  `period_start` date NOT NULL,
  `period_end` date NOT NULL,
  `gross_amount` decimal(12,2) NOT NULL,
  `commission_amount` decimal(12,2) NOT NULL,
  `net_amount` decimal(12,2) NOT NULL,
  `payout_status` enum('Pendiente','Procesado','Pagado','Rechazado') NOT NULL DEFAULT 'Pendiente',
  `payout_method` enum('Transferencia SPEI','Retiro en efectivo','OXXO') NOT NULL DEFAULT 'Transferencia SPEI',
  `paid_at` datetime DEFAULT NULL,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  KEY `idx_artisan_payouts_artisan_ID` (`artisan_ID`),
  CONSTRAINT `fk_artisan_payouts_artisan_ID` FOREIGN KEY (`artisan_ID`) REFERENCES `tb_artisan_profiles` (`ID`),
  CONSTRAINT `chk_artisan_payouts_1` CHECK (period_end >= period_start),
  CONSTRAINT `chk_artisan_payouts_2` CHECK (gross_amount >= 0),
  CONSTRAINT `chk_artisan_payouts_3` CHECK (commission_amount >= 0),
  CONSTRAINT `chk_artisan_payouts_4` CHECK (ROUND(net_amount, 2) = ROUND(gross_amount - commission_amount, 2))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Liquidación de ventas y comisiones por artesano';

DROP TABLE IF EXISTS `tb_usability_tests`;
CREATE TABLE `tb_usability_tests` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `user_ID` int unsigned NOT NULL,
  `sprint` tinyint unsigned NOT NULL,
  `task_name` varchar(150) NOT NULL,
  `completed` bit(1) NOT NULL DEFAULT b'0',
  `duration_seconds` int unsigned NOT NULL,
  `help_needed` bit(1) NOT NULL DEFAULT b'0',
  `satisfaction_score` tinyint unsigned NOT NULL,
  `feedback` text DEFAULT NULL,
  `test_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `status` bit(1) NOT NULL DEFAULT b'1',
  `creation_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_update` datetime DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID`),
  KEY `idx_usability_tests_user_ID` (`user_ID`),
  CONSTRAINT `fk_usability_tests_user_ID` FOREIGN KEY (`user_ID`) REFERENCES `tb_users` (`ID`),
  CONSTRAINT `chk_usability_tests_1` CHECK (sprint BETWEEN 1 AND 5),
  CONSTRAINT `chk_usability_tests_2` CHECK (duration_seconds >= 0),
  CONSTRAINT `chk_usability_tests_3` CHECK (satisfaction_score BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Resultados de pruebas de usabilidad en campo (objetivo 5 y riesgo de adopción)';

SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------------
-- 4. TRIGGERS DE BITÁCORA (3 por tabla)
-- ---------------------------------------------------------------------
DELIMITER $$

-- tbc_roles
DROP TRIGGER IF EXISTS `trg_roles_after_insert`$$
CREATE TRIGGER `trg_roles_after_insert` AFTER INSERT ON `tbc_roles`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_roles', 'Create', USER(), NOW(),
         CONCAT(
            'Rol creado. ID=', NEW.ID,
            ', name=', NEW.name,
            ', description=', COALESCE(NEW.description, 'NULL'),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_roles_after_update`$$
CREATE TRIGGER `trg_roles_after_update` AFTER UPDATE ON `tbc_roles`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_roles', 'Update', USER(), NOW(),
         CONCAT(
            'Rol modificado. ID=', NEW.ID,
            ' | name: ', OLD.name,
            ' -> ', NEW.name,
            ' | description: ', COALESCE(OLD.description, 'NULL'),
            ' -> ', COALESCE(NEW.description, 'NULL'),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_roles_after_delete`$$
CREATE TRIGGER `trg_roles_after_delete` AFTER DELETE ON `tbc_roles`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_roles', 'Delete', USER(), NOW(),
         CONCAT(
            'Rol eliminado. ID=', OLD.ID,
            ', name=', OLD.name,
            ', description=', COALESCE(OLD.description, 'NULL'),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tbc_regions
DROP TRIGGER IF EXISTS `trg_regions_after_insert`$$
CREATE TRIGGER `trg_regions_after_insert` AFTER INSERT ON `tbc_regions`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_regions', 'Create', USER(), NOW(),
         CONCAT(
            'Región creada. ID=', NEW.ID,
            ', name=', NEW.name,
            ', state=', NEW.state,
            ', region_type=', NEW.region_type,
            ', latitude=', COALESCE(CAST(NEW.latitude AS CHAR), 'NULL'),
            ', longitude=', COALESCE(CAST(NEW.longitude AS CHAR), 'NULL'),
            ', is_collection_hub=', CAST(NEW.is_collection_hub AS UNSIGNED),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_regions_after_update`$$
CREATE TRIGGER `trg_regions_after_update` AFTER UPDATE ON `tbc_regions`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_regions', 'Update', USER(), NOW(),
         CONCAT(
            'Región modificada. ID=', NEW.ID,
            ' | name: ', OLD.name,
            ' -> ', NEW.name,
            ' | state: ', OLD.state,
            ' -> ', NEW.state,
            ' | region_type: ', OLD.region_type,
            ' -> ', NEW.region_type,
            ' | latitude: ', COALESCE(CAST(OLD.latitude AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.latitude AS CHAR), 'NULL'),
            ' | longitude: ', COALESCE(CAST(OLD.longitude AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.longitude AS CHAR), 'NULL'),
            ' | is_collection_hub: ', CAST(OLD.is_collection_hub AS UNSIGNED),
            ' -> ', CAST(NEW.is_collection_hub AS UNSIGNED),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_regions_after_delete`$$
CREATE TRIGGER `trg_regions_after_delete` AFTER DELETE ON `tbc_regions`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_regions', 'Delete', USER(), NOW(),
         CONCAT(
            'Región eliminada. ID=', OLD.ID,
            ', name=', OLD.name,
            ', state=', OLD.state,
            ', region_type=', OLD.region_type,
            ', latitude=', COALESCE(CAST(OLD.latitude AS CHAR), 'NULL'),
            ', longitude=', COALESCE(CAST(OLD.longitude AS CHAR), 'NULL'),
            ', is_collection_hub=', CAST(OLD.is_collection_hub AS UNSIGNED),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tbc_categories
DROP TRIGGER IF EXISTS `trg_categories_after_insert`$$
CREATE TRIGGER `trg_categories_after_insert` AFTER INSERT ON `tbc_categories`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_categories', 'Create', USER(), NOW(),
         CONCAT(
            'Categoría creada. ID=', NEW.ID,
            ', name=', NEW.name,
            ', description=', COALESCE(NEW.description, 'NULL'),
            ', sup_id_category=', COALESCE(CAST(NEW.sup_id_category AS CHAR), 'NULL'),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_categories_after_update`$$
CREATE TRIGGER `trg_categories_after_update` AFTER UPDATE ON `tbc_categories`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_categories', 'Update', USER(), NOW(),
         CONCAT(
            'Categoría modificada. ID=', NEW.ID,
            ' | name: ', OLD.name,
            ' -> ', NEW.name,
            ' | description: ', COALESCE(OLD.description, 'NULL'),
            ' -> ', COALESCE(NEW.description, 'NULL'),
            ' | sup_id_category: ', COALESCE(CAST(OLD.sup_id_category AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.sup_id_category AS CHAR), 'NULL'),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_categories_after_delete`$$
CREATE TRIGGER `trg_categories_after_delete` AFTER DELETE ON `tbc_categories`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_categories', 'Delete', USER(), NOW(),
         CONCAT(
            'Categoría eliminada. ID=', OLD.ID,
            ', name=', OLD.name,
            ', description=', COALESCE(OLD.description, 'NULL'),
            ', sup_id_category=', COALESCE(CAST(OLD.sup_id_category AS CHAR), 'NULL'),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tbc_craft_techniques
DROP TRIGGER IF EXISTS `trg_craft_techniques_after_insert`$$
CREATE TRIGGER `trg_craft_techniques_after_insert` AFTER INSERT ON `tbc_craft_techniques`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_craft_techniques', 'Create', USER(), NOW(),
         CONCAT(
            'Técnica artesanal creada. ID=', NEW.ID,
            ', name=', NEW.name,
            ', description=', COALESCE(NEW.description, 'NULL'),
            ', main_material=', COALESCE(NEW.main_material, 'NULL'),
            ', origin_region_ID=', COALESCE(CAST(NEW.origin_region_ID AS CHAR), 'NULL'),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_craft_techniques_after_update`$$
CREATE TRIGGER `trg_craft_techniques_after_update` AFTER UPDATE ON `tbc_craft_techniques`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_craft_techniques', 'Update', USER(), NOW(),
         CONCAT(
            'Técnica artesanal modificada. ID=', NEW.ID,
            ' | name: ', OLD.name,
            ' -> ', NEW.name,
            ' | description: ', COALESCE(OLD.description, 'NULL'),
            ' -> ', COALESCE(NEW.description, 'NULL'),
            ' | main_material: ', COALESCE(OLD.main_material, 'NULL'),
            ' -> ', COALESCE(NEW.main_material, 'NULL'),
            ' | origin_region_ID: ', COALESCE(CAST(OLD.origin_region_ID AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.origin_region_ID AS CHAR), 'NULL'),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_craft_techniques_after_delete`$$
CREATE TRIGGER `trg_craft_techniques_after_delete` AFTER DELETE ON `tbc_craft_techniques`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_craft_techniques', 'Delete', USER(), NOW(),
         CONCAT(
            'Técnica artesanal eliminada. ID=', OLD.ID,
            ', name=', OLD.name,
            ', description=', COALESCE(OLD.description, 'NULL'),
            ', main_material=', COALESCE(OLD.main_material, 'NULL'),
            ', origin_region_ID=', COALESCE(CAST(OLD.origin_region_ID AS CHAR), 'NULL'),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tbc_payment_methods_types
DROP TRIGGER IF EXISTS `trg_payment_methods_types_after_insert`$$
CREATE TRIGGER `trg_payment_methods_types_after_insert` AFTER INSERT ON `tbc_payment_methods_types`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_payment_methods_types', 'Create', USER(), NOW(),
         CONCAT(
            'Tipo de método de pago creado. ID=', NEW.ID,
            ', name=', NEW.name,
            ', code=', NEW.code,
            ', is_cash=', CAST(NEW.is_cash AS UNSIGNED),
            ', description=', COALESCE(NEW.description, 'NULL'),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_payment_methods_types_after_update`$$
CREATE TRIGGER `trg_payment_methods_types_after_update` AFTER UPDATE ON `tbc_payment_methods_types`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_payment_methods_types', 'Update', USER(), NOW(),
         CONCAT(
            'Tipo de método de pago modificado. ID=', NEW.ID,
            ' | name: ', OLD.name,
            ' -> ', NEW.name,
            ' | code: ', OLD.code,
            ' -> ', NEW.code,
            ' | is_cash: ', CAST(OLD.is_cash AS UNSIGNED),
            ' -> ', CAST(NEW.is_cash AS UNSIGNED),
            ' | description: ', COALESCE(OLD.description, 'NULL'),
            ' -> ', COALESCE(NEW.description, 'NULL'),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_payment_methods_types_after_delete`$$
CREATE TRIGGER `trg_payment_methods_types_after_delete` AFTER DELETE ON `tbc_payment_methods_types`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_payment_methods_types', 'Delete', USER(), NOW(),
         CONCAT(
            'Tipo de método de pago eliminado. ID=', OLD.ID,
            ', name=', OLD.name,
            ', code=', OLD.code,
            ', is_cash=', CAST(OLD.is_cash AS UNSIGNED),
            ', description=', COALESCE(OLD.description, 'NULL'),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tbc_shipping_carriers
DROP TRIGGER IF EXISTS `trg_shipping_carriers_after_insert`$$
CREATE TRIGGER `trg_shipping_carriers_after_insert` AFTER INSERT ON `tbc_shipping_carriers`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_shipping_carriers', 'Create', USER(), NOW(),
         CONCAT(
            'Paquetería creada. ID=', NEW.ID,
            ', name=', NEW.name,
            ', carrier_type=', NEW.carrier_type,
            ', contact_phone=', COALESCE(NEW.contact_phone, 'NULL'),
            ', api_available=', CAST(NEW.api_available AS UNSIGNED),
            ', base_rate=', NEW.base_rate,
            ', rate_per_kg=', NEW.rate_per_kg,
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_shipping_carriers_after_update`$$
CREATE TRIGGER `trg_shipping_carriers_after_update` AFTER UPDATE ON `tbc_shipping_carriers`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_shipping_carriers', 'Update', USER(), NOW(),
         CONCAT(
            'Paquetería modificada. ID=', NEW.ID,
            ' | name: ', OLD.name,
            ' -> ', NEW.name,
            ' | carrier_type: ', OLD.carrier_type,
            ' -> ', NEW.carrier_type,
            ' | contact_phone: ', COALESCE(OLD.contact_phone, 'NULL'),
            ' -> ', COALESCE(NEW.contact_phone, 'NULL'),
            ' | api_available: ', CAST(OLD.api_available AS UNSIGNED),
            ' -> ', CAST(NEW.api_available AS UNSIGNED),
            ' | base_rate: ', OLD.base_rate,
            ' -> ', NEW.base_rate,
            ' | rate_per_kg: ', OLD.rate_per_kg,
            ' -> ', NEW.rate_per_kg,
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_shipping_carriers_after_delete`$$
CREATE TRIGGER `trg_shipping_carriers_after_delete` AFTER DELETE ON `tbc_shipping_carriers`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbc_shipping_carriers', 'Delete', USER(), NOW(),
         CONCAT(
            'Paquetería eliminada. ID=', OLD.ID,
            ', name=', OLD.name,
            ', carrier_type=', OLD.carrier_type,
            ', contact_phone=', COALESCE(OLD.contact_phone, 'NULL'),
            ', api_available=', CAST(OLD.api_available AS UNSIGNED),
            ', base_rate=', OLD.base_rate,
            ', rate_per_kg=', OLD.rate_per_kg,
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_users
DROP TRIGGER IF EXISTS `trg_users_after_insert`$$
CREATE TRIGGER `trg_users_after_insert` AFTER INSERT ON `tb_users`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_users', 'Create', USER(), NOW(),
         CONCAT(
            'Usuario creado. ID=', NEW.ID,
            ', email=', NEW.email,
            ', nick=', NEW.nick,
            ', password=[PROTEGIDO], role_ID=', NEW.role_ID,
            ', creation_date=', NEW.creation_date,
            ', last_login=', COALESCE(CAST(NEW.last_login AS CHAR), 'NULL'),
            ', status=', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_users_after_update`$$
CREATE TRIGGER `trg_users_after_update` AFTER UPDATE ON `tb_users`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_users', 'Update', USER(), NOW(),
         CONCAT(
            'Usuario modificado. ID=', NEW.ID,
            ' | email: ', OLD.email,
            ' -> ', NEW.email,
            ' | nick: ', OLD.nick,
            ' -> ', NEW.nick,
            ' | password: ', CASE WHEN OLD.password <> NEW.password THEN 'modificada' ELSE 'sin cambios' END,
            ' | role_ID: ', OLD.role_ID,
            ' -> ', NEW.role_ID,
            ' | last_login: ', COALESCE(CAST(OLD.last_login AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.last_login AS CHAR), 'NULL'),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_users_after_delete`$$
CREATE TRIGGER `trg_users_after_delete` AFTER DELETE ON `tb_users`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_users', 'Delete', USER(), NOW(),
         CONCAT(
            'Usuario eliminado. ID=', OLD.ID,
            ', email=', OLD.email,
            ', nick=', OLD.nick,
            ', password=[PROTEGIDO], role_ID=', OLD.role_ID,
            ', creation_date=', OLD.creation_date,
            ', last_login=', COALESCE(CAST(OLD.last_login AS CHAR), 'NULL'),
            ', status=', CAST(OLD.status AS UNSIGNED)
        ),
         b'1');
END$$

-- tb_people
DROP TRIGGER IF EXISTS `trg_people_after_insert`$$
CREATE TRIGGER `trg_people_after_insert` AFTER INSERT ON `tb_people`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_people', 'Create', USER(), NOW(),
         CONCAT(
            'Persona creada. ID=', NEW.ID,
            ', user_ID=', NEW.user_ID,
            ', first_name=', NEW.first_name,
            ', last_name=', NEW.last_name,
            ', second_last_name=', COALESCE(NEW.second_last_name, 'NULL'),
            ', phone=', COALESCE(NEW.phone, 'NULL'),
            ', birth_date=', COALESCE(CAST(NEW.birth_date AS CHAR), 'NULL'),
            ', native_language=', COALESCE(NEW.native_language, 'NULL'),
            ', prefers_large_text=', CAST(NEW.prefers_large_text AS UNSIGNED),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_people_after_update`$$
CREATE TRIGGER `trg_people_after_update` AFTER UPDATE ON `tb_people`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_people', 'Update', USER(), NOW(),
         CONCAT(
            'Persona modificada. ID=', NEW.ID,
            ' | user_ID: ', OLD.user_ID,
            ' -> ', NEW.user_ID,
            ' | first_name: ', OLD.first_name,
            ' -> ', NEW.first_name,
            ' | last_name: ', OLD.last_name,
            ' -> ', NEW.last_name,
            ' | second_last_name: ', COALESCE(OLD.second_last_name, 'NULL'),
            ' -> ', COALESCE(NEW.second_last_name, 'NULL'),
            ' | phone: ', COALESCE(OLD.phone, 'NULL'),
            ' -> ', COALESCE(NEW.phone, 'NULL'),
            ' | birth_date: ', COALESCE(CAST(OLD.birth_date AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.birth_date AS CHAR), 'NULL'),
            ' | native_language: ', COALESCE(OLD.native_language, 'NULL'),
            ' -> ', COALESCE(NEW.native_language, 'NULL'),
            ' | prefers_large_text: ', CAST(OLD.prefers_large_text AS UNSIGNED),
            ' -> ', CAST(NEW.prefers_large_text AS UNSIGNED),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_people_after_delete`$$
CREATE TRIGGER `trg_people_after_delete` AFTER DELETE ON `tb_people`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_people', 'Delete', USER(), NOW(),
         CONCAT(
            'Persona eliminada. ID=', OLD.ID,
            ', user_ID=', OLD.user_ID,
            ', first_name=', OLD.first_name,
            ', last_name=', OLD.last_name,
            ', second_last_name=', COALESCE(OLD.second_last_name, 'NULL'),
            ', phone=', COALESCE(OLD.phone, 'NULL'),
            ', birth_date=', COALESCE(CAST(OLD.birth_date AS CHAR), 'NULL'),
            ', native_language=', COALESCE(OLD.native_language, 'NULL'),
            ', prefers_large_text=', CAST(OLD.prefers_large_text AS UNSIGNED),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_user_addresses
DROP TRIGGER IF EXISTS `trg_user_addresses_after_insert`$$
CREATE TRIGGER `trg_user_addresses_after_insert` AFTER INSERT ON `tb_user_addresses`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_user_addresses', 'Create', USER(), NOW(),
         CONCAT(
            'Dirección creada. ID=', NEW.ID,
            ', user_ID=', NEW.user_ID,
            ', region_ID=', NEW.region_ID,
            ', address_type=', NEW.address_type,
            ', street=', NEW.street,
            ', ext_number=', NEW.ext_number,
            ', int_number=', COALESCE(NEW.int_number, 'NULL'),
            ', neighborhood=', NEW.neighborhood,
            ', postal_code=', NEW.postal_code,
            ', reference_notes=', COALESCE(NEW.reference_notes, 'NULL'),
            ', is_default=', CAST(NEW.is_default AS UNSIGNED),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_user_addresses_after_update`$$
CREATE TRIGGER `trg_user_addresses_after_update` AFTER UPDATE ON `tb_user_addresses`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_user_addresses', 'Update', USER(), NOW(),
         CONCAT(
            'Dirección modificada. ID=', NEW.ID,
            ' | user_ID: ', OLD.user_ID,
            ' -> ', NEW.user_ID,
            ' | region_ID: ', OLD.region_ID,
            ' -> ', NEW.region_ID,
            ' | address_type: ', OLD.address_type,
            ' -> ', NEW.address_type,
            ' | street: ', OLD.street,
            ' -> ', NEW.street,
            ' | ext_number: ', OLD.ext_number,
            ' -> ', NEW.ext_number,
            ' | int_number: ', COALESCE(OLD.int_number, 'NULL'),
            ' -> ', COALESCE(NEW.int_number, 'NULL'),
            ' | neighborhood: ', OLD.neighborhood,
            ' -> ', NEW.neighborhood,
            ' | postal_code: ', OLD.postal_code,
            ' -> ', NEW.postal_code,
            ' | reference_notes: ', COALESCE(OLD.reference_notes, 'NULL'),
            ' -> ', COALESCE(NEW.reference_notes, 'NULL'),
            ' | is_default: ', CAST(OLD.is_default AS UNSIGNED),
            ' -> ', CAST(NEW.is_default AS UNSIGNED),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_user_addresses_after_delete`$$
CREATE TRIGGER `trg_user_addresses_after_delete` AFTER DELETE ON `tb_user_addresses`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_user_addresses', 'Delete', USER(), NOW(),
         CONCAT(
            'Dirección eliminada. ID=', OLD.ID,
            ', user_ID=', OLD.user_ID,
            ', region_ID=', OLD.region_ID,
            ', address_type=', OLD.address_type,
            ', street=', OLD.street,
            ', ext_number=', OLD.ext_number,
            ', int_number=', COALESCE(OLD.int_number, 'NULL'),
            ', neighborhood=', OLD.neighborhood,
            ', postal_code=', OLD.postal_code,
            ', reference_notes=', COALESCE(OLD.reference_notes, 'NULL'),
            ', is_default=', CAST(OLD.is_default AS UNSIGNED),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_artisan_profiles
DROP TRIGGER IF EXISTS `trg_artisan_profiles_after_insert`$$
CREATE TRIGGER `trg_artisan_profiles_after_insert` AFTER INSERT ON `tb_artisan_profiles`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_artisan_profiles', 'Create', USER(), NOW(),
         CONCAT(
            'Perfil de artesano creado. ID=', NEW.ID,
            ', user_ID=', NEW.user_ID,
            ', region_ID=', NEW.region_ID,
            ', workshop_name=', NEW.workshop_name,
            ', biography=', NEW.biography,
            ', cultural_story=', COALESCE(NEW.cultural_story, 'NULL'),
            ', profile_photo_url=', COALESCE(NEW.profile_photo_url, 'NULL'),
            ', commission_percent=', NEW.commission_percent,
            ', payout_method=', NEW.payout_method,
            ', payout_account=', COALESCE(NEW.payout_account, 'NULL'),
            ', verified=', CAST(NEW.verified AS UNSIGNED),
            ', verification_date=', COALESCE(CAST(NEW.verification_date AS CHAR), 'NULL'),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_artisan_profiles_after_update`$$
CREATE TRIGGER `trg_artisan_profiles_after_update` AFTER UPDATE ON `tb_artisan_profiles`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_artisan_profiles', 'Update', USER(), NOW(),
         CONCAT(
            'Perfil de artesano modificado. ID=', NEW.ID,
            ' | user_ID: ', OLD.user_ID,
            ' -> ', NEW.user_ID,
            ' | region_ID: ', OLD.region_ID,
            ' -> ', NEW.region_ID,
            ' | workshop_name: ', OLD.workshop_name,
            ' -> ', NEW.workshop_name,
            ' | biography: ', OLD.biography,
            ' -> ', NEW.biography,
            ' | cultural_story: ', COALESCE(OLD.cultural_story, 'NULL'),
            ' -> ', COALESCE(NEW.cultural_story, 'NULL'),
            ' | profile_photo_url: ', COALESCE(OLD.profile_photo_url, 'NULL'),
            ' -> ', COALESCE(NEW.profile_photo_url, 'NULL'),
            ' | commission_percent: ', OLD.commission_percent,
            ' -> ', NEW.commission_percent,
            ' | payout_method: ', OLD.payout_method,
            ' -> ', NEW.payout_method,
            ' | payout_account: ', COALESCE(OLD.payout_account, 'NULL'),
            ' -> ', COALESCE(NEW.payout_account, 'NULL'),
            ' | verified: ', CAST(OLD.verified AS UNSIGNED),
            ' -> ', CAST(NEW.verified AS UNSIGNED),
            ' | verification_date: ', COALESCE(CAST(OLD.verification_date AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.verification_date AS CHAR), 'NULL'),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_artisan_profiles_after_delete`$$
CREATE TRIGGER `trg_artisan_profiles_after_delete` AFTER DELETE ON `tb_artisan_profiles`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_artisan_profiles', 'Delete', USER(), NOW(),
         CONCAT(
            'Perfil de artesano eliminado. ID=', OLD.ID,
            ', user_ID=', OLD.user_ID,
            ', region_ID=', OLD.region_ID,
            ', workshop_name=', OLD.workshop_name,
            ', biography=', OLD.biography,
            ', cultural_story=', COALESCE(OLD.cultural_story, 'NULL'),
            ', profile_photo_url=', COALESCE(OLD.profile_photo_url, 'NULL'),
            ', commission_percent=', OLD.commission_percent,
            ', payout_method=', OLD.payout_method,
            ', payout_account=', COALESCE(OLD.payout_account, 'NULL'),
            ', verified=', CAST(OLD.verified AS UNSIGNED),
            ', verification_date=', COALESCE(CAST(OLD.verification_date AS CHAR), 'NULL'),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_products
DROP TRIGGER IF EXISTS `trg_products_after_insert`$$
CREATE TRIGGER `trg_products_after_insert` AFTER INSERT ON `tb_products`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_products', 'Create', USER(), NOW(),
         CONCAT(
            'Producto creado. ID=', NEW.ID,
            ', artisan_ID=', NEW.artisan_ID,
            ', sku=', NEW.sku,
            ', name=', NEW.name,
            ', description=', NEW.description,
            ', price=', NEW.price,
            ', stock=', NEW.stock,
            ', weight_kg=', NEW.weight_kg,
            ', dimensions_cm=', COALESCE(NEW.dimensions_cm, 'NULL'),
            ', materials=', COALESCE(NEW.materials, 'NULL'),
            ', publication_status=', NEW.publication_status,
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_products_after_update`$$
CREATE TRIGGER `trg_products_after_update` AFTER UPDATE ON `tb_products`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_products', 'Update', USER(), NOW(),
         CONCAT(
            'Producto modificado. ID=', NEW.ID,
            ' | artisan_ID: ', OLD.artisan_ID,
            ' -> ', NEW.artisan_ID,
            ' | sku: ', OLD.sku,
            ' -> ', NEW.sku,
            ' | name: ', OLD.name,
            ' -> ', NEW.name,
            ' | description: ', OLD.description,
            ' -> ', NEW.description,
            ' | price: ', OLD.price,
            ' -> ', NEW.price,
            ' | stock: ', OLD.stock,
            ' -> ', NEW.stock,
            ' | weight_kg: ', OLD.weight_kg,
            ' -> ', NEW.weight_kg,
            ' | dimensions_cm: ', COALESCE(OLD.dimensions_cm, 'NULL'),
            ' -> ', COALESCE(NEW.dimensions_cm, 'NULL'),
            ' | materials: ', COALESCE(OLD.materials, 'NULL'),
            ' -> ', COALESCE(NEW.materials, 'NULL'),
            ' | publication_status: ', OLD.publication_status,
            ' -> ', NEW.publication_status,
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_products_after_delete`$$
CREATE TRIGGER `trg_products_after_delete` AFTER DELETE ON `tb_products`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_products', 'Delete', USER(), NOW(),
         CONCAT(
            'Producto eliminado. ID=', OLD.ID,
            ', artisan_ID=', OLD.artisan_ID,
            ', sku=', OLD.sku,
            ', name=', OLD.name,
            ', description=', OLD.description,
            ', price=', OLD.price,
            ', stock=', OLD.stock,
            ', weight_kg=', OLD.weight_kg,
            ', dimensions_cm=', COALESCE(OLD.dimensions_cm, 'NULL'),
            ', materials=', COALESCE(OLD.materials, 'NULL'),
            ', publication_status=', OLD.publication_status,
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tbd_products_categories
DROP TRIGGER IF EXISTS `trg_products_categories_after_insert`$$
CREATE TRIGGER `trg_products_categories_after_insert` AFTER INSERT ON `tbd_products_categories`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbd_products_categories', 'Create', USER(), NOW(),
         CONCAT(
            'Relación producto-categoría creada. ID=', NEW.ID,
            ', product_ID=', NEW.product_ID,
            ', category_ID=', NEW.category_ID,
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_products_categories_after_update`$$
CREATE TRIGGER `trg_products_categories_after_update` AFTER UPDATE ON `tbd_products_categories`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbd_products_categories', 'Update', USER(), NOW(),
         CONCAT(
            'Relación producto-categoría modificada. ID=', NEW.ID,
            ' | product_ID: ', OLD.product_ID,
            ' -> ', NEW.product_ID,
            ' | category_ID: ', OLD.category_ID,
            ' -> ', NEW.category_ID,
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_products_categories_after_delete`$$
CREATE TRIGGER `trg_products_categories_after_delete` AFTER DELETE ON `tbd_products_categories`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbd_products_categories', 'Delete', USER(), NOW(),
         CONCAT(
            'Relación producto-categoría eliminada. ID=', OLD.ID,
            ', product_ID=', OLD.product_ID,
            ', category_ID=', OLD.category_ID,
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_product_images
DROP TRIGGER IF EXISTS `trg_product_images_after_insert`$$
CREATE TRIGGER `trg_product_images_after_insert` AFTER INSERT ON `tb_product_images`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_product_images', 'Create', USER(), NOW(),
         CONCAT(
            'Imagen de producto creada. ID=', NEW.ID,
            ', product_ID=', NEW.product_ID,
            ', image_url=', NEW.image_url,
            ', alt_text=', COALESCE(NEW.alt_text, 'NULL'),
            ', is_main=', CAST(NEW.is_main AS UNSIGNED),
            ', sort_order=', NEW.sort_order,
            ', file_size_kb=', COALESCE(CAST(NEW.file_size_kb AS CHAR), 'NULL'),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_product_images_after_update`$$
CREATE TRIGGER `trg_product_images_after_update` AFTER UPDATE ON `tb_product_images`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_product_images', 'Update', USER(), NOW(),
         CONCAT(
            'Imagen de producto modificada. ID=', NEW.ID,
            ' | product_ID: ', OLD.product_ID,
            ' -> ', NEW.product_ID,
            ' | image_url: ', OLD.image_url,
            ' -> ', NEW.image_url,
            ' | alt_text: ', COALESCE(OLD.alt_text, 'NULL'),
            ' -> ', COALESCE(NEW.alt_text, 'NULL'),
            ' | is_main: ', CAST(OLD.is_main AS UNSIGNED),
            ' -> ', CAST(NEW.is_main AS UNSIGNED),
            ' | sort_order: ', OLD.sort_order,
            ' -> ', NEW.sort_order,
            ' | file_size_kb: ', COALESCE(CAST(OLD.file_size_kb AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.file_size_kb AS CHAR), 'NULL'),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_product_images_after_delete`$$
CREATE TRIGGER `trg_product_images_after_delete` AFTER DELETE ON `tb_product_images`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_product_images', 'Delete', USER(), NOW(),
         CONCAT(
            'Imagen de producto eliminada. ID=', OLD.ID,
            ', product_ID=', OLD.product_ID,
            ', image_url=', OLD.image_url,
            ', alt_text=', COALESCE(OLD.alt_text, 'NULL'),
            ', is_main=', CAST(OLD.is_main AS UNSIGNED),
            ', sort_order=', OLD.sort_order,
            ', file_size_kb=', COALESCE(CAST(OLD.file_size_kb AS CHAR), 'NULL'),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_authenticity_certificates
DROP TRIGGER IF EXISTS `trg_authenticity_certificates_after_insert`$$
CREATE TRIGGER `trg_authenticity_certificates_after_insert` AFTER INSERT ON `tb_authenticity_certificates`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_authenticity_certificates', 'Create', USER(), NOW(),
         CONCAT(
            'Certificado de autenticidad creado. ID=', NEW.ID,
            ', product_ID=', NEW.product_ID,
            ', technique_ID=', NEW.technique_ID,
            ', qr_code=', NEW.qr_code,
            ', qr_url=', NEW.qr_url,
            ', creator_story=', NEW.creator_story,
            ', collective_property_notice=', COALESCE(NEW.collective_property_notice, 'NULL'),
            ', issue_date=', NEW.issue_date,
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_authenticity_certificates_after_update`$$
CREATE TRIGGER `trg_authenticity_certificates_after_update` AFTER UPDATE ON `tb_authenticity_certificates`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_authenticity_certificates', 'Update', USER(), NOW(),
         CONCAT(
            'Certificado de autenticidad modificado. ID=', NEW.ID,
            ' | product_ID: ', OLD.product_ID,
            ' -> ', NEW.product_ID,
            ' | technique_ID: ', OLD.technique_ID,
            ' -> ', NEW.technique_ID,
            ' | qr_code: ', OLD.qr_code,
            ' -> ', NEW.qr_code,
            ' | qr_url: ', OLD.qr_url,
            ' -> ', NEW.qr_url,
            ' | creator_story: ', OLD.creator_story,
            ' -> ', NEW.creator_story,
            ' | collective_property_notice: ', COALESCE(OLD.collective_property_notice, 'NULL'),
            ' -> ', COALESCE(NEW.collective_property_notice, 'NULL'),
            ' | issue_date: ', OLD.issue_date,
            ' -> ', NEW.issue_date,
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_authenticity_certificates_after_delete`$$
CREATE TRIGGER `trg_authenticity_certificates_after_delete` AFTER DELETE ON `tb_authenticity_certificates`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_authenticity_certificates', 'Delete', USER(), NOW(),
         CONCAT(
            'Certificado de autenticidad eliminado. ID=', OLD.ID,
            ', product_ID=', OLD.product_ID,
            ', technique_ID=', OLD.technique_ID,
            ', qr_code=', OLD.qr_code,
            ', qr_url=', OLD.qr_url,
            ', creator_story=', OLD.creator_story,
            ', collective_property_notice=', COALESCE(OLD.collective_property_notice, 'NULL'),
            ', issue_date=', OLD.issue_date,
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_carts
DROP TRIGGER IF EXISTS `trg_carts_after_insert`$$
CREATE TRIGGER `trg_carts_after_insert` AFTER INSERT ON `tb_carts`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_carts', 'Create', USER(), NOW(),
         CONCAT(
            'Carrito creado. ID=', NEW.ID,
            ', user_ID=', NEW.user_ID,
            ', cart_status=', NEW.cart_status,
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_carts_after_update`$$
CREATE TRIGGER `trg_carts_after_update` AFTER UPDATE ON `tb_carts`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_carts', 'Update', USER(), NOW(),
         CONCAT(
            'Carrito modificado. ID=', NEW.ID,
            ' | user_ID: ', OLD.user_ID,
            ' -> ', NEW.user_ID,
            ' | cart_status: ', OLD.cart_status,
            ' -> ', NEW.cart_status,
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_carts_after_delete`$$
CREATE TRIGGER `trg_carts_after_delete` AFTER DELETE ON `tb_carts`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_carts', 'Delete', USER(), NOW(),
         CONCAT(
            'Carrito eliminado. ID=', OLD.ID,
            ', user_ID=', OLD.user_ID,
            ', cart_status=', OLD.cart_status,
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tbd_cart_items
DROP TRIGGER IF EXISTS `trg_cart_items_after_insert`$$
CREATE TRIGGER `trg_cart_items_after_insert` AFTER INSERT ON `tbd_cart_items`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbd_cart_items', 'Create', USER(), NOW(),
         CONCAT(
            'Artículo de carrito creado. ID=', NEW.ID,
            ', cart_ID=', NEW.cart_ID,
            ', product_ID=', NEW.product_ID,
            ', quantity=', NEW.quantity,
            ', unit_price=', NEW.unit_price,
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_cart_items_after_update`$$
CREATE TRIGGER `trg_cart_items_after_update` AFTER UPDATE ON `tbd_cart_items`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbd_cart_items', 'Update', USER(), NOW(),
         CONCAT(
            'Artículo de carrito modificado. ID=', NEW.ID,
            ' | cart_ID: ', OLD.cart_ID,
            ' -> ', NEW.cart_ID,
            ' | product_ID: ', OLD.product_ID,
            ' -> ', NEW.product_ID,
            ' | quantity: ', OLD.quantity,
            ' -> ', NEW.quantity,
            ' | unit_price: ', OLD.unit_price,
            ' -> ', NEW.unit_price,
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_cart_items_after_delete`$$
CREATE TRIGGER `trg_cart_items_after_delete` AFTER DELETE ON `tbd_cart_items`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbd_cart_items', 'Delete', USER(), NOW(),
         CONCAT(
            'Artículo de carrito eliminado. ID=', OLD.ID,
            ', cart_ID=', OLD.cart_ID,
            ', product_ID=', OLD.product_ID,
            ', quantity=', OLD.quantity,
            ', unit_price=', OLD.unit_price,
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_orders
DROP TRIGGER IF EXISTS `trg_orders_after_insert`$$
CREATE TRIGGER `trg_orders_after_insert` AFTER INSERT ON `tb_orders`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_orders', 'Create', USER(), NOW(),
         CONCAT(
            'Pedido creado. ID=', NEW.ID,
            ', buyer_ID=', NEW.buyer_ID,
            ', shipping_address_ID=', NEW.shipping_address_ID,
            ', subtotal=', NEW.subtotal,
            ', shipping_total=', NEW.shipping_total,
            ', commission_total=', NEW.commission_total,
            ', total=', NEW.total,
            ', order_status=', NEW.order_status,
            ', notes=', COALESCE(NEW.notes, 'NULL'),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_orders_after_update`$$
CREATE TRIGGER `trg_orders_after_update` AFTER UPDATE ON `tb_orders`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_orders', 'Update', USER(), NOW(),
         CONCAT(
            'Pedido modificado. ID=', NEW.ID,
            ' | buyer_ID: ', OLD.buyer_ID,
            ' -> ', NEW.buyer_ID,
            ' | shipping_address_ID: ', OLD.shipping_address_ID,
            ' -> ', NEW.shipping_address_ID,
            ' | subtotal: ', OLD.subtotal,
            ' -> ', NEW.subtotal,
            ' | shipping_total: ', OLD.shipping_total,
            ' -> ', NEW.shipping_total,
            ' | commission_total: ', OLD.commission_total,
            ' -> ', NEW.commission_total,
            ' | total: ', OLD.total,
            ' -> ', NEW.total,
            ' | order_status: ', OLD.order_status,
            ' -> ', NEW.order_status,
            ' | notes: ', COALESCE(OLD.notes, 'NULL'),
            ' -> ', COALESCE(NEW.notes, 'NULL'),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_orders_after_delete`$$
CREATE TRIGGER `trg_orders_after_delete` AFTER DELETE ON `tb_orders`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_orders', 'Delete', USER(), NOW(),
         CONCAT(
            'Pedido eliminado. ID=', OLD.ID,
            ', buyer_ID=', OLD.buyer_ID,
            ', shipping_address_ID=', OLD.shipping_address_ID,
            ', subtotal=', OLD.subtotal,
            ', shipping_total=', OLD.shipping_total,
            ', commission_total=', OLD.commission_total,
            ', total=', OLD.total,
            ', order_status=', OLD.order_status,
            ', notes=', COALESCE(OLD.notes, 'NULL'),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tbd_order_items
DROP TRIGGER IF EXISTS `trg_order_items_after_insert`$$
CREATE TRIGGER `trg_order_items_after_insert` AFTER INSERT ON `tbd_order_items`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbd_order_items', 'Create', USER(), NOW(),
         CONCAT(
            'Artículo de pedido creado. ID=', NEW.ID,
            ', order_ID=', NEW.order_ID,
            ', product_ID=', NEW.product_ID,
            ', artisan_ID=', NEW.artisan_ID,
            ', quantity=', NEW.quantity,
            ', unit_price=', NEW.unit_price,
            ', commission_percent=', NEW.commission_percent,
            ', commission_amount=', NEW.commission_amount,
            ', item_status=', NEW.item_status,
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_order_items_after_update`$$
CREATE TRIGGER `trg_order_items_after_update` AFTER UPDATE ON `tbd_order_items`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbd_order_items', 'Update', USER(), NOW(),
         CONCAT(
            'Artículo de pedido modificado. ID=', NEW.ID,
            ' | order_ID: ', OLD.order_ID,
            ' -> ', NEW.order_ID,
            ' | product_ID: ', OLD.product_ID,
            ' -> ', NEW.product_ID,
            ' | artisan_ID: ', OLD.artisan_ID,
            ' -> ', NEW.artisan_ID,
            ' | quantity: ', OLD.quantity,
            ' -> ', NEW.quantity,
            ' | unit_price: ', OLD.unit_price,
            ' -> ', NEW.unit_price,
            ' | commission_percent: ', OLD.commission_percent,
            ' -> ', NEW.commission_percent,
            ' | commission_amount: ', OLD.commission_amount,
            ' -> ', NEW.commission_amount,
            ' | item_status: ', OLD.item_status,
            ' -> ', NEW.item_status,
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_order_items_after_delete`$$
CREATE TRIGGER `trg_order_items_after_delete` AFTER DELETE ON `tbd_order_items`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tbd_order_items', 'Delete', USER(), NOW(),
         CONCAT(
            'Artículo de pedido eliminado. ID=', OLD.ID,
            ', order_ID=', OLD.order_ID,
            ', product_ID=', OLD.product_ID,
            ', artisan_ID=', OLD.artisan_ID,
            ', quantity=', OLD.quantity,
            ', unit_price=', OLD.unit_price,
            ', commission_percent=', OLD.commission_percent,
            ', commission_amount=', OLD.commission_amount,
            ', item_status=', OLD.item_status,
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_payments
DROP TRIGGER IF EXISTS `trg_payments_after_insert`$$
CREATE TRIGGER `trg_payments_after_insert` AFTER INSERT ON `tb_payments`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_payments', 'Create', USER(), NOW(),
         CONCAT(
            'Pago creado. ID=', NEW.ID,
            ', order_ID=', NEW.order_ID,
            ', payment_method_type_ID=', NEW.payment_method_type_ID,
            ', gateway=', NEW.gateway,
            ', amount=', NEW.amount,
            ', currency=', NEW.currency,
            ', payment_status=', NEW.payment_status,
            ', external_reference=', COALESCE(NEW.external_reference, 'NULL'),
            ', is_sandbox=', CAST(NEW.is_sandbox AS UNSIGNED),
            ', paid_at=', COALESCE(CAST(NEW.paid_at AS CHAR), 'NULL'),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_payments_after_update`$$
CREATE TRIGGER `trg_payments_after_update` AFTER UPDATE ON `tb_payments`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_payments', 'Update', USER(), NOW(),
         CONCAT(
            'Pago modificado. ID=', NEW.ID,
            ' | order_ID: ', OLD.order_ID,
            ' -> ', NEW.order_ID,
            ' | payment_method_type_ID: ', OLD.payment_method_type_ID,
            ' -> ', NEW.payment_method_type_ID,
            ' | gateway: ', OLD.gateway,
            ' -> ', NEW.gateway,
            ' | amount: ', OLD.amount,
            ' -> ', NEW.amount,
            ' | currency: ', OLD.currency,
            ' -> ', NEW.currency,
            ' | payment_status: ', OLD.payment_status,
            ' -> ', NEW.payment_status,
            ' | external_reference: ', COALESCE(OLD.external_reference, 'NULL'),
            ' -> ', COALESCE(NEW.external_reference, 'NULL'),
            ' | is_sandbox: ', CAST(OLD.is_sandbox AS UNSIGNED),
            ' -> ', CAST(NEW.is_sandbox AS UNSIGNED),
            ' | paid_at: ', COALESCE(CAST(OLD.paid_at AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.paid_at AS CHAR), 'NULL'),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_payments_after_delete`$$
CREATE TRIGGER `trg_payments_after_delete` AFTER DELETE ON `tb_payments`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_payments', 'Delete', USER(), NOW(),
         CONCAT(
            'Pago eliminado. ID=', OLD.ID,
            ', order_ID=', OLD.order_ID,
            ', payment_method_type_ID=', OLD.payment_method_type_ID,
            ', gateway=', OLD.gateway,
            ', amount=', OLD.amount,
            ', currency=', OLD.currency,
            ', payment_status=', OLD.payment_status,
            ', external_reference=', COALESCE(OLD.external_reference, 'NULL'),
            ', is_sandbox=', CAST(OLD.is_sandbox AS UNSIGNED),
            ', paid_at=', COALESCE(CAST(OLD.paid_at AS CHAR), 'NULL'),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_payment_transactions
DROP TRIGGER IF EXISTS `trg_payment_transactions_after_insert`$$
CREATE TRIGGER `trg_payment_transactions_after_insert` AFTER INSERT ON `tb_payment_transactions`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_payment_transactions', 'Create', USER(), NOW(),
         CONCAT(
            'Transacción de pago creada. ID=', NEW.ID,
            ', payment_ID=', NEW.payment_ID,
            ', event_type=', NEW.event_type,
            ', amount=', NEW.amount,
            ', result=', NEW.result,
            ', response_code=', COALESCE(NEW.response_code, 'NULL'),
            ', response_message=', COALESCE(NEW.response_message, 'NULL'),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_payment_transactions_after_update`$$
CREATE TRIGGER `trg_payment_transactions_after_update` AFTER UPDATE ON `tb_payment_transactions`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_payment_transactions', 'Update', USER(), NOW(),
         CONCAT(
            'Transacción de pago modificada. ID=', NEW.ID,
            ' | payment_ID: ', OLD.payment_ID,
            ' -> ', NEW.payment_ID,
            ' | event_type: ', OLD.event_type,
            ' -> ', NEW.event_type,
            ' | amount: ', OLD.amount,
            ' -> ', NEW.amount,
            ' | result: ', OLD.result,
            ' -> ', NEW.result,
            ' | response_code: ', COALESCE(OLD.response_code, 'NULL'),
            ' -> ', COALESCE(NEW.response_code, 'NULL'),
            ' | response_message: ', COALESCE(OLD.response_message, 'NULL'),
            ' -> ', COALESCE(NEW.response_message, 'NULL'),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_payment_transactions_after_delete`$$
CREATE TRIGGER `trg_payment_transactions_after_delete` AFTER DELETE ON `tb_payment_transactions`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_payment_transactions', 'Delete', USER(), NOW(),
         CONCAT(
            'Transacción de pago eliminada. ID=', OLD.ID,
            ', payment_ID=', OLD.payment_ID,
            ', event_type=', OLD.event_type,
            ', amount=', OLD.amount,
            ', result=', OLD.result,
            ', response_code=', COALESCE(OLD.response_code, 'NULL'),
            ', response_message=', COALESCE(OLD.response_message, 'NULL'),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_shipment_consolidations
DROP TRIGGER IF EXISTS `trg_shipment_consolidations_after_insert`$$
CREATE TRIGGER `trg_shipment_consolidations_after_insert` AFTER INSERT ON `tb_shipment_consolidations`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_shipment_consolidations', 'Create', USER(), NOW(),
         CONCAT(
            'Consolidación de envíos creada. ID=', NEW.ID,
            ', origin_region_ID=', NEW.origin_region_ID,
            ', destination_region_ID=', NEW.destination_region_ID,
            ', planned_date=', NEW.planned_date,
            ', total_weight_kg=', NEW.total_weight_kg,
            ', estimated_cost=', NEW.estimated_cost,
            ', estimated_savings=', NEW.estimated_savings,
            ', route_summary=', COALESCE(NEW.route_summary, 'NULL'),
            ', consolidation_status=', NEW.consolidation_status,
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_shipment_consolidations_after_update`$$
CREATE TRIGGER `trg_shipment_consolidations_after_update` AFTER UPDATE ON `tb_shipment_consolidations`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_shipment_consolidations', 'Update', USER(), NOW(),
         CONCAT(
            'Consolidación de envíos modificada. ID=', NEW.ID,
            ' | origin_region_ID: ', OLD.origin_region_ID,
            ' -> ', NEW.origin_region_ID,
            ' | destination_region_ID: ', OLD.destination_region_ID,
            ' -> ', NEW.destination_region_ID,
            ' | planned_date: ', OLD.planned_date,
            ' -> ', NEW.planned_date,
            ' | total_weight_kg: ', OLD.total_weight_kg,
            ' -> ', NEW.total_weight_kg,
            ' | estimated_cost: ', OLD.estimated_cost,
            ' -> ', NEW.estimated_cost,
            ' | estimated_savings: ', OLD.estimated_savings,
            ' -> ', NEW.estimated_savings,
            ' | route_summary: ', COALESCE(OLD.route_summary, 'NULL'),
            ' -> ', COALESCE(NEW.route_summary, 'NULL'),
            ' | consolidation_status: ', OLD.consolidation_status,
            ' -> ', NEW.consolidation_status,
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_shipment_consolidations_after_delete`$$
CREATE TRIGGER `trg_shipment_consolidations_after_delete` AFTER DELETE ON `tb_shipment_consolidations`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_shipment_consolidations', 'Delete', USER(), NOW(),
         CONCAT(
            'Consolidación de envíos eliminada. ID=', OLD.ID,
            ', origin_region_ID=', OLD.origin_region_ID,
            ', destination_region_ID=', OLD.destination_region_ID,
            ', planned_date=', OLD.planned_date,
            ', total_weight_kg=', OLD.total_weight_kg,
            ', estimated_cost=', OLD.estimated_cost,
            ', estimated_savings=', OLD.estimated_savings,
            ', route_summary=', COALESCE(OLD.route_summary, 'NULL'),
            ', consolidation_status=', OLD.consolidation_status,
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_shipments
DROP TRIGGER IF EXISTS `trg_shipments_after_insert`$$
CREATE TRIGGER `trg_shipments_after_insert` AFTER INSERT ON `tb_shipments`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_shipments', 'Create', USER(), NOW(),
         CONCAT(
            'Envío creado. ID=', NEW.ID,
            ', order_ID=', NEW.order_ID,
            ', carrier_ID=', NEW.carrier_ID,
            ', consolidation_ID=', COALESCE(CAST(NEW.consolidation_ID AS CHAR), 'NULL'),
            ', origin_address_ID=', NEW.origin_address_ID,
            ', destination_address_ID=', NEW.destination_address_ID,
            ', tracking_number=', COALESCE(NEW.tracking_number, 'NULL'),
            ', shipping_cost=', NEW.shipping_cost,
            ', shipment_status=', NEW.shipment_status,
            ', shipped_at=', COALESCE(CAST(NEW.shipped_at AS CHAR), 'NULL'),
            ', delivered_at=', COALESCE(CAST(NEW.delivered_at AS CHAR), 'NULL'),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_shipments_after_update`$$
CREATE TRIGGER `trg_shipments_after_update` AFTER UPDATE ON `tb_shipments`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_shipments', 'Update', USER(), NOW(),
         CONCAT(
            'Envío modificado. ID=', NEW.ID,
            ' | order_ID: ', OLD.order_ID,
            ' -> ', NEW.order_ID,
            ' | carrier_ID: ', OLD.carrier_ID,
            ' -> ', NEW.carrier_ID,
            ' | consolidation_ID: ', COALESCE(CAST(OLD.consolidation_ID AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.consolidation_ID AS CHAR), 'NULL'),
            ' | origin_address_ID: ', OLD.origin_address_ID,
            ' -> ', NEW.origin_address_ID,
            ' | destination_address_ID: ', OLD.destination_address_ID,
            ' -> ', NEW.destination_address_ID,
            ' | tracking_number: ', COALESCE(OLD.tracking_number, 'NULL'),
            ' -> ', COALESCE(NEW.tracking_number, 'NULL'),
            ' | shipping_cost: ', OLD.shipping_cost,
            ' -> ', NEW.shipping_cost,
            ' | shipment_status: ', OLD.shipment_status,
            ' -> ', NEW.shipment_status,
            ' | shipped_at: ', COALESCE(CAST(OLD.shipped_at AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.shipped_at AS CHAR), 'NULL'),
            ' | delivered_at: ', COALESCE(CAST(OLD.delivered_at AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.delivered_at AS CHAR), 'NULL'),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_shipments_after_delete`$$
CREATE TRIGGER `trg_shipments_after_delete` AFTER DELETE ON `tb_shipments`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_shipments', 'Delete', USER(), NOW(),
         CONCAT(
            'Envío eliminado. ID=', OLD.ID,
            ', order_ID=', OLD.order_ID,
            ', carrier_ID=', OLD.carrier_ID,
            ', consolidation_ID=', COALESCE(CAST(OLD.consolidation_ID AS CHAR), 'NULL'),
            ', origin_address_ID=', OLD.origin_address_ID,
            ', destination_address_ID=', OLD.destination_address_ID,
            ', tracking_number=', COALESCE(OLD.tracking_number, 'NULL'),
            ', shipping_cost=', OLD.shipping_cost,
            ', shipment_status=', OLD.shipment_status,
            ', shipped_at=', COALESCE(CAST(OLD.shipped_at AS CHAR), 'NULL'),
            ', delivered_at=', COALESCE(CAST(OLD.delivered_at AS CHAR), 'NULL'),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_artisan_payouts
DROP TRIGGER IF EXISTS `trg_artisan_payouts_after_insert`$$
CREATE TRIGGER `trg_artisan_payouts_after_insert` AFTER INSERT ON `tb_artisan_payouts`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_artisan_payouts', 'Create', USER(), NOW(),
         CONCAT(
            'Liquidación a artesano creada. ID=', NEW.ID,
            ', artisan_ID=', NEW.artisan_ID,
            ', period_start=', NEW.period_start,
            ', period_end=', NEW.period_end,
            ', gross_amount=', NEW.gross_amount,
            ', commission_amount=', NEW.commission_amount,
            ', net_amount=', NEW.net_amount,
            ', payout_status=', NEW.payout_status,
            ', payout_method=', NEW.payout_method,
            ', paid_at=', COALESCE(CAST(NEW.paid_at AS CHAR), 'NULL'),
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_artisan_payouts_after_update`$$
CREATE TRIGGER `trg_artisan_payouts_after_update` AFTER UPDATE ON `tb_artisan_payouts`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_artisan_payouts', 'Update', USER(), NOW(),
         CONCAT(
            'Liquidación a artesano modificada. ID=', NEW.ID,
            ' | artisan_ID: ', OLD.artisan_ID,
            ' -> ', NEW.artisan_ID,
            ' | period_start: ', OLD.period_start,
            ' -> ', NEW.period_start,
            ' | period_end: ', OLD.period_end,
            ' -> ', NEW.period_end,
            ' | gross_amount: ', OLD.gross_amount,
            ' -> ', NEW.gross_amount,
            ' | commission_amount: ', OLD.commission_amount,
            ' -> ', NEW.commission_amount,
            ' | net_amount: ', OLD.net_amount,
            ' -> ', NEW.net_amount,
            ' | payout_status: ', OLD.payout_status,
            ' -> ', NEW.payout_status,
            ' | payout_method: ', OLD.payout_method,
            ' -> ', NEW.payout_method,
            ' | paid_at: ', COALESCE(CAST(OLD.paid_at AS CHAR), 'NULL'),
            ' -> ', COALESCE(CAST(NEW.paid_at AS CHAR), 'NULL'),
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_artisan_payouts_after_delete`$$
CREATE TRIGGER `trg_artisan_payouts_after_delete` AFTER DELETE ON `tb_artisan_payouts`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_artisan_payouts', 'Delete', USER(), NOW(),
         CONCAT(
            'Liquidación a artesano eliminada. ID=', OLD.ID,
            ', artisan_ID=', OLD.artisan_ID,
            ', period_start=', OLD.period_start,
            ', period_end=', OLD.period_end,
            ', gross_amount=', OLD.gross_amount,
            ', commission_amount=', OLD.commission_amount,
            ', net_amount=', OLD.net_amount,
            ', payout_status=', OLD.payout_status,
            ', payout_method=', OLD.payout_method,
            ', paid_at=', COALESCE(CAST(OLD.paid_at AS CHAR), 'NULL'),
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

-- tb_usability_tests
DROP TRIGGER IF EXISTS `trg_usability_tests_after_insert`$$
CREATE TRIGGER `trg_usability_tests_after_insert` AFTER INSERT ON `tb_usability_tests`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_usability_tests', 'Create', USER(), NOW(),
         CONCAT(
            'Prueba de usabilidad creada. ID=', NEW.ID,
            ', user_ID=', NEW.user_ID,
            ', sprint=', NEW.sprint,
            ', task_name=', NEW.task_name,
            ', completed=', CAST(NEW.completed AS UNSIGNED),
            ', duration_seconds=', NEW.duration_seconds,
            ', help_needed=', CAST(NEW.help_needed AS UNSIGNED),
            ', satisfaction_score=', NEW.satisfaction_score,
            ', feedback=', COALESCE(NEW.feedback, 'NULL'),
            ', test_date=', NEW.test_date,
            ', status=', CAST(NEW.status AS UNSIGNED),
            ', creation_date=', NEW.creation_date
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_usability_tests_after_update`$$
CREATE TRIGGER `trg_usability_tests_after_update` AFTER UPDATE ON `tb_usability_tests`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_usability_tests', 'Update', USER(), NOW(),
         CONCAT(
            'Prueba de usabilidad modificada. ID=', NEW.ID,
            ' | user_ID: ', OLD.user_ID,
            ' -> ', NEW.user_ID,
            ' | sprint: ', OLD.sprint,
            ' -> ', NEW.sprint,
            ' | task_name: ', OLD.task_name,
            ' -> ', NEW.task_name,
            ' | completed: ', CAST(OLD.completed AS UNSIGNED),
            ' -> ', CAST(NEW.completed AS UNSIGNED),
            ' | duration_seconds: ', OLD.duration_seconds,
            ' -> ', NEW.duration_seconds,
            ' | help_needed: ', CAST(OLD.help_needed AS UNSIGNED),
            ' -> ', CAST(NEW.help_needed AS UNSIGNED),
            ' | satisfaction_score: ', OLD.satisfaction_score,
            ' -> ', NEW.satisfaction_score,
            ' | feedback: ', COALESCE(OLD.feedback, 'NULL'),
            ' -> ', COALESCE(NEW.feedback, 'NULL'),
            ' | test_date: ', OLD.test_date,
            ' -> ', NEW.test_date,
            ' | status: ', CAST(OLD.status AS UNSIGNED),
            ' -> ', CAST(NEW.status AS UNSIGNED)
        ),
         b'1');
END$$

DROP TRIGGER IF EXISTS `trg_usability_tests_after_delete`$$
CREATE TRIGGER `trg_usability_tests_after_delete` AFTER DELETE ON `tb_usability_tests`
FOR EACH ROW
BEGIN
    INSERT INTO `tb_logs`
        (`table_name`, `table_operation`, `db_users`, `operation_date`, `table_description`, `operation_status`)
    VALUES
        ('tb_usability_tests', 'Delete', USER(), NOW(),
         CONCAT(
            'Prueba de usabilidad eliminada. ID=', OLD.ID,
            ', user_ID=', OLD.user_ID,
            ', sprint=', OLD.sprint,
            ', task_name=', OLD.task_name,
            ', completed=', CAST(OLD.completed AS UNSIGNED),
            ', duration_seconds=', OLD.duration_seconds,
            ', help_needed=', CAST(OLD.help_needed AS UNSIGNED),
            ', satisfaction_score=', OLD.satisfaction_score,
            ', feedback=', COALESCE(OLD.feedback, 'NULL'),
            ', test_date=', OLD.test_date,
            ', status=', CAST(OLD.status AS UNSIGNED),
            ', creation_date=', OLD.creation_date
        ),
         b'1');
END$$

DELIMITER ;

-- ---------------------------------------------------------------------
-- 5. VISTAS DE TRAZABILIDAD (1 por tabla)
-- ---------------------------------------------------------------------

CREATE OR REPLACE VIEW `vw_trazabilidad_roles` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tbc_roles'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_regions` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tbc_regions'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_categories` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tbc_categories'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_craft_techniques` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tbc_craft_techniques'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_payment_methods_types` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tbc_payment_methods_types'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_shipping_carriers` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tbc_shipping_carriers'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_users` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_users'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_people` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_people'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_user_addresses` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_user_addresses'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_artisan_profiles` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_artisan_profiles'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_products` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_products'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_products_categories` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tbd_products_categories'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_product_images` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_product_images'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_authenticity_certificates` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_authenticity_certificates'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_carts` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_carts'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_cart_items` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tbd_cart_items'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_orders` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_orders'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_order_items` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tbd_order_items'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_payments` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_payments'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_payment_transactions` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_payment_transactions'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_shipment_consolidations` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_shipment_consolidations'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_shipments` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_shipments'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_artisan_payouts` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_artisan_payouts'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

CREATE OR REPLACE VIEW `vw_trazabilidad_usability_tests` AS
SELECT
    `tb_logs`.`ID`                AS `log_id`,
    `tb_logs`.`table_name`        AS `table_name`,
    `tb_logs`.`table_operation`   AS `operacion`,
    `tb_logs`.`db_users`          AS `usuario_bd`,
    `tb_logs`.`operation_date`    AS `fecha_operacion`,
    `tb_logs`.`table_description` AS `detalle_cambio`,
    `tb_logs`.`operation_status`  AS `estado_operacion`
FROM `tb_logs`
WHERE `tb_logs`.`table_name` = 'tb_usability_tests'
ORDER BY `tb_logs`.`operation_date` DESC, `tb_logs`.`ID` DESC;

-- ---------------------------------------------------------------------
-- 6. DATOS DE PRUEBA (ficticios). Los triggers registran cada INSERT en tb_logs.
--    Contraseña de demostración de todos los usuarios: Demo#2026 (SHA-256).
--    En producción usar bcrypt/argon2 desde la aplicación.
-- ---------------------------------------------------------------------

INSERT INTO `tbc_roles` (`ID`, `name`, `description`) VALUES
  (1, 'Administrador', 'Gestiona usuarios, ventas, comisiones y métricas globales de la plataforma'),
  (2, 'Artesano', 'Publica y administra sus productos, inventario y pedidos'),
  (3, 'Cliente', 'Explora el catálogo, compra y da seguimiento a sus pedidos');

INSERT INTO `tbc_regions` (`ID`, `name`, `state`, `region_type`, `latitude`, `longitude`, `is_collection_hub`) VALUES
  (1, 'Xicotepec de Juárez', 'Puebla', 'Municipio', 20.2762, -97.9566, 0),
  (2, 'Huauchinango', 'Puebla', 'Municipio', 20.1757, -98.0527, 0),
  (3, 'Zacatlán', 'Puebla', 'Municipio', 19.9333, -97.9667, 0),
  (4, 'Cuetzalan del Progreso', 'Puebla', 'Municipio', 20.0206, -97.524, 0),
  (5, 'Pahuatlán', 'Puebla', 'Municipio', 20.27, -98.17, 0),
  (6, 'Centro de acopio Xicotepec', 'Puebla', 'Centro de acopio', 20.278, -97.958, 1),
  (7, 'Ciudad de México', 'Ciudad de México', 'Ciudad destino', 19.4326, -99.1332, 0),
  (8, 'Puebla de Zaragoza', 'Puebla', 'Ciudad destino', 19.0414, -98.2063, 0),
  (9, 'Guadalajara', 'Jalisco', 'Ciudad destino', 20.6597, -103.3496, 0),
  (10, 'Monterrey', 'Nuevo León', 'Ciudad destino', 25.6866, -100.3161, 0);

INSERT INTO `tbc_categories` (`ID`, `name`, `description`, `sup_id_category`) VALUES
  (1, 'Textiles', 'Prendas y piezas elaboradas en telar o con bordado', NULL),
  (2, 'Cerámica y barro', 'Piezas de alfarería tradicional', NULL),
  (3, 'Madera y talla', 'Objetos tallados en madera', NULL),
  (4, 'Papel amate', 'Piezas elaboradas con papel amate', NULL),
  (5, 'Joyería y accesorios', 'Accesorios artesanales', NULL),
  (6, 'Cestería y fibras', 'Canastos y piezas de fibras vegetales', NULL),
  (7, 'Bordados', 'Piezas bordadas a mano', 1),
  (8, 'Quechquémitl y rebozos', 'Prendas tradicionales de tela', 1),
  (9, 'Ropa tradicional', 'Blusas, fajas y vestimenta típica', 1),
  (10, 'Decoración del hogar', 'Artículos decorativos y utilitarios', NULL);

INSERT INTO `tbc_craft_techniques` (`ID`, `name`, `description`, `main_material`, `origin_region_ID`) VALUES
  (1, 'Telar de cintura', 'Tejido tradicional en telar de cintura', 'Algodón y lana', 4),
  (2, 'Bordado a mano', 'Bordado con hilo de colores sobre manta o tela', 'Hilo de algodón', 1),
  (3, 'Papel amate', 'Elaboración de papel a partir de corteza de árbol', 'Corteza de jonote', 5),
  (4, 'Talla en madera', 'Talla manual de objetos decorativos y utilitarios', 'Madera local', 3),
  (5, 'Cestería de fibras vegetales', 'Tejido de canastos con fibras naturales', 'Carrizo y otate', 2),
  (6, 'Alfarería de barro', 'Modelado y cocción de piezas de barro', 'Barro rojo', 1);

INSERT INTO `tbc_payment_methods_types` (`ID`, `name`, `code`, `is_cash`, `description`) VALUES
  (1, 'Tarjeta de crédito/débito', 'CARD', 0, 'Pago con tarjeta mediante pasarela segura'),
  (2, 'OXXO Pay', 'OXXO', 1, 'Referencia de pago para liquidar en efectivo'),
  (3, 'Transferencia SPEI', 'SPEI', 0, 'Transferencia bancaria interbancaria'),
  (4, 'Mercado Pago', 'MP_WALLET', 0, 'Pago con cuenta o billetera Mercado Pago');

INSERT INTO `tbc_shipping_carriers` (`ID`, `name`, `carrier_type`, `contact_phone`, `api_available`, `base_rate`, `rate_per_kg`) VALUES
  (1, 'Correos de México', 'Nacional', '5555550101', 1, 85.0, 12.0),
  (2, 'Paquetería local Sierra Norte', 'Local', '7615550102', 0, 45.0, 8.0),
  (3, 'Recolección Serranía (acopio)', 'Recolección propia', '7615550103', 0, 0.0, 0.0);

INSERT INTO `tb_users` (`ID`, `email`, `nick`, `password`, `role_ID`) VALUES
  (1, 'admin.serrania@example.com', 'admin_serrania', '163ad2970e1415a3a48e28676e0a5aae2cf7f898745611b7c61b84e7282a70f7', 1),
  (2, 'maria.hernandez@example.com', 'maria_hernandez', '163ad2970e1415a3a48e28676e0a5aae2cf7f898745611b7c61b84e7282a70f7', 2),
  (3, 'juan.perez@example.com', 'juan_perez', '163ad2970e1415a3a48e28676e0a5aae2cf7f898745611b7c61b84e7282a70f7', 2),
  (4, 'rosa.martinez@example.com', 'rosa_martinez', '163ad2970e1415a3a48e28676e0a5aae2cf7f898745611b7c61b84e7282a70f7', 2),
  (5, 'pedro.cruz@example.com', 'pedro_cruz', '163ad2970e1415a3a48e28676e0a5aae2cf7f898745611b7c61b84e7282a70f7', 2),
  (6, 'ana.lopez@example.com', 'ana_lopez', '163ad2970e1415a3a48e28676e0a5aae2cf7f898745611b7c61b84e7282a70f7', 3),
  (7, 'carlos.ramirez@example.com', 'carlos_ramirez', '163ad2970e1415a3a48e28676e0a5aae2cf7f898745611b7c61b84e7282a70f7', 3),
  (8, 'lucia.fernandez@example.com', 'lucia_fernandez', '163ad2970e1415a3a48e28676e0a5aae2cf7f898745611b7c61b84e7282a70f7', 3);

INSERT INTO `tb_people` (`ID`, `user_ID`, `first_name`, `last_name`, `second_last_name`, `phone`, `birth_date`, `native_language`, `prefers_large_text`) VALUES
  (1, 1, 'Administrador', 'Serranía', NULL, '7615550001', NULL, 'Español', 0),
  (2, 2, 'María', 'Hernández', 'Cortés', '7615550002', '1978-03-14', 'Náhuatl', 1),
  (3, 3, 'Juan', 'Pérez', 'Santiago', '7615550003', '1971-09-02', 'Otomí', 1),
  (4, 4, 'Rosa', 'Martínez', 'Ramos', '7615550004', '1985-06-21', 'Español', 0),
  (5, 5, 'Pedro', 'Cruz', 'Vázquez', '7615550005', '1969-12-30', 'Totonaco', 1),
  (6, 6, 'Ana', 'López', 'García', '5555550006', '1990-04-18', 'Español', 0),
  (7, 7, 'Carlos', 'Ramírez', 'Soto', '3335550007', '1987-11-05', 'Español', 0),
  (8, 8, 'Lucía', 'Fernández', 'Ortiz', '2225550008', '1993-08-27', 'Español', 0);

INSERT INTO `tb_user_addresses` (`ID`, `user_ID`, `region_ID`, `address_type`, `street`, `ext_number`, `int_number`, `neighborhood`, `postal_code`, `reference_notes`, `is_default`) VALUES
  (1, 2, 4, 'Taller/Recolección', 'Calle Morelos', '12', NULL, 'Centro', '73560', 'Frente a la plaza principal', 1),
  (2, 3, 5, 'Taller/Recolección', 'Calle Hidalgo', '7', NULL, 'San Pablito', '73100', 'Casa con portón verde', 1),
  (3, 4, 3, 'Taller/Recolección', 'Avenida Juárez', '45', NULL, 'Centro', '73310', 'A un costado del mercado', 1),
  (4, 5, 1, 'Taller/Recolección', 'Calle Reforma', '28', NULL, 'Barrio Alto', '73080', 'Entrada por callejón lateral', 1),
  (5, 6, 7, 'Envío', 'Calle Durango', '210', '5B', 'Roma Norte', '06700', 'Dejar con portería', 1),
  (6, 7, 9, 'Envío', 'Avenida Chapultepec', '88', NULL, 'Americana', '44160', 'Edificio azul', 1),
  (7, 8, 8, 'Envío', 'Calle 5 de Mayo', '301', '2', 'Centro Histórico', '72000', 'Timbre del segundo piso', 1);

INSERT INTO `tb_artisan_profiles` (`ID`, `user_ID`, `region_ID`, `workshop_name`, `biography`, `cultural_story`, `profile_photo_url`, `commission_percent`, `payout_method`, `payout_account`, `verified`, `verification_date`) VALUES
  (1, 2, 4, 'Taller Tejidos Cuetzalan', 'Tejedora de telar de cintura con más de 30 años de experiencia.', 'Heredó la técnica de su madre y abuela, y la enseña a nuevas generaciones.', 'https://serrania-marketplace.example/img/artisans/maria.jpg', 8.0, 'Transferencia SPEI', '000000000000000001', 1, '2026-10-05 12:00:00'),
  (2, 3, 5, 'Amate San Pablito', 'Elabora papel amate de forma tradicional.', 'Su familia conserva el proceso ancestral de elaboración del papel.', 'https://serrania-marketplace.example/img/artisans/juan.jpg', 8.0, 'Transferencia SPEI', '000000000000000002', 1, '2026-10-05 12:30:00'),
  (3, 4, 3, 'Maderas Zacatlán', 'Talladora de madera especializada en cajas y utensilios.', NULL, 'https://serrania-marketplace.example/img/artisans/rosa.jpg', 8.0, 'Retiro en efectivo', NULL, 1, '2026-10-06 10:00:00'),
  (4, 5, 1, 'Barro de la Sierra', 'Alfarero de tradición familiar en Xicotepec.', 'Trabaja el barro rojo con técnicas totonacas.', 'https://serrania-marketplace.example/img/artisans/pedro.jpg', 7.5, 'OXXO', NULL, 1, '2026-10-06 11:00:00');

INSERT INTO `tb_products` (`ID`, `artisan_ID`, `sku`, `name`, `description`, `price`, `stock`, `weight_kg`, `dimensions_cm`, `materials`, `publication_status`) VALUES
  (1, 1, 'SRN-TEX-0001', 'Quechquémitl bordado a mano', 'Prenda tradicional bordada a mano con motivos florales.', 1450.0, 6, 0.45, '70x70', 'Algodón e hilo de colores', 'Publicado'),
  (2, 1, 'SRN-TEX-0002', 'Faja de telar de cintura', 'Faja tejida con diseños geométricos tradicionales.', 680.0, 12, 0.3, '200x12', 'Algodón', 'Publicado'),
  (3, 2, 'SRN-AMA-0001', 'Mural de papel amate', 'Mural decorativo de papel amate con figuras tradicionales.', 520.0, 15, 0.2, '40x60', 'Corteza de jonote', 'Publicado'),
  (4, 2, 'SRN-AMA-0002', 'Set de separadores de amate (5 piezas)', 'Separadores de libro de papel amate.', 180.0, 40, 0.1, '5x15', 'Corteza de jonote', 'Publicado'),
  (5, 3, 'SRN-MAD-0001', 'Caja tallada en madera', 'Caja con tapa tallada a mano.', 890.0, 8, 1.2, '20x15x10', 'Madera local', 'Publicado'),
  (6, 3, 'SRN-MAD-0002', 'Cuchara de madera tallada', 'Cuchara utilitaria tallada a mano.', 150.0, 30, 0.15, '30x6', 'Madera local', 'Publicado'),
  (7, 4, 'SRN-BAR-0001', 'Jarra de barro', 'Jarra de barro rojo cocida a baja temperatura.', 420.0, 10, 1.8, '25x18', 'Barro rojo', 'Publicado'),
  (8, 4, 'SRN-BAR-0002', 'Olla decorativa (borrador)', 'Olla en preparación; pendiente de fotografías.', 360.0, 0, 2.1, '30x30', 'Barro rojo', 'Borrador');

INSERT INTO `tbd_products_categories` (`ID`, `product_ID`, `category_ID`) VALUES
  (1, 1, 8),
  (2, 2, 7),
  (3, 2, 1),
  (4, 3, 4),
  (5, 4, 4),
  (6, 5, 3),
  (7, 6, 3),
  (8, 7, 2),
  (9, 8, 2),
  (10, 7, 10);

INSERT INTO `tb_product_images` (`ID`, `product_ID`, `image_url`, `alt_text`, `is_main`, `sort_order`, `file_size_kb`) VALUES
  (1, 1, 'https://serrania-marketplace.example/img/products/1-main.jpg', 'Quechquémitl bordado con flores de colores', 1, 0, 180),
  (2, 1, 'https://serrania-marketplace.example/img/products/1-detail.jpg', 'Detalle del bordado a mano', 0, 1, 150),
  (3, 2, 'https://serrania-marketplace.example/img/products/2-main.jpg', 'Faja tejida con grecas geométricas', 1, 0, 160),
  (4, 3, 'https://serrania-marketplace.example/img/products/3-main.jpg', 'Mural de papel amate con figuras', 1, 0, 170),
  (5, 4, 'https://serrania-marketplace.example/img/products/4-main.jpg', 'Cinco separadores de amate', 1, 0, 120),
  (6, 5, 'https://serrania-marketplace.example/img/products/5-main.jpg', 'Caja de madera con tapa tallada', 1, 0, 190),
  (7, 6, 'https://serrania-marketplace.example/img/products/6-main.jpg', 'Cuchara de madera tallada a mano', 1, 0, 110),
  (8, 7, 'https://serrania-marketplace.example/img/products/7-main.jpg', 'Jarra de barro rojo', 1, 0, 175),
  (9, 7, 'https://serrania-marketplace.example/img/products/7-detail.jpg', 'Asa de la jarra de barro', 0, 1, 140);

INSERT INTO `tb_authenticity_certificates` (`ID`, `product_ID`, `technique_ID`, `qr_code`, `qr_url`, `creator_story`, `collective_property_notice`, `issue_date`) VALUES
  (1, 1, 2, 'SRN-QR-0001-C4CA4238', 'https://serrania-marketplace.example/autenticidad/SRN-QR-0001-C4CA4238', 'Bordado realizado por María Hernández en Cuetzalan.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-10-20 09:00:00'),
  (2, 2, 1, 'SRN-QR-0002-C81E728D', 'https://serrania-marketplace.example/autenticidad/SRN-QR-0002-C81E728D', 'Tejido en telar de cintura por María Hernández.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-10-20 09:00:00'),
  (3, 3, 3, 'SRN-QR-0003-ECCBC87E', 'https://serrania-marketplace.example/autenticidad/SRN-QR-0003-ECCBC87E', 'Papel elaborado por Juan Pérez en San Pablito.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-10-20 09:00:00'),
  (4, 4, 3, 'SRN-QR-0004-A87FF679', 'https://serrania-marketplace.example/autenticidad/SRN-QR-0004-A87FF679', 'Papel elaborado por Juan Pérez en San Pablito.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-10-20 09:00:00'),
  (5, 5, 4, 'SRN-QR-0005-E4DA3B7F', 'https://serrania-marketplace.example/autenticidad/SRN-QR-0005-E4DA3B7F', 'Tallado a mano por Rosa Martínez en Zacatlán.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-10-20 09:00:00'),
  (6, 6, 4, 'SRN-QR-0006-1679091C', 'https://serrania-marketplace.example/autenticidad/SRN-QR-0006-1679091C', 'Tallada a mano por Rosa Martínez en Zacatlán.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-10-20 09:00:00'),
  (7, 7, 6, 'SRN-QR-0007-8F14E45F', 'https://serrania-marketplace.example/autenticidad/SRN-QR-0007-8F14E45F', 'Modelada y cocida por Pedro Cruz en Xicotepec.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-10-20 09:00:00');

INSERT INTO `tb_carts` (`ID`, `user_ID`, `cart_status`) VALUES
  (1, 6, 'Convertido'),
  (2, 7, 'Convertido'),
  (3, 8, 'Activo');

INSERT INTO `tbd_cart_items` (`ID`, `cart_ID`, `product_ID`, `quantity`, `unit_price`) VALUES
  (1, 1, 1, 1, 1450.0),
  (2, 1, 3, 2, 520.0),
  (3, 2, 5, 1, 890.0),
  (4, 2, 7, 1, 420.0),
  (5, 3, 2, 1, 680.0),
  (6, 3, 4, 3, 180.0);

INSERT INTO `tb_orders` (`ID`, `buyer_ID`, `shipping_address_ID`, `subtotal`, `shipping_total`, `commission_total`, `total`, `order_status`, `notes`) VALUES
  (1, 6, 5, 2490.0, 180.0, 199.2, 2670.0, 'Entregado', 'Pedido de demostración consolidado hacia CDMX'),
  (2, 7, 6, 1310.0, 220.0, 102.7, 1530.0, 'Enviado', 'Pedido de demostración hacia Guadalajara'),
  (3, 8, 7, 1220.0, 150.0, 97.6, 1370.0, 'Pendiente de pago', 'Pago pendiente por OXXO Pay');

INSERT INTO `tbd_order_items` (`ID`, `order_ID`, `product_ID`, `artisan_ID`, `quantity`, `unit_price`, `commission_percent`, `commission_amount`, `item_status`) VALUES
  (1, 1, 1, 1, 1, 1450.0, 8.0, 116.0, 'Entregado'),
  (2, 1, 3, 2, 2, 520.0, 8.0, 83.2, 'Entregado'),
  (3, 2, 5, 3, 1, 890.0, 8.0, 71.2, 'Enviado'),
  (4, 2, 7, 4, 1, 420.0, 7.5, 31.5, 'Enviado'),
  (5, 3, 2, 1, 1, 680.0, 8.0, 54.4, 'Pendiente'),
  (6, 3, 4, 2, 3, 180.0, 8.0, 43.2, 'Pendiente');

INSERT INTO `tb_payments` (`ID`, `order_ID`, `payment_method_type_ID`, `gateway`, `amount`, `currency`, `payment_status`, `external_reference`, `is_sandbox`, `paid_at`) VALUES
  (1, 1, 1, 'Stripe', 2670.0, 'MXN', 'Pagado', 'pi_sandbox_0001', 1, '2026-11-10 14:32:10'),
  (2, 2, 4, 'Mercado Pago', 1530.0, 'MXN', 'Pagado', 'mp_sandbox_0002', 1, '2026-11-25 18:05:41'),
  (3, 3, 2, 'Stripe', 1370.0, 'MXN', 'Pendiente', 'oxxo_sandbox_0003', 1, NULL);

INSERT INTO `tb_payment_transactions` (`ID`, `payment_ID`, `event_type`, `amount`, `result`, `response_code`, `response_message`) VALUES
  (1, 1, 'Rechazo', 2670.0, 'Fallida', 'card_declined', 'Tarjeta rechazada en el primer intento'),
  (2, 1, 'Autorización', 2670.0, 'Exitosa', 'approved', 'Autorización aprobada'),
  (3, 1, 'Captura', 2670.0, 'Exitosa', 'captured', 'Cargo capturado'),
  (4, 2, 'Autorización', 1530.0, 'Exitosa', 'approved', 'Autorización aprobada'),
  (5, 2, 'Captura', 1530.0, 'Exitosa', 'captured', 'Cargo capturado'),
  (6, 3, 'Intento', 1370.0, 'Pendiente', 'pending', 'Referencia OXXO generada; esperando pago');

INSERT INTO `tb_shipment_consolidations` (`ID`, `origin_region_ID`, `destination_region_ID`, `planned_date`, `total_weight_kg`, `estimated_cost`, `estimated_savings`, `route_summary`, `consolidation_status`) VALUES
  (1, 6, 7, '2026-11-12', 0.85, 180.0, 95.0, 'Centro de acopio Xicotepec -> Puebla de Zaragoza -> Ciudad de México (≈320 km, ≈5.5 h)', 'Completada'),
  (2, 6, 9, '2026-11-27', 3.0, 220.0, 120.0, 'Centro de acopio Xicotepec -> Ciudad de México -> Guadalajara (≈790 km, ≈11 h)', 'En tránsito'),
  (3, 6, 8, '2026-12-12', 0.6, 150.0, 60.0, 'Centro de acopio Xicotepec -> Puebla de Zaragoza (≈190 km, ≈3.5 h)', 'Propuesta');

INSERT INTO `tb_shipments` (`ID`, `order_ID`, `carrier_ID`, `consolidation_ID`, `origin_address_ID`, `destination_address_ID`, `tracking_number`, `shipping_cost`, `shipment_status`, `shipped_at`, `delivered_at`) VALUES
  (1, 1, 1, 1, 1, 5, 'CM-DEMO-0001', 90.0, 'Entregada', '2026-11-12 09:00:00', '2026-11-18 16:20:00'),
  (2, 1, 1, 1, 2, 5, 'CM-DEMO-0002', 90.0, 'Entregada', '2026-11-12 09:30:00', '2026-11-18 16:25:00'),
  (3, 2, 1, 2, 3, 6, 'CM-DEMO-0003', 110.0, 'En tránsito', '2026-11-27 10:00:00', NULL),
  (4, 2, 1, 2, 4, 6, 'CM-DEMO-0004', 110.0, 'En tránsito', '2026-11-27 10:30:00', NULL);

INSERT INTO `tb_artisan_payouts` (`ID`, `artisan_ID`, `period_start`, `period_end`, `gross_amount`, `commission_amount`, `net_amount`, `payout_status`, `payout_method`, `paid_at`) VALUES
  (1, 1, '2026-11-01', '2026-11-30', 1450.0, 116.0, 1334.0, 'Pagado', 'Transferencia SPEI', '2026-12-02 12:00:00'),
  (2, 2, '2026-11-01', '2026-11-30', 1040.0, 83.2, 956.8, 'Procesado', 'Transferencia SPEI', NULL),
  (3, 3, '2026-11-01', '2026-11-30', 890.0, 71.2, 818.8, 'Pendiente', 'Retiro en efectivo', NULL);

INSERT INTO `tb_usability_tests` (`ID`, `user_ID`, `sprint`, `task_name`, `completed`, `duration_seconds`, `help_needed`, `satisfaction_score`, `feedback`) VALUES
  (1, 2, 2, 'Registrar un producto con fotografía', 1, 280, 1, 4, 'Pidió apoyo para subir la foto; botones claros.'),
  (2, 3, 2, 'Registrar un producto con fotografía', 1, 240, 0, 5, 'Sin dificultades.'),
  (3, 4, 2, 'Actualizar inventario de un producto', 1, 95, 0, 5, 'Rápido y sencillo.'),
  (4, 5, 2, 'Consultar un pedido nuevo', 0, 420, 1, 3, 'No encontró el menú de pedidos; sugiere un ícono más grande.'),
  (5, 6, 3, 'Completar una compra con tarjeta', 1, 310, 0, 4, 'Proceso claro.'),
  (6, 7, 3, 'Filtrar el catálogo por región', 1, 60, 0, 5, 'Filtro muy útil.');

-- ---------------------------------------------------------------------
-- 7. VERIFICACIÓN (solo lectura)
-- ---------------------------------------------------------------------
-- Tablas, triggers y vistas creados
SELECT
  (SELECT COUNT(*) FROM information_schema.TABLES   WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE') AS tablas,
  (SELECT COUNT(*) FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = DATABASE())                              AS triggers,
  (SELECT COUNT(*) FROM information_schema.VIEWS    WHERE TABLE_SCHEMA = DATABASE())                                AS vistas;

-- Cada tabla debe tener exactamente 3 triggers
SELECT EVENT_OBJECT_TABLE AS tabla, COUNT(*) AS triggers
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA = DATABASE()
GROUP BY EVENT_OBJECT_TABLE ORDER BY tabla;

-- Operaciones registradas por tabla
SELECT table_name, table_operation, COUNT(*) AS registros
FROM tb_logs GROUP BY table_name, table_operation ORDER BY table_name;

-- ---------------------------------------------------------------------
-- 8. PRUEBA SUGERIDA DE TRAZABILIDAD (descomentar para ejecutar)
-- ---------------------------------------------------------------------
-- UPDATE tb_products SET stock = stock - 1, price = 1500.00 WHERE ID = 1;
-- UPDATE tb_orders   SET order_status = 'Pagado' WHERE ID = 3;
-- DELETE FROM tbd_cart_items WHERE ID = 6;
-- SELECT * FROM vw_trazabilidad_products;
-- SELECT * FROM vw_trazabilidad_orders;
-- SELECT * FROM vw_trazabilidad_cart_items;
