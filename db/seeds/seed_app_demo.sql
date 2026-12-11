-- =====================================================================
--  SERRANÍA MARKETPLACE · Datos demo ampliados para la aplicación web
--  Ejecutar DESPUÉS de serrania_marketplace_db.sql
--  Contraseña de todos los usuarios demo: Serrania#2026
--  (hash PBKDF2-SHA256 con sal aleatoria por usuario)
-- =====================================================================

USE `db_serrania_marketplace`;
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- Artesanos adicionales
-- ---------------------------------------------------------------------
INSERT INTO `tb_users` (`ID`, `email`, `nick`, `password`, `role_ID`) VALUES
  (9,  'elena.santiago@example.com', 'elena_santiago', 'pbkdf2$210000$fbb7a3e9ff48614f8c39a456e1d324a6$15f4f5ec9b66bdd8c366bb89c858f43fd1d09d37b596b41789caa8694b8c2884', 2),
  (10, 'miguel.tellez@example.com',  'miguel_tellez',  'pbkdf2$210000$414c8dd4653724024931e9ff2699c798$e168adc693b41698cebcc85b461c024632ea69ac1d2db58e2289842e73328f6e', 2),
  (11, 'sofia.reyes@example.com',    'sofia_reyes',    'pbkdf2$210000$676b3c8635bba3c5d3d6f213df40e523$c77c038bd0fa9160490f551dc2302eb4318e91aaead0159f12345a7350765e92', 2),
  (12, 'tomas.jimenez@example.com',  'tomas_jimenez',  'pbkdf2$210000$134c764fdd42245acc94d032dfe85779$af92fbf8a5f283de3b3c27aa70c8968219d421910e1abefa1bf96a327b58886e', 2);

INSERT INTO `tb_people` (`ID`, `user_ID`, `first_name`, `last_name`, `second_last_name`, `phone`, `birth_date`, `native_language`, `prefers_large_text`) VALUES
  (9,  9,  'Elena',   'Santiago', 'Hernández', '7615550009', '1982-02-11', 'Náhuatl',   1),
  (10, 10, 'Miguel',  'Téllez',   'Ramírez',   '7615550010', '1975-07-19', 'Español',   0),
  (11, 11, 'Sofía',   'Reyes',    'Morales',   '7615550011', '1991-10-03', 'Español',   0),
  (12, 12, 'Tomás',   'Jiménez',  'Hernández', '7615550012', '1966-05-24', 'Totonaco',  1);

INSERT INTO `tb_user_addresses` (`ID`, `user_ID`, `region_ID`, `address_type`, `street`, `ext_number`, `int_number`, `neighborhood`, `postal_code`, `reference_notes`, `is_default`) VALUES
  (8,  9,  4, 'Taller/Recolección', 'Calle Xochiquetzal', '21', NULL, 'Barrio de los Reyes', '73560', 'Taller con fachada de piedra', 1),
  (9,  10, 2, 'Taller/Recolección', 'Avenida Revolución', '108', NULL, 'Centro', '73160', 'Portón de lámina verde', 1),
  (10, 11, 3, 'Taller/Recolección', 'Calle del Nogal', '9', NULL, 'Barrio El Alto', '73310', 'Casa con balcón de madera', 1),
  (11, 12, 5, 'Taller/Recolección', 'Camino a San Pablito', 'S/N', NULL, 'San Pablito', '73100', 'Junto a la escuela primaria', 1);

INSERT INTO `tb_artisan_profiles` (`ID`, `user_ID`, `region_ID`, `workshop_name`, `biography`, `cultural_story`, `profile_photo_url`, `commission_percent`, `payout_method`, `payout_account`, `verified`, `verification_date`) VALUES
  (5, 9, 4, 'Telar de la Sierra', 'Elena teje en telar de cintura desde los doce años. Su taller da trabajo a seis mujeres de Cuetzalan.', 'Aprendió el arte de su abuela y hoy enseña a las niñas del barrio los diseños de agua y montaña.', '/img/artisans/a5.svg', 8.0, 'Transferencia SPEI', NULL, 1, '2026-10-08 10:00:00'),
  (6, 10, 2, 'Barro y Fuego', 'Miguel modela barro rojo y vidriado tradicional en Huauchinango.', 'Su familia lleva cuatro generaciones cociendo barro en horno de leña.', '/img/artisans/a6.svg', 8.0, 'Transferencia SPEI', NULL, 1, '2026-10-09 11:00:00'),
  (7, 11, 3, 'Joyería Zacatlán', 'Sofía combina plata con ámbar y piedras de la región en piezas únicas.', 'Cada joya lleva el nombre de la comunidad donde fue recolectada la piedra.', '/img/artisans/a7.svg', 9.0, 'Transferencia SPEI', NULL, 1, '2026-10-10 09:30:00'),
  (8, 12, 5, 'Fibras de San Pablito', 'Tomás teje canastas y cestos con carrizo y otate de Pahuatlán.', 'La cestería era el oficio de su padre; hoy la comparte con jóvenes de la comunidad.', '/img/artisans/a8.svg', 7.5, 'OXXO', NULL, 1, '2026-10-11 16:00:00');

-- ---------------------------------------------------------------------
-- Productos adicionales
-- ---------------------------------------------------------------------
INSERT INTO `tb_products` (`ID`, `artisan_ID`, `sku`, `name`, `description`, `price`, `stock`, `weight_kg`, `dimensions_cm`, `materials`, `publication_status`) VALUES
  (9,  1, 'SRN-TEX-0003', 'Blusa bordada de manta', 'Blusa de manta con bordado floral hecho a mano, cuello redondo y mangas cortas.', 450.00, 9, 0.250, '60x50', 'Manta de algodón e hilo bordado', 'Publicado'),
  (10, 1, 'SRN-TEX-0004', 'Rebozo de algodón', 'Rebozo ligero tejido en telar de cintura con flecos anudados a mano.', 950.00, 4, 0.500, '180x70', 'Algodón 100%', 'Publicado'),
  (11, 2, 'SRN-AMA-0003', 'Lámpara de papel amate', 'Lámpara colgante con pantalla de papel amate que filtra una luz cálida.', 640.00, 7, 0.350, '30x30x35', 'Papel amate y madera', 'Publicado'),
  (12, 3, 'SRN-MAD-0003', 'Servilletero tallado', 'Servilletero de madera con tallado geométrico, ideal para mesa familiar.', 220.00, 25, 0.200, '18x8x6', 'Madera de pino', 'Publicado'),
  (13, 3, 'SRN-MAD-0004', 'Bandeja de madera', 'Bandeja ovalada tallada y pulida con aceite natural.', 540.00, 6, 0.900, '45x30x4', 'Madera de encino', 'Publicado'),
  (14, 4, 'SRN-BAR-0003', 'Taza de barro', 'Taza de barro rojo con asa modelada a mano; cada pieza es distinta.', 190.00, 40, 0.400, '10x9', 'Barro rojo', 'Publicado'),
  (15, 4, 'SRN-BAR-0004', 'Maceta de barro', 'Maceta de barro cocida a baja temperatura, con plato incluido.', 320.00, 14, 1.100, '22x20', 'Barro rojo', 'Publicado'),
  (16, 5, 'SRN-TEX-0005', 'Huipil ceremonial', 'Huipil de gala tejido en telar de cintura con bordado de hilos de seda.', 1850.00, 3, 0.600, '90x80', 'Algodón e hilo de seda', 'Publicado'),
  (17, 5, 'SRN-TEX-0006', 'Tapete tejido en telar', 'Tapete rectangular con diseño de montañas y ríos de la Sierra Norte.', 780.00, 8, 1.400, '150x90', 'Lana teñida con tintes naturales', 'Publicado'),
  (18, 6, 'SRN-BAR-0005', 'Cazuela de barro vidriada', 'Cazuela de barro con vidriado interior, apta para cocina de leña.', 360.00, 12, 1.600, '28x12', 'Barro rojo y vidriado', 'Publicado'),
  (19, 7, 'SRN-JOY-0001', 'Collar de plata y ámbar', 'Collar de plata .925 con ámbar de la región, cadena ajustable.', 1290.00, 5, 0.080, '45 cm', 'Plata .925 y ámbar', 'Publicado'),
  (20, 8, 'SRN-CES-0001', 'Canasta de carrizo', 'Canasta tejida a mano con asa reforzada, resistente y ligera.', 410.00, 10, 0.700, '35x30x25', 'Carrizo y otate', 'Publicado');

INSERT INTO `tbd_products_categories` (`ID`, `product_ID`, `category_ID`) VALUES
  (11, 9, 9), (12, 9, 7),
  (13, 10, 8),
  (14, 11, 4), (15, 11, 10),
  (16, 12, 3),
  (17, 13, 3), (18, 13, 10),
  (19, 14, 2), (20, 14, 10),
  (21, 15, 2), (22, 15, 10),
  (23, 16, 9), (24, 16, 7),
  (25, 17, 1), (26, 17, 10),
  (27, 18, 2), (28, 18, 10),
  (29, 19, 5),
  (30, 20, 6), (31, 20, 10);

-- ---------------------------------------------------------------------
-- Imágenes locales (ilustraciones SVG incluidas en app/public/img)
-- ---------------------------------------------------------------------
UPDATE `tb_product_images` SET `image_url` = '/img/products/p1.svg' WHERE `ID` = 1;
UPDATE `tb_product_images` SET `image_url` = '/img/products/p1b.svg' WHERE `ID` = 2;
UPDATE `tb_product_images` SET `image_url` = '/img/products/p2.svg' WHERE `ID` = 3;
UPDATE `tb_product_images` SET `image_url` = '/img/products/p3.svg' WHERE `ID` = 4;
UPDATE `tb_product_images` SET `image_url` = '/img/products/p4.svg' WHERE `ID` = 5;
UPDATE `tb_product_images` SET `image_url` = '/img/products/p5.svg' WHERE `ID` = 6;
UPDATE `tb_product_images` SET `image_url` = '/img/products/p6.svg' WHERE `ID` = 7;
UPDATE `tb_product_images` SET `image_url` = '/img/products/p7.svg' WHERE `ID` = 8;
UPDATE `tb_product_images` SET `image_url` = '/img/products/p7b.svg' WHERE `ID` = 9;

INSERT INTO `tb_product_images` (`ID`, `product_ID`, `image_url`, `alt_text`, `is_main`, `sort_order`, `file_size_kb`) VALUES
  (10, 9,  '/img/products/p9.svg',  'Blusa de manta con bordado floral', 1, 0, 140),
  (11, 10, '/img/products/p10.svg', 'Rebozo de algodón con flecos', 1, 0, 150),
  (12, 11, '/img/products/p11.svg', 'Lámpara de papel amate', 1, 0, 130),
  (13, 12, '/img/products/p12.svg', 'Servilletero de madera tallada', 1, 0, 120),
  (14, 13, '/img/products/p13.svg', 'Bandeja ovalada de madera', 1, 0, 145),
  (15, 14, '/img/products/p14.svg', 'Taza de barro rojo', 1, 0, 115),
  (16, 15, '/img/products/p15.svg', 'Maceta de barro con plato', 1, 0, 125),
  (17, 16, '/img/products/p16.svg', 'Huipil ceremonial bordado', 1, 0, 160),
  (18, 17, '/img/products/p17.svg', 'Tapete tejido con diseño de montañas', 1, 0, 170),
  (19, 18, '/img/products/p18.svg', 'Cazuela de barro vidriada', 1, 0, 135),
  (20, 19, '/img/products/p19.svg', 'Collar de plata con ámbar', 1, 0, 100),
  (21, 20, '/img/products/p20.svg', 'Canasta tejida de carrizo', 1, 0, 130),
  (22, 9,  '/img/products/p9b.svg', 'Detalle del bordado de la blusa', 0, 1, 110),
  (23, 16, '/img/products/p16b.svg','Detalle del bordado del huipil', 0, 1, 120),
  (24, 19, '/img/products/p19b.svg','Detalle del ámbar del collar', 0, 1, 95),
  (25, 20, '/img/products/p20b.svg','Detalle del tejido de la canasta', 0, 1, 105);

UPDATE `tb_artisan_profiles` SET `profile_photo_url` = '/img/artisans/a1.svg' WHERE `ID` = 1;
UPDATE `tb_artisan_profiles` SET `profile_photo_url` = '/img/artisans/a2.svg' WHERE `ID` = 2;
UPDATE `tb_artisan_profiles` SET `profile_photo_url` = '/img/artisans/a3.svg' WHERE `ID` = 3;
UPDATE `tb_artisan_profiles` SET `profile_photo_url` = '/img/artisans/a4.svg' WHERE `ID` = 4;

-- ---------------------------------------------------------------------
-- Certificados de autenticidad para las nuevas piezas
-- ---------------------------------------------------------------------
INSERT INTO `tb_authenticity_certificates` (`ID`, `product_ID`, `technique_ID`, `qr_code`, `qr_url`, `creator_story`, `collective_property_notice`, `issue_date`) VALUES
  (8,  9,  2, 'SRN-QR-0009-45C48CCE', '/autenticidad/SRN-QR-0009-45C48CCE', 'Blusa bordada por María Hernández en Cuetzalan.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-11-01 09:00:00'),
  (9,  10, 1, 'SRN-QR-0010-D3D94468', '/autenticidad/SRN-QR-0010-D3D94468', 'Rebozo tejido en telar de cintura por María Hernández.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-11-01 09:00:00'),
  (10, 11, 3, 'SRN-QR-0011-6512BD43', '/autenticidad/SRN-QR-0011-6512BD43', 'Lámpara elaborada por Juan Pérez en San Pablito.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-11-01 09:00:00'),
  (11, 12, 4, 'SRN-QR-0012-C20AD4D7', '/autenticidad/SRN-QR-0012-C20AD4D7', 'Tallada a mano por Rosa Martínez en Zacatlán.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-11-01 09:00:00'),
  (12, 13, 4, 'SRN-QR-0013-C51CE410', '/autenticidad/SRN-QR-0013-C51CE410', 'Bandeja tallada por Rosa Martínez en Zacatlán.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-11-01 09:00:00'),
  (13, 14, 6, 'SRN-QR-0014-AAB32389', '/autenticidad/SRN-QR-0014-AAB32389', 'Modelada y cocida por Pedro Cruz en Xicotepec.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-11-01 09:00:00'),
  (14, 15, 6, 'SRN-QR-0015-1D7F7ABC', '/autenticidad/SRN-QR-0015-1D7F7ABC', 'Modelada por Pedro Cruz en Xicotepec.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-11-01 09:00:00'),
  (15, 16, 1, 'SRN-QR-0016-D2A1F85B', '/autenticidad/SRN-QR-0016-D2A1F85B', 'Huipil tejido por Elena Santiago en Cuetzalan.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-11-01 09:00:00'),
  (16, 17, 1, 'SRN-QR-0017-8A6C1E24', '/autenticidad/SRN-QR-0017-8A6C1E24', 'Tapete tejido por Elena Santiago en Cuetzalan.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-11-01 09:00:00'),
  (17, 18, 6, 'SRN-QR-0018-9BF31C7F', '/autenticidad/SRN-QR-0018-9BF31C7F', 'Cazuela modelada por Miguel Téllez en Huauchinango.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-11-01 09:00:00'),
  (18, 19, 4, 'SRN-QR-0019-C74D97B0', '/autenticidad/SRN-QR-0019-C74D97B0', 'Collar armado por Sofía Reyes en Zacatlán.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-11-01 09:00:00'),
  (19, 20, 5, 'SRN-QR-0020-70EFDF2E', '/autenticidad/SRN-QR-0020-70EFDF2E', 'Canasta tejida por Tomás Jiménez en Pahuatlán.', 'Técnica y diseños pertenecientes a la comunidad de origen.', '2026-11-01 09:00:00');

-- ---------------------------------------------------------------------
-- Pedidos adicionales para enriquecer paneles
-- ---------------------------------------------------------------------
INSERT INTO `tb_orders` (`ID`, `buyer_ID`, `shipping_address_ID`, `subtotal`, `shipping_total`, `commission_total`, `total`, `order_status`, `notes`) VALUES
  (4, 8, 7, 780.00, 90.00, 62.40, 870.00, 'Pagado', 'Pedido con tapete tejido; envío consolidado a Puebla.'),
  (5, 6, 5, 1850.00, 0.00, 148.00, 1850.00, 'En preparación', 'Huipil ceremonial con envío gratis a CDMX.'),
  (6, 7, 6, 1480.00, 110.00, 130.35, 1590.00, 'Entregado', 'Collar y taza de barro para regalo.');

INSERT INTO `tbd_order_items` (`ID`, `order_ID`, `product_ID`, `artisan_ID`, `quantity`, `unit_price`, `commission_percent`, `commission_amount`, `item_status`) VALUES
  (7, 4, 17, 5, 1, 780.00, 8.00, 62.40, 'Aceptado'),
  (8, 5, 16, 5, 1, 1850.00, 8.00, 148.00, 'Preparando'),
  (9, 6, 19, 7, 1, 1290.00, 9.00, 116.10, 'Entregado'),
  (10, 6, 14, 4, 1, 190.00, 7.50, 14.25, 'Entregado');

INSERT INTO `tb_payments` (`ID`, `order_ID`, `payment_method_type_ID`, `gateway`, `amount`, `currency`, `payment_status`, `external_reference`, `is_sandbox`, `paid_at`) VALUES
  (4, 4, 1, 'Stripe', 870.00, 'MXN', 'Pagado', 'pi_sandbox_0004', 1, '2026-11-28 10:15:00'),
  (5, 5, 3, 'Mercado Pago', 1850.00, 'MXN', 'Pagado', 'spei_sandbox_0005', 1, '2026-12-01 12:40:00'),
  (6, 6, 1, 'Stripe', 1590.00, 'MXN', 'Pagado', 'pi_sandbox_0006', 1, '2026-12-03 17:25:00');

INSERT INTO `tb_payment_transactions` (`ID`, `payment_ID`, `event_type`, `amount`, `result`, `response_code`, `response_message`) VALUES
  (7, 4, 'Autorización', 870.00, 'Exitosa', 'approved', 'Autorización aprobada'),
  (8, 4, 'Captura', 870.00, 'Exitosa', 'captured', 'Cargo capturado'),
  (9, 5, 'Autorización', 1850.00, 'Exitosa', 'approved', 'Transferencia SPEI confirmada'),
  (10, 6, 'Autorización', 1590.00, 'Exitosa', 'approved', 'Autorización aprobada'),
  (11, 6, 'Captura', 1590.00, 'Exitosa', 'captured', 'Cargo capturado');

INSERT INTO `tb_shipment_consolidations` (`ID`, `origin_region_ID`, `destination_region_ID`, `planned_date`, `total_weight_kg`, `estimated_cost`, `estimated_savings`, `route_summary`, `consolidation_status`) VALUES
  (4, 4, 8, '2026-12-15', 1.40, 160.00, 70.00, 'Cuetzalan del Progreso → Centro de acopio Xicotepec → Puebla de Zaragoza (≈210 km, ≈4 h)', 'Propuesta'),
  (5, 2, 7, '2026-12-16', 1.60, 190.00, 80.00, 'Huauchinango → Centro de acopio Xicotepec → Ciudad de México (≈180 km, ≈3.5 h)', 'Propuesta');

INSERT INTO `tb_artisan_payouts` (`ID`, `artisan_ID`, `period_start`, `period_end`, `gross_amount`, `commission_amount`, `net_amount`, `payout_status`, `payout_method`, `paid_at`) VALUES
  (4, 5, '2026-11-01', '2026-11-30', 2630.00, 210.40, 2419.60, 'Procesado', 'Transferencia SPEI', NULL),
  (5, 6, '2026-11-01', '2026-11-30', 360.00, 28.80, 331.20, 'Pendiente', 'Transferencia SPEI', NULL),
  (6, 7, '2026-11-01', '2026-11-30', 1290.00, 116.10, 1173.90, 'Pagado', 'Transferencia SPEI', '2026-12-05 10:00:00'),
  (7, 8, '2026-11-01', '2026-11-30', 410.00, 30.75, 379.25, 'Pendiente', 'OXXO', NULL);

INSERT INTO `tb_usability_tests` (`ID`, `user_ID`, `sprint`, `task_name`, `completed`, `duration_seconds`, `help_needed`, `satisfaction_score`, `feedback`) VALUES
  (7,  9,  3, 'Publicar un producto desde el celular', 1, 260, 1, 4, 'La carga de fotos funcionó; sugirió letras más grandes.'),
  (8,  10, 3, 'Revisar pedidos pendientes', 1, 150, 0, 5, 'El panel es claro y directo.'),
  (9,  11, 4, 'Consolidar envíos por región', 1, 210, 1, 4, 'Entendió el ahorro después de ver el resumen.'),
  (10, 12, 4, 'Consultar autenticidad con código QR', 1, 45, 0, 5, 'Le gustó poder ver la historia del artesano.');
