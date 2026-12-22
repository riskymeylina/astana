-- Store the amount charged by Midtrans separately from the full purchase amount.
ALTER TABLE `property_purchases`
  ADD COLUMN `midtrans_gross_amount` bigint unsigned DEFAULT NULL;
