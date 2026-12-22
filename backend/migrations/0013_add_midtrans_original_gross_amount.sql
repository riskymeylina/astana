-- Keep the original property/purchase amount separate from the
-- Sandbox-only amount sent to Midtrans.
SET @midtrans_original_gross_amount_exists = (
  SELECT COUNT(*)
  FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'property_purchases'
    AND COLUMN_NAME = 'midtrans_original_gross_amount'
);
SET @midtrans_original_gross_amount_sql = IF(
  @midtrans_original_gross_amount_exists = 0,
  'ALTER TABLE `property_purchases` ADD COLUMN `midtrans_original_gross_amount` bigint unsigned DEFAULT NULL',
  'SELECT 1'
);
PREPARE midtrans_original_gross_amount_statement FROM @midtrans_original_gross_amount_sql;
EXECUTE midtrans_original_gross_amount_statement;
DEALLOCATE PREPARE midtrans_original_gross_amount_statement;
