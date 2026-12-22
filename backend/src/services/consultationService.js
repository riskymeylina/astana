const pool = require('../config/db');

function incomingSenderRoleCondition(viewerRole) {
  const role = String(viewerRole || '').toLowerCase();
  if (role === 'pembeli') {
    return "sender_role IN ('staf', 'admin')";
  }
  if (role === 'staf' || role === 'admin') {
    return "sender_role = 'pembeli'";
  }
  return '1 = 0';
}

const MESSAGE_COLUMNS = `
  cm.id_consultation_message AS id,
  cm.consultation_id,
  cm.sender_user_id,
  cm.sender_name,
  cm.sender_role,
  cm.message_type,
  cm.message,
  cm.media_path,
  cm.media_name,
  cm.media_mime,
  cm.created_at,
  cm.read_at,
  cm.reply_to_message_id,
  CASE WHEN reply_hidden.message_id IS NULL THEN reply.sender_name END AS reply_to_sender_name,
  CASE
    WHEN reply.id_consultation_message IS NULL THEN NULL
    WHEN reply_hidden.message_id IS NOT NULL THEN 'Pesan ini tidak tersedia'
    WHEN reply.deleted_at IS NOT NULL THEN 'Pesan ini telah dihapus'
    ELSE reply.message
  END AS reply_to_message,
  cm.edited_at,
  cm.deleted_at
`;

const MESSAGE_JOIN = `
  FROM consultation_messages cm
  LEFT JOIN consultation_messages reply
    ON reply.id_consultation_message = cm.reply_to_message_id
  LEFT JOIN consultation_message_user_hides reply_hidden
    ON reply_hidden.message_id = reply.id_consultation_message
   AND reply_hidden.user_id = ?
`;

const SELECT_COLUMNS = `
  cr.id_property_consultation_request AS id,
  cr.buyer_user_id,
  cr.property_id,
  cr.topic,
  cr.preferred_contact_method,
  cr.message,
  cr.status,
  cr.staff_notes,
  cr.processed_by_user_id,
  cr.processed_at,
  cr.created_at,
  cr.updated_at,
  buyer.name AS buyer_name,
  buyer.phone AS buyer_phone,
  buyer.email AS buyer_email,
  ubp.whatsapp AS buyer_whatsapp,
  p.title AS property_title,
  p.location AS property_location,
  processor.name AS processed_by_name
`;

const BASE_JOIN = `
  FROM property_consultation_requests cr
  INNER JOIN users buyer ON buyer.id_user = cr.buyer_user_id
  LEFT JOIN user_buyer_profiles ubp ON ubp.user_id = buyer.id_user
  LEFT JOIN properties p ON p.id_property = cr.property_id
  LEFT JOIN users processor ON processor.id_user = cr.processed_by_user_id
`;

async function findConsultationById(id) {
  const [rows] = await pool.execute(
    `SELECT ${SELECT_COLUMNS} ${BASE_JOIN} WHERE cr.id_property_consultation_request = ? LIMIT 1`,
    [id],
  );
  return rows[0] || null;
}

async function findDefaultStaffUser() {
  const [rows] = await pool.execute(
    `SELECT id_user AS id, email
     FROM users
     WHERE role IN ('staf', 'admin')
     ORDER BY FIELD(role, 'staf', 'admin'), id_user ASC
     LIMIT 1`,
  );
  return rows[0] || null;
}

async function findOrCreateCustomerServiceRoom(buyerUserId) {
  const [existingRows] = await pool.execute(
    `SELECT ${SELECT_COLUMNS} ${BASE_JOIN}
     WHERE cr.buyer_user_id = ?
       AND cr.property_id IS NULL
       AND cr.topic = 'Konsultasi umum'
     ORDER BY cr.id_property_consultation_request ASC
     LIMIT 1`,
    [buyerUserId],
  );

  if (existingRows[0]) {
    return existingRows[0];
  }

  const staff = await findDefaultStaffUser();
  const [result] = await pool.execute(
    `INSERT INTO property_consultation_requests (
       buyer_user_id,
       property_id,
       topic,
       preferred_contact_method,
       message,
       status,
       staff_notes,
       processed_by_user_id,
       processed_at
     ) VALUES (?, NULL, 'Konsultasi umum', 'Chat Aplikasi', 'Halo, ada yang bisa kami bantu?', 'contacted', 'Staf siap membantu melalui chat.', ?, NOW())`,
    [buyerUserId, staff?.id || null],
  );

  return findConsultationById(result.insertId);
}

async function findConsultationsByBuyerId(
  buyerUserId,
  viewerUserId = buyerUserId,
  viewerRole = 'pembeli',
) {
  const incomingSenderRole = incomingSenderRoleCondition(viewerRole);
  const [rows] = await pool.execute(
    `SELECT ${SELECT_COLUMNS},
            last_message.message AS last_message,
            last_message.created_at AS last_message_at,
            last_message.sender_user_id AS last_message_sender_user_id,
            last_message.read_at AS last_message_read_at,
            COALESCE(unread.unread_count, 0) AS unread_count
     ${BASE_JOIN}
     LEFT JOIN consultation_messages last_message ON last_message.id_consultation_message = (
       SELECT cm.id_consultation_message
       FROM consultation_messages cm
       WHERE cm.consultation_id = cr.id_property_consultation_request
         AND NOT EXISTS (
           SELECT 1
           FROM consultation_message_user_hides hidden
           WHERE hidden.message_id = cm.id_consultation_message
             AND hidden.user_id = ?
         )
       ORDER BY cm.created_at DESC, cm.id_consultation_message DESC
       LIMIT 1
     )
     LEFT JOIN (
       SELECT consultation_id, COUNT(*) AS unread_count
       FROM consultation_messages
       WHERE ${incomingSenderRole}
         AND read_at IS NULL
         AND deleted_at IS NULL
         AND NOT EXISTS (
           SELECT 1
           FROM consultation_message_user_hides hidden
           WHERE hidden.message_id = consultation_messages.id_consultation_message
             AND hidden.user_id = ?
         )
       GROUP BY consultation_id
     ) unread ON unread.consultation_id = cr.id_property_consultation_request
     WHERE cr.buyer_user_id = ?
     ORDER BY COALESCE(last_message.created_at, cr.updated_at, cr.created_at) DESC, cr.id_property_consultation_request DESC`,
    [viewerUserId, viewerUserId, buyerUserId],
  );
  return rows;
}

async function findAllConsultations({ status, viewerUserId, viewerRole = 'staf' } = {}) {
  const params = [];
  const conditions = [];
  const incomingSenderRole = incomingSenderRoleCondition(viewerRole);

  if (status) {
    conditions.push('cr.status = ?');
    params.push(status);
  }

  // Filter out if buyer is not active or not a pembeli anymore
  conditions.push("buyer.role = 'pembeli'");
  conditions.push("buyer.is_active = 1");

  const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';
  const [rows] = await pool.execute(
    `SELECT ${SELECT_COLUMNS},
            last_message.message AS last_message,
            last_message.created_at AS last_message_at,
            last_message.sender_user_id AS last_message_sender_user_id,
            last_message.read_at AS last_message_read_at,
            COALESCE(unread.unread_count, 0) AS unread_count
     ${BASE_JOIN}
     LEFT JOIN consultation_messages last_message ON last_message.id_consultation_message = (
       SELECT cm.id_consultation_message
       FROM consultation_messages cm
       WHERE cm.consultation_id = cr.id_property_consultation_request
         AND NOT EXISTS (
           SELECT 1
           FROM consultation_message_user_hides hidden
           WHERE hidden.message_id = cm.id_consultation_message
             AND hidden.user_id = ?
         )
       ORDER BY cm.created_at DESC, cm.id_consultation_message DESC
       LIMIT 1
     )
     LEFT JOIN (
       SELECT consultation_id, COUNT(*) AS unread_count
       FROM consultation_messages
       WHERE ${incomingSenderRole}
         AND read_at IS NULL
         AND deleted_at IS NULL
         AND NOT EXISTS (
           SELECT 1
           FROM consultation_message_user_hides hidden
           WHERE hidden.message_id = consultation_messages.id_consultation_message
             AND hidden.user_id = ?
         )
       GROUP BY consultation_id
     ) unread ON unread.consultation_id = cr.id_property_consultation_request
     ${whereClause}
     ORDER BY COALESCE(last_message.created_at, cr.updated_at, cr.created_at) DESC, cr.id_property_consultation_request DESC`,
    [viewerUserId || 0, viewerUserId || 0, ...params],
  );
  return rows;
}

async function createConsultationRequest({
  buyerUserId,
  propertyId,
  topic,
  preferredContactMethod,
  message,
}) {
  const [result] = await pool.execute(
    `INSERT INTO property_consultation_requests (
       buyer_user_id,
       property_id,
       topic,
       preferred_contact_method,
       message,
       status
     ) VALUES (?, ?, ?, ?, ?, 'pending')`,
    [buyerUserId, propertyId || null, topic, preferredContactMethod, message],
  );

  return findConsultationById(result.insertId);
}

async function updateConsultationStatus({ id, status, staffNotes, processedByUserId }) {
  await pool.execute(
    `UPDATE property_consultation_requests
     SET status = ?,
         staff_notes = ?,
         processed_by_user_id = ?,
         processed_at = NOW()
     WHERE id_property_consultation_request = ?`,
    [status, staffNotes || null, processedByUserId, id],
  );
  return findConsultationById(id);
}

async function findPropertyForConsultation(propertyId) {
  const [rows] = await pool.execute(
    `SELECT id_property AS id, title, location, status FROM properties WHERE id_property = ? LIMIT 1`,
    [propertyId],
  );
  return rows[0] || null;
}

async function findConsultationMessages(consultationId, viewerUserId) {
  const [rows] = await pool.execute(
    `SELECT ${MESSAGE_COLUMNS}
     ${MESSAGE_JOIN}
     WHERE cm.consultation_id = ?
       AND NOT EXISTS (
         SELECT 1
         FROM consultation_message_user_hides hidden
         WHERE hidden.message_id = cm.id_consultation_message
           AND hidden.user_id = ?
       )
     ORDER BY cm.created_at ASC, cm.id_consultation_message ASC`,
    [viewerUserId, consultationId, viewerUserId],
  );
  return rows;
}

async function findConsultationMessageById(consultationId, messageId, viewerUserId) {
  const [rows] = await pool.execute(
    `SELECT ${MESSAGE_COLUMNS}
     ${MESSAGE_JOIN}
     WHERE cm.consultation_id = ? AND cm.id_consultation_message = ?
       AND (? IS NULL OR NOT EXISTS (
         SELECT 1
         FROM consultation_message_user_hides hidden
         WHERE hidden.message_id = cm.id_consultation_message
           AND hidden.user_id = ?
       ))
     LIMIT 1`,
    [viewerUserId ?? null, consultationId, messageId, viewerUserId ?? null, viewerUserId ?? null],
  );
  return rows[0] || null;
}

async function markConsultationMessagesRead({
  consultationId,
  viewerUserId,
  viewerRole = 'staf',
}) {
  const incomingSenderRole = incomingSenderRoleCondition(viewerRole);
  await pool.execute(
    `UPDATE consultation_messages
     SET read_at = COALESCE(read_at, NOW())
     WHERE consultation_id = ?
       AND ${incomingSenderRole}
       AND read_at IS NULL
       AND deleted_at IS NULL
       AND NOT EXISTS (
         SELECT 1
         FROM consultation_message_user_hides hidden
         WHERE hidden.message_id = consultation_messages.id_consultation_message
           AND hidden.user_id = ?
       )`,
    [consultationId, viewerUserId],
  );
}

async function createConsultationMessage({
  consultationId,
  senderUserId,
  senderName,
  senderRole,
  message,
  replyToMessageId = null,
  viewerUserId = senderUserId,
  messageType = 'text',
  mediaPath = null,
  mediaName = null,
  mediaMime = null,
}) {
  const [result] = await pool.execute(
    `INSERT INTO consultation_messages (
       consultation_id, sender_user_id, sender_name, sender_role,
       message_type, message, media_path, media_name, media_mime,
       reply_to_message_id
     ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      consultationId,
      senderUserId,
      senderName,
      senderRole,
      messageType,
      message,
      mediaPath,
      mediaName,
      mediaMime,
      replyToMessageId,
    ],
  );

  return findConsultationMessageById(consultationId, result.insertId, viewerUserId);
}

async function updateConsultationMessage({
  consultationId,
  messageId,
  senderUserId,
  viewerUserId = senderUserId,
  message,
}) {
  await pool.execute(
    `UPDATE consultation_messages
     SET message = ?, edited_at = NOW()
     WHERE id_consultation_message = ?
       AND consultation_id = ?
       AND sender_user_id = ?
       AND message_type = 'text'`,
    [message, messageId, consultationId, senderUserId],
  );
  return findConsultationMessageById(consultationId, messageId, viewerUserId);
}

async function hideConsultationMessageForUser({ consultationId, messageId, userId }) {
  await pool.execute(
    `INSERT IGNORE INTO consultation_message_user_hides (message_id, user_id)
     SELECT id_consultation_message, ?
     FROM consultation_messages
     WHERE id_consultation_message = ?
       AND consultation_id = ?`,
    [userId, messageId, consultationId],
  );
}

async function deleteConsultationMessageForEveryone({
  consultationId,
  messageId,
  senderUserId,
}) {
  const [result] = await pool.execute(
    `UPDATE consultation_messages
     SET message_type = 'deleted',
         message = 'Pesan ini telah dihapus',
         media_path = NULL,
         media_name = NULL,
         media_mime = NULL,
         edited_at = NULL,
         deleted_at = NOW(),
         deleted_by_user_id = ?
     WHERE id_consultation_message = ?
       AND consultation_id = ?
       AND sender_user_id = ?
       AND deleted_at IS NULL`,
    [senderUserId, messageId, consultationId, senderUserId],
  );
  return result.affectedRows > 0;
}

module.exports = {
  findConsultationById,
  findOrCreateCustomerServiceRoom,
  findConsultationsByBuyerId,
  findAllConsultations,
  createConsultationRequest,
  updateConsultationStatus,
  findPropertyForConsultation,
  findConsultationMessages,
  findConsultationMessageById,
  markConsultationMessagesRead,
  createConsultationMessage,
  updateConsultationMessage,
  hideConsultationMessageForUser,
  deleteConsultationMessageForEveryone,
};
