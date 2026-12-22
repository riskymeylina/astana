CREATE TABLE IF NOT EXISTS `backend_maintenance_operations` (
  `operation_key` varchar(100) NOT NULL,
  `affected_count` bigint unsigned NOT NULL DEFAULT '0',
  `completed_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`operation_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
