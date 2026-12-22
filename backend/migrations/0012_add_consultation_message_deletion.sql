ALTER TABLE consultation_messages
  ADD COLUMN deleted_at TIMESTAMP NULL DEFAULT NULL,
  ADD COLUMN deleted_by_user_id BIGINT UNSIGNED DEFAULT NULL,
  ADD KEY consultation_messages_deleted_at_idx (deleted_at),
  ADD CONSTRAINT consultation_messages_deleted_by_user_id_foreign
    FOREIGN KEY (deleted_by_user_id)
    REFERENCES users (id_user)
    ON DELETE SET NULL;

CREATE TABLE consultation_message_user_hides (
  message_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  hidden_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (message_id, user_id),
  KEY consultation_message_user_hides_user_id_idx (user_id),
  CONSTRAINT consultation_message_user_hides_message_id_foreign
    FOREIGN KEY (message_id)
    REFERENCES consultation_messages (id_consultation_message)
    ON DELETE CASCADE,
  CONSTRAINT consultation_message_user_hides_user_id_foreign
    FOREIGN KEY (user_id)
    REFERENCES users (id_user)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
