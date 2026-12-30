-- =========================================================================
-- Mark base seeders as already applied after loading 01_pui_base.sql.
-- pui(1).sql already contains the users (admin, staf, pembeli), all 10
-- properties, and all 59 property_gallery_images rows. Marking these
-- seeders prevents `npm run seed` from duplicating properties or
-- overwriting password hashes from 01_pui_base.sql.
-- =========================================================================

CREATE TABLE IF NOT EXISTS `schema_seeders` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `filename` varchar(255) NOT NULL,
  `applied_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `schema_seeders_filename_unique` (`filename`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT IGNORE INTO `schema_seeders` (`filename`) VALUES
  ('0001_seed_properties.sql'),
  ('0002_seed_prambanan_village.sql'),
  ('0003_seed_joglo_amerta.sql'),
  ('0004_seed_bhumi_svarga.sql');
