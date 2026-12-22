ALTER TABLE consultation_messages
  ADD COLUMN reply_to_message_id BIGINT UNSIGNED DEFAULT NULL,
  ADD COLUMN edited_at TIMESTAMP NULL DEFAULT NULL,
  ADD KEY consultation_messages_reply_to_message_id_idx (reply_to_message_id),
  ADD CONSTRAINT consultation_messages_reply_to_message_id_foreign
    FOREIGN KEY (reply_to_message_id)
    REFERENCES consultation_messages (id_consultation_message)
    ON DELETE SET NULL;
