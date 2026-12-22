-- Leave historical transactions unclassified; do not infer environment from
-- transaction names or amounts.
SET @migration_schema = DATABASE();

SET @migration_sql = IF(
  (SELECT COUNT(*)
   FROM information_schema.COLUMNS
   WHERE TABLE_SCHEMA = @migration_schema
     AND TABLE_NAME = 'property_purchases'
     AND COLUMN_NAME = 'midtrans_environment') = 0,
  'ALTER TABLE `property_purchases` ADD COLUMN `midtrans_environment` varchar(16) DEFAULT NULL',
  'SELECT 1'
);
PREPARE migration_statement FROM @migration_sql;
EXECUTE migration_statement;
DEALLOCATE PREPARE migration_statement;

-- Gateway-confirmed legacy QRIS transactions have no verifiable environment.
-- Keep staff-confirmed orders unchanged; move only unprocessed rows to review.
UPDATE property_purchases
SET status = 'payment_review',
    processed_by_name = COALESCE(processed_by_name, 'Midtrans Gateway'),
    processed_at = COALESCE(processed_at, updated_at, CURRENT_TIMESTAMP),
    updated_at = CURRENT_TIMESTAMP
WHERE UPPER(TRIM(COALESCE(payment_method, ''))) = 'QRIS'
  AND NULLIF(TRIM(midtrans_environment), '') IS NULL
  AND LOWER(COALESCE(midtrans_payment_status, '')) IN ('settlement', 'capture')
  AND processed_by_user_id IS NULL
  AND status IN (
    'pending_payment',
    'payment_uploaded',
    'payment_review',
    'confirmed',
    'rejected',
    'cancelled'
  );
