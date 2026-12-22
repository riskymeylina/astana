-- Add the nullable link used by existing purchase/report code when it is absent.
SET @migration_schema = DATABASE();

SET @migration_sql = IF(
  (SELECT COUNT(*)
   FROM information_schema.COLUMNS
   WHERE TABLE_SCHEMA = @migration_schema
     AND TABLE_NAME = 'property_purchases'
     AND COLUMN_NAME = 'buyer_record_id') = 0,
  'ALTER TABLE `property_purchases` ADD COLUMN `buyer_record_id` bigint unsigned DEFAULT NULL AFTER `buyer_user_id`',
  'SELECT 1'
);
PREPARE migration_statement FROM @migration_sql;
EXECUTE migration_statement;
DEALLOCATE PREPARE migration_statement;

SET @migration_sql = IF(
  (SELECT COUNT(*)
   FROM information_schema.STATISTICS
   WHERE TABLE_SCHEMA = @migration_schema
     AND TABLE_NAME = 'property_purchases'
     AND COLUMN_NAME = 'buyer_record_id') = 0,
  'ALTER TABLE `property_purchases` ADD KEY `pp_buyer_record_id_index` (`buyer_record_id`)',
  'SELECT 1'
);
PREPARE migration_statement FROM @migration_sql;
EXECUTE migration_statement;
DEALLOCATE PREPARE migration_statement;

SET @migration_sql = IF(
  (SELECT COUNT(*)
   FROM information_schema.KEY_COLUMN_USAGE
   WHERE TABLE_SCHEMA = @migration_schema
     AND TABLE_NAME = 'property_purchases'
     AND COLUMN_NAME = 'buyer_record_id'
     AND REFERENCED_TABLE_NAME = 'buyer_records') = 0,
  'ALTER TABLE `property_purchases` ADD CONSTRAINT `pp_buyer_record_id_foreign` FOREIGN KEY (`buyer_record_id`) REFERENCES `buyer_records` (`id_buyer_record`) ON DELETE SET NULL',
  'SELECT 1'
);
PREPARE migration_statement FROM @migration_sql;
EXECUTE migration_statement;
DEALLOCATE PREPARE migration_statement;

-- Only create records for accounts that already have an unlinked purchase.
-- Reuse an existing account-linked record without overwriting its curated data.
INSERT INTO buyer_records (
  linked_user_id,
  full_name,
  phone,
  email,
  address,
  data_source,
  recorded_by_user_id
)
SELECT
  u.id_user,
  COALESCE(
    NULLIF(TRIM(u.name), ''),
    (
      SELECT NULLIF(TRIM(purchase_name.buyer_name_snapshot), '')
      FROM property_purchases purchase_name
      WHERE purchase_name.buyer_user_id = u.id_user
        AND purchase_name.buyer_record_id IS NULL
        AND NULLIF(TRIM(purchase_name.buyer_name_snapshot), '') IS NOT NULL
      ORDER BY purchase_name.created_at DESC, purchase_name.id_purchase DESC
      LIMIT 1
    )
  ),
  COALESCE(
    NULLIF(TRIM(u.phone), ''),
    (
      SELECT NULLIF(TRIM(purchase_phone.buyer_phone_snapshot), '')
      FROM property_purchases purchase_phone
      WHERE purchase_phone.buyer_user_id = u.id_user
        AND purchase_phone.buyer_record_id IS NULL
        AND NULLIF(TRIM(purchase_phone.buyer_phone_snapshot), '') IS NOT NULL
      ORDER BY purchase_phone.created_at DESC, purchase_phone.id_purchase DESC
      LIMIT 1
    )
  ),
  NULLIF(LOWER(TRIM(u.email)), ''),
  COALESCE(
    NULLIF(TRIM(profile.address_line), ''),
    (
      SELECT NULLIF(TRIM(purchase_address.buyer_address_snapshot), '')
      FROM property_purchases purchase_address
      WHERE purchase_address.buyer_user_id = u.id_user
        AND purchase_address.buyer_record_id IS NULL
        AND NULLIF(TRIM(purchase_address.buyer_address_snapshot), '') IS NOT NULL
      ORDER BY purchase_address.created_at DESC, purchase_address.id_purchase DESC
      LIMIT 1
    )
  ),
  'app_registration',
  u.id_user
FROM users u
LEFT JOIN user_buyer_profiles profile ON profile.user_id = u.id_user
WHERE EXISTS (
    SELECT 1
    FROM property_purchases purchase
    WHERE purchase.buyer_user_id = u.id_user
      AND purchase.buyer_record_id IS NULL
  )
  AND NOT EXISTS (
    SELECT 1
    FROM buyer_records existing_record
    WHERE existing_record.linked_user_id = u.id_user
  )
  AND COALESCE(
    NULLIF(TRIM(u.name), ''),
    (
      SELECT NULLIF(TRIM(purchase_name.buyer_name_snapshot), '')
      FROM property_purchases purchase_name
      WHERE purchase_name.buyer_user_id = u.id_user
        AND purchase_name.buyer_record_id IS NULL
        AND NULLIF(TRIM(purchase_name.buyer_name_snapshot), '') IS NOT NULL
      ORDER BY purchase_name.created_at DESC, purchase_name.id_purchase DESC
      LIMIT 1
    )
  ) IS NOT NULL
ON DUPLICATE KEY UPDATE
  id_buyer_record = LAST_INSERT_ID(id_buyer_record);

-- Link only missing references; do not alter order snapshots, status, or amounts.
UPDATE property_purchases purchase
INNER JOIN buyer_records buyer_record
  ON buyer_record.linked_user_id = purchase.buyer_user_id
SET purchase.buyer_record_id = buyer_record.id_buyer_record
WHERE purchase.buyer_record_id IS NULL
  AND purchase.buyer_user_id IS NOT NULL;
