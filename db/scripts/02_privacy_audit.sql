-- Ejecutar una vez en la base existente tras desplegar las rutas de cifrado.
-- Limpia datos personales históricos retenidos en la auditoría.
UPDATE tb_logs
SET table_description = 'Datos personales redactados por política de privacidad.'
WHERE table_name IN ('tb_people', 'tb_user_addresses', 'tb_artisan_profiles');

DELIMITER $$
DROP TRIGGER IF EXISTS trg_people_after_insert$$
CREATE TRIGGER trg_people_after_insert AFTER INSERT ON tb_people FOR EACH ROW
BEGIN
  INSERT INTO tb_logs (table_name, table_operation, db_users, operation_date, table_description, operation_status)
  VALUES ('tb_people', 'Create', USER(), NOW(), CONCAT('Persona creada. ID=', NEW.ID, ', datos personales=[OMITIDOS]'), b'1');
END$$
DROP TRIGGER IF EXISTS trg_people_after_update$$
CREATE TRIGGER trg_people_after_update AFTER UPDATE ON tb_people FOR EACH ROW
BEGIN
  INSERT INTO tb_logs (table_name, table_operation, db_users, operation_date, table_description, operation_status)
  VALUES ('tb_people', 'Update', USER(), NOW(), CONCAT('Persona modificada. ID=', NEW.ID, ', datos personales=[OMITIDOS]'), b'1');
END$$
DROP TRIGGER IF EXISTS trg_people_after_delete$$
CREATE TRIGGER trg_people_after_delete AFTER DELETE ON tb_people FOR EACH ROW
BEGIN
  INSERT INTO tb_logs (table_name, table_operation, db_users, operation_date, table_description, operation_status)
  VALUES ('tb_people', 'Delete', USER(), NOW(), CONCAT('Persona eliminada. ID=', OLD.ID, ', datos personales=[OMITIDOS]'), b'1');
END$$

DROP TRIGGER IF EXISTS trg_user_addresses_after_insert$$
CREATE TRIGGER trg_user_addresses_after_insert AFTER INSERT ON tb_user_addresses FOR EACH ROW
BEGIN
  INSERT INTO tb_logs (table_name, table_operation, db_users, operation_date, table_description, operation_status)
  VALUES ('tb_user_addresses', 'Create', USER(), NOW(), CONCAT('Dirección creada. ID=', NEW.ID, ', datos=[OMITIDOS]'), b'1');
END$$
DROP TRIGGER IF EXISTS trg_user_addresses_after_update$$
CREATE TRIGGER trg_user_addresses_after_update AFTER UPDATE ON tb_user_addresses FOR EACH ROW
BEGIN
  INSERT INTO tb_logs (table_name, table_operation, db_users, operation_date, table_description, operation_status)
  VALUES ('tb_user_addresses', 'Update', USER(), NOW(), CONCAT('Dirección modificada. ID=', NEW.ID, ', datos=[OMITIDOS]'), b'1');
END$$
DROP TRIGGER IF EXISTS trg_user_addresses_after_delete$$
CREATE TRIGGER trg_user_addresses_after_delete AFTER DELETE ON tb_user_addresses FOR EACH ROW
BEGIN
  INSERT INTO tb_logs (table_name, table_operation, db_users, operation_date, table_description, operation_status)
  VALUES ('tb_user_addresses', 'Delete', USER(), NOW(), CONCAT('Dirección eliminada. ID=', OLD.ID, ', datos=[OMITIDOS]'), b'1');
END$$

DROP TRIGGER IF EXISTS trg_artisan_profiles_after_insert$$
CREATE TRIGGER trg_artisan_profiles_after_insert AFTER INSERT ON tb_artisan_profiles FOR EACH ROW
BEGIN
  INSERT INTO tb_logs (table_name, table_operation, db_users, operation_date, table_description, operation_status)
  VALUES ('tb_artisan_profiles', 'Create', USER(), NOW(), CONCAT('Perfil de artesano creado. ID=', NEW.ID, ', datos de cobro=[OMITIDOS]'), b'1');
END$$
DROP TRIGGER IF EXISTS trg_artisan_profiles_after_update$$
CREATE TRIGGER trg_artisan_profiles_after_update AFTER UPDATE ON tb_artisan_profiles FOR EACH ROW
BEGIN
  INSERT INTO tb_logs (table_name, table_operation, db_users, operation_date, table_description, operation_status)
  VALUES ('tb_artisan_profiles', 'Update', USER(), NOW(), CONCAT('Perfil de artesano modificado. ID=', NEW.ID, ', datos de cobro=[OMITIDOS]'), b'1');
END$$
DROP TRIGGER IF EXISTS trg_artisan_profiles_after_delete$$
CREATE TRIGGER trg_artisan_profiles_after_delete AFTER DELETE ON tb_artisan_profiles FOR EACH ROW
BEGIN
  INSERT INTO tb_logs (table_name, table_operation, db_users, operation_date, table_description, operation_status)
  VALUES ('tb_artisan_profiles', 'Delete', USER(), NOW(), CONCAT('Perfil de artesano eliminado. ID=', OLD.ID, ', datos de cobro=[OMITIDOS]'), b'1');
END$$
DELIMITER ;
