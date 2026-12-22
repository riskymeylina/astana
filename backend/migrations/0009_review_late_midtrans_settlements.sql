-- Keep previously cancelled orders with a verified full Midtrans settlement
-- available for staff review. This deliberately does not alter property status.
UPDATE property_purchases
SET status = 'payment_review',
    processed_by_user_id = NULL,
    processed_by_name = 'Midtrans Gateway',
    processed_at = COALESCE(processed_at, updated_at, CURRENT_TIMESTAMP),
    updated_at = CURRENT_TIMESTAMP
WHERE status = 'cancelled'
  AND UPPER(COALESCE(payment_method, '')) = 'QRIS'
  AND LOWER(COALESCE(midtrans_payment_status, '')) = 'settlement'
  AND midtrans_gross_amount IS NOT NULL
  AND payment_amount IS NOT NULL
  AND payment_amount > 0
  AND midtrans_gross_amount = payment_amount;
