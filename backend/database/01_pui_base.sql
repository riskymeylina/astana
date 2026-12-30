-- phpMyAdmin SQL Dump
-- version 5.2.3
-- https://www.phpmyadmin.net/
--
-- Host: localhost:3306
-- Generation Time: Dec 22, 2026 at 02:27 PM
-- Server version: 8.4.3
-- PHP Version: 8.3.37

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `pui`
--

-- --------------------------------------------------------

--
-- Table structure for table `backend_maintenance_operations`
--

CREATE TABLE `backend_maintenance_operations` (
  `operation_key` varchar(100) NOT NULL,
  `affected_count` bigint UNSIGNED NOT NULL DEFAULT '0',
  `completed_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `backend_maintenance_operations`
--

INSERT INTO `backend_maintenance_operations` (`operation_key`, `affected_count`, `completed_at`) VALUES
('demo-confirmed-transactions-normalized-v1', 12, '2026-12-17 04:27:30');

-- --------------------------------------------------------

--
-- Table structure for table `buyer_records`
--

CREATE TABLE `buyer_records` (
  `id_buyer_record` bigint UNSIGNED NOT NULL,
  `linked_user_id` bigint UNSIGNED DEFAULT NULL,
  `full_name` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `phone` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `email` varchar(191) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `address` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
  `notes` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
  `data_source` enum('app_registration','manual_admin','historical_company') CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'manual_admin',
  `data_label` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `verification_status` enum('unverified','pending_verification','verified') CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'unverified',
  `verified_by_user_id` bigint UNSIGNED DEFAULT NULL,
  `verified_at` datetime DEFAULT NULL,
  `recorded_by_user_id` bigint UNSIGNED NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `buyer_records`
--

INSERT INTO `buyer_records` (`id_buyer_record`, `linked_user_id`, `full_name`, `phone`, `email`, `address`, `notes`, `data_source`, `data_label`, `verification_status`, `verified_by_user_id`, `verified_at`, `recorded_by_user_id`, `created_at`, `updated_at`) VALUES
(1, NULL, 'Hendra Kusuma', '081234567890', 'hendra.kusuma@gmail.com', 'Jl. Palagan Tentara Pelajar No. 12, Sleman, DIY', 'Pembeli unit Prambanan Village Tipe 65 (Grand Limasan). Lunas via transfer BRI. Data resmi dari Instagram @astanakaryabandawasa.', 'manual_admin', 'TERVERIFIKASI', 'verified', NULL, NULL, 1, '2026-11-05 02:32:55', '2026-11-05 22:15:03'),
(2, NULL, 'Ratna Dewi Susanti', '085678901234', 'ratna.dewi@yahoo.com', 'Jl. Godean Km 5, Gamping, Sleman, DIY', 'Pembeli unit Bhumi Svarga Tipe Joglo Bata Klasik. Cicilan selesai 24 bulan lunas. Data resmi dari Facebook PT Astana Karya Bandawasa.', 'manual_admin', 'TERVERIFIKASI', 'verified', NULL, NULL, 1, '2026-11-05 02:32:55', '2026-11-05 22:15:03'),
(24, 18, 'Beby Tulip', '085158277845', 'beby@gmail.com', NULL, NULL, 'app_registration', NULL, 'unverified', NULL, NULL, 18, '2026-12-22 02:56:56', '2026-12-22 02:56:56');

-- --------------------------------------------------------

--
-- Table structure for table `consultation_messages`
--

CREATE TABLE `consultation_messages` (
  `id_consultation_message` bigint UNSIGNED NOT NULL,
  `consultation_id` bigint UNSIGNED NOT NULL,
  `sender_user_id` bigint UNSIGNED NOT NULL,
  `sender_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `sender_role` enum('staf','admin','pembeli') CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `message_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'text',
  `message` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `media_path` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `media_name` varchar(160) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `media_mime` varchar(80) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `read_at` timestamp NULL DEFAULT NULL,
  `reply_to_message_id` bigint UNSIGNED DEFAULT NULL,
  `edited_at` timestamp NULL DEFAULT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  `deleted_by_user_id` bigint UNSIGNED DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `consultation_messages`
--

INSERT INTO `consultation_messages` (`id_consultation_message`, `consultation_id`, `sender_user_id`, `sender_name`, `sender_role`, `message_type`, `message`, `media_path`, `media_name`, `media_mime`, `created_at`, `read_at`, `reply_to_message_id`, `edited_at`, `deleted_at`, `deleted_by_user_id`) VALUES
(12, 12, 18, 'Beby Tulip', 'pembeli', 'text', 'Halo', NULL, NULL, NULL, '2026-12-22 01:57:50', '2026-12-22 01:58:59', NULL, NULL, NULL, NULL),
(13, 12, 2, 'staf@astana.com', 'staf', 'text', 'Halo ada yg bisa saya bantu ?', NULL, NULL, NULL, '2026-12-22 02:17:27', NULL, NULL, NULL, NULL, NULL);

-- --------------------------------------------------------

--
-- Table structure for table `consultation_message_user_hides`
--

CREATE TABLE `consultation_message_user_hides` (
  `message_id` bigint UNSIGNED NOT NULL,
  `user_id` bigint UNSIGNED NOT NULL,
  `hidden_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `historical_sales`
--

CREATE TABLE `historical_sales` (
  `id_historical_sale` bigint UNSIGNED NOT NULL,
  `buyer_record_id` bigint UNSIGNED NOT NULL,
  `property_id` bigint UNSIGNED DEFAULT NULL,
  `property_name_snapshot` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `transaction_date` date DEFAULT NULL,
  `transaction_value` bigint UNSIGNED DEFAULT NULL,
  `payment_method` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `status` enum('completed','pending','cancelled') CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'completed',
  `notes` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
  `data_label` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `recorded_by_user_id` bigint UNSIGNED NOT NULL,
  `recorded_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `historical_sales`
--

INSERT INTO `historical_sales` (`id_historical_sale`, `buyer_record_id`, `property_id`, `property_name_snapshot`, `transaction_date`, `transaction_value`, `payment_method`, `status`, `notes`, `data_label`, `recorded_by_user_id`, `recorded_at`, `updated_at`) VALUES
(1, 1, 20, 'Prambanan Village - Tipe 65 (Grand Limasan)', '2026-10-15', 495000000, 'Transfer BRI', 'completed', 'Lunas penuh transfer bank. Data resmi sosmed Instagram PT Astana Karya Bandawasa.', 'TERVERIFIKASI', 1, '2026-11-05 02:33:46', '2026-12-21 09:32:36'),
(2, 2, 24, 'Bhumi Svarga Prambanan - Tipe Joglo Bata Klasik', '2026-10-28', 495000000, 'Cicilan 24 Bulan', 'completed', 'Cicilan lunas 24 bulan. Data resmi sosmed Facebook PT Astana Karya Bandawasa.', 'TERVERIFIKASI', 1, '2026-11-05 02:33:46', '2026-12-21 09:32:36');

-- --------------------------------------------------------

--
-- Table structure for table `invoices`
--

CREATE TABLE `invoices` (
  `id_invoice` bigint UNSIGNED NOT NULL,
  `invoice_number` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `purchase_id` bigint UNSIGNED NOT NULL,
  `buyer_id` bigint UNSIGNED NOT NULL,
  `property_id` bigint UNSIGNED NOT NULL,
  `property_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `property_price` decimal(15,2) NOT NULL,
  `payment_method` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `payment_proof_url` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `payment_status` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'pending',
  `issued_at` timestamp NULL DEFAULT NULL,
  `due_date` date DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `notifications`
--

CREATE TABLE `notifications` (
  `id_notification` bigint UNSIGNED NOT NULL,
  `user_id` bigint UNSIGNED NOT NULL,
  `title` varchar(160) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `message` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `type` varchar(40) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'info',
  `action_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `image_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `read_at` datetime DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `notifications`
--

INSERT INTO `notifications` (`id_notification`, `user_id`, `title`, `message`, `type`, `action_url`, `image_url`, `read_at`, `created_at`, `updated_at`) VALUES
(1, 1, 'Pengguna Baru Terdaftar', 'Calon pembeli baru telah terdaftar: Meylina (mey@gmail.com).', 'user', '/home', NULL, NULL, '2026-11-05 01:57:38', '2026-11-05 01:57:38'),
(2, 2, 'Pengguna Baru Terdaftar', 'Calon pembeli baru telah terdaftar: Meylina (mey@gmail.com).', 'user', '/home', NULL, NULL, '2026-11-05 01:57:38', '2026-11-05 01:57:38'),
(6, 1, 'Pengguna Baru Terdaftar', 'Calon pembeli baru telah terdaftar: Meysha Putri (meysha@gmail.com).', 'user', '/home', NULL, NULL, '2026-11-06 02:43:32', '2026-11-06 02:43:32'),
(7, 2, 'Pengguna Baru Terdaftar', 'Calon pembeli baru telah terdaftar: Meysha Putri (meysha@gmail.com).', 'user', '/home', NULL, NULL, '2026-11-06 02:43:32', '2026-11-06 02:43:32'),
(8, 1, 'Pesan Konsultasi Baru', 'Meysha Putri: halo apakah bisa survei lokasi', 'consultation', '/consultations', NULL, NULL, '2026-11-06 02:44:04', '2026-11-06 02:44:04'),
(9, 2, 'Pesan Konsultasi Baru', 'Meysha Putri: halo apakah bisa survei lokasi', 'consultation', '/consultations', NULL, NULL, '2026-11-06 02:44:04', '2026-11-06 02:44:04'),
(10, 1, 'Permintaan Survei Baru', 'Pembeli telah mengajukan permintaan survei baru untuk properti: Bhumi Svarga Prambanan - Tipe Joglo Modern.', 'survey', '/buyer-survey-requests', NULL, NULL, '2026-11-06 02:45:07', '2026-11-06 02:45:07'),
(11, 2, 'Permintaan Survei Baru', 'Pembeli telah mengajukan permintaan survei baru untuk properti: Bhumi Svarga Prambanan - Tipe Joglo Modern.', 'survey', '/buyer-survey-requests', NULL, NULL, '2026-11-06 02:45:07', '2026-11-06 02:45:07'),
(12, 1, 'Pesanan Baru', 'Pemesanan properti baru untuk: Bhumi Svarga Prambanan - Tipe Joglo Modern (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-11-06 02:46:05', '2026-11-06 02:46:05'),
(13, 2, 'Pesanan Baru', 'Pemesanan properti baru untuk: Bhumi Svarga Prambanan - Tipe Joglo Modern (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-11-06 02:46:05', '2026-11-06 02:46:05'),
(15, 1, 'Pengguna Baru Terdaftar', 'Calon pembeli baru telah terdaftar: Uji Auth (uji.auth.temp@example.com).', 'user', '/home', NULL, NULL, '2026-12-16 00:20:52', '2026-12-16 00:20:52'),
(16, 2, 'Pengguna Baru Terdaftar', 'Calon pembeli baru telah terdaftar: Uji Auth (uji.auth.temp@example.com).', 'user', '/home', NULL, NULL, '2026-12-16 00:20:52', '2026-12-16 00:20:52'),
(17, 1, 'Pengguna Baru Terdaftar', 'Calon pembeli baru telah terdaftar: Alan Aileen (alan@gmail.com).', 'user', '/home', NULL, NULL, '2026-12-17 01:22:21', '2026-12-17 01:22:21'),
(18, 2, 'Pengguna Baru Terdaftar', 'Calon pembeli baru telah terdaftar: Alan Aileen (alan@gmail.com).', 'user', '/home', NULL, NULL, '2026-12-17 01:22:21', '2026-12-17 01:22:21'),
(20, 1, 'Pesanan Baru', 'Pemesanan properti baru untuk: Prambanan Village - Tipe 85 (2 Lantai) (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-12-17 02:46:30', '2026-12-17 02:46:30'),
(21, 2, 'Pesanan Baru', 'Pemesanan properti baru untuk: Prambanan Village - Tipe 85 (2 Lantai) (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-12-17 02:46:30', '2026-12-17 02:46:30'),
(22, 1, 'Pesanan Baru', 'Pemesanan properti baru untuk: Bhumi Svarga Prambanan - Tipe Joglo Bata Klasik (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-12-17 04:35:23', '2026-12-17 04:35:23'),
(23, 2, 'Pesanan Baru', 'Pemesanan properti baru untuk: Bhumi Svarga Prambanan - Tipe Joglo Bata Klasik (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-12-17 04:35:23', '2026-12-17 04:35:23'),
(24, 1, 'Pengguna Baru Terdaftar', 'Calon pembeli baru telah terdaftar: Angelina (angel@gmail.com).', 'user', '/home', NULL, NULL, '2026-12-17 04:44:37', '2026-12-17 04:44:37'),
(25, 2, 'Pengguna Baru Terdaftar', 'Calon pembeli baru telah terdaftar: Angelina (angel@gmail.com).', 'user', '/home', NULL, NULL, '2026-12-17 04:44:37', '2026-12-17 04:44:37'),
(26, 1, 'Pesanan Baru', 'Pemesanan properti baru untuk: Prambanan Village - Tipe 65 (Grand Limasan) (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-12-17 04:44:46', '2026-12-17 04:44:46'),
(27, 2, 'Pesanan Baru', 'Pemesanan properti baru untuk: Prambanan Village - Tipe 65 (Grand Limasan) (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-12-17 04:44:46', '2026-12-17 04:44:46'),
(29, 1, 'Pesanan Baru', 'Pemesanan properti baru untuk: Prambanan Village - Tipe 36 (Limasan Minimalis) (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-12-17 08:43:33', '2026-12-17 08:43:33'),
(30, 2, 'Pesanan Baru', 'Pemesanan properti baru untuk: Prambanan Village - Tipe 36 (Limasan Minimalis) (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-12-17 08:43:33', '2026-12-17 08:43:33'),
(32, 1, 'Pesanan Baru', 'Pemesanan properti baru untuk: Joglo Amerta Prambanan (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-12-17 08:45:32', '2026-12-17 08:45:32'),
(33, 2, 'Pesanan Baru', 'Pemesanan properti baru untuk: Joglo Amerta Prambanan (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-12-17 08:45:32', '2026-12-17 08:45:32'),
(36, 1, 'Pengguna Baru Terdaftar', 'Calon pembeli baru telah terdaftar: Beby Tulip (beby@gmail.com).', 'user', '/home', NULL, NULL, '2026-12-21 14:45:25', '2026-12-21 14:45:25'),
(37, 2, 'Pengguna Baru Terdaftar', 'Calon pembeli baru telah terdaftar: Beby Tulip (beby@gmail.com).', 'user', '/home', NULL, NULL, '2026-12-21 14:45:25', '2026-12-21 14:45:25'),
(38, 1, 'Pesan Konsultasi Baru', 'Beby Tulip: Halo', 'consultation', '/consultations', NULL, NULL, '2026-12-22 01:57:50', '2026-12-22 01:57:50'),
(39, 2, 'Pesan Konsultasi Baru', 'Beby Tulip: Halo', 'consultation', '/consultations', NULL, NULL, '2026-12-22 01:57:50', '2026-12-22 01:57:50'),
(40, 18, 'Pesan Konsultasi Baru', 'staf@astana.com: Halo ada yg bisa saya bantu ?', 'consultation', '/consultations', NULL, NULL, '2026-12-22 02:17:27', '2026-12-22 02:17:27'),
(41, 1, 'Pesanan Baru', 'Pemesanan properti baru untuk: Joglo Amerta Prambanan (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-12-22 03:16:37', '2026-12-22 03:16:37'),
(42, 2, 'Pesanan Baru', 'Pemesanan properti baru untuk: Joglo Amerta Prambanan (QRIS).', 'purchase', '/purchase-status', NULL, NULL, '2026-12-22 03:16:37', '2026-12-22 03:16:37');

-- --------------------------------------------------------

--
-- Table structure for table `password_reset_requests`
--

CREATE TABLE `password_reset_requests` (
  `id_password_reset_request` bigint UNSIGNED NOT NULL,
  `user_id` bigint UNSIGNED NOT NULL,
  `code_hash` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `expires_at` datetime NOT NULL,
  `verified_at` datetime DEFAULT NULL,
  `consumed_at` datetime DEFAULT NULL,
  `attempt_count` int NOT NULL DEFAULT '0',
  `last_sent_at` datetime NOT NULL,
  `reset_session_token_hash` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `reset_session_expires_at` datetime DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `properties`
--

CREATE TABLE `properties` (
  `id_property` bigint UNSIGNED NOT NULL,
  `title` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `category` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `location` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `price` bigint UNSIGNED NOT NULL,
  `status` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'Tersedia',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `properties`
--

INSERT INTO `properties` (`id_property`, `title`, `category`, `location`, `price`, `status`, `created_at`, `updated_at`) VALUES
(19, 'Prambanan Village - Tipe 85 (2 Lantai)', 'Prambanan Village', 'Prambanan Village III, Area Sawah, Bugisan, Kec. Prambanan, Kabupaten Klaten, Jawa Tengah 57454', 685000000, 'Tersedia', '2026-11-05 02:32:55', '2026-12-21 08:59:21'),
(20, 'Prambanan Village - Tipe 65 (Grand Limasan)', 'Prambanan Village', 'Prambanan Village III, Area Sawah, Bugisan, Kec. Prambanan, Kabupaten Klaten, Jawa Tengah 57454', 495000000, 'Terjual', '2026-11-05 02:32:55', '2026-12-17 06:36:53'),
(21, 'Prambanan Village - Tipe 45 (Joglo Modern)', 'Prambanan Village', 'Prambanan Village III, Area Sawah, Bugisan, Kec. Prambanan, Kabupaten Klaten, Jawa Tengah 57454', 385000000, 'Tersedia', '2026-11-05 02:32:55', '2026-12-22 02:56:57'),
(22, 'Prambanan Village - Tipe 36 (Limasan Minimalis)', 'Prambanan Village', 'Prambanan Village III, Area Sawah, Bugisan, Kec. Prambanan, Kabupaten Klaten, Jawa Tengah 57454', 295000000, 'Tersedia', '2026-11-05 02:32:55', '2026-12-21 09:32:36'),
(23, 'Joglo Amerta Prambanan', 'Joglo Amerta', 'Joglo Amerta Prambanan, Jl. Manisrenggo, Bener, Bugisan, Kec. Prambanan, Kabupaten Klaten, Jawa Tengah 57454', 425000000, 'Sedang Dibooking', '2026-11-05 02:32:55', '2026-12-22 03:16:37'),
(24, 'Bhumi Svarga Prambanan - Tipe Joglo Bata Klasik', 'Bhumi Svarga', 'Bhumi Svarga Prambanan, Area Sawah, Bugisan, Kec. Prambanan, Kabupaten Klaten, Jawa Tengah 57454', 495000000, 'Terjual', '2026-11-05 02:32:55', '2026-12-21 09:32:36'),
(25, 'Bhumi Svarga Prambanan - Tipe Limasan Kembar', 'Bhumi Svarga', 'Bhumi Svarga Prambanan, Area Sawah, Bugisan, Kec. Prambanan, Kabupaten Klaten, Jawa Tengah 57454', 385000000, 'Tersedia', '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(26, 'Bhumi Svarga Prambanan - Tipe Joglo Modern', 'Bhumi Svarga', 'Bhumi Svarga Prambanan, Area Sawah, Bugisan, Kec. Prambanan, Kabupaten Klaten, Jawa Tengah 57454', 350000000, 'Tersedia', '2026-11-05 02:32:55', '2026-12-21 09:32:36'),
(27, 'Bhumi Svarga Prambanan - Tipe Limasan Luas', 'Bhumi Svarga', 'Bhumi Svarga Prambanan, Area Sawah, Bugisan, Kec. Prambanan, Kabupaten Klaten, Jawa Tengah 57454', 445000000, 'Tersedia', '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(28, 'Bhumi Svarga Prambanan - Tipe 2 Lantai (Blok C)', 'Bhumi Svarga', 'Bhumi Svarga Prambanan Blok C, Jl. Bhumi Svarga Blok C no. 2, Area Sawah, Bugisan, Prambanan, Kabupaten Klaten, Jawa Tengah 57454', 685000000, 'Tersedia', '2026-11-05 02:32:55', '2026-12-21 09:32:36');

-- --------------------------------------------------------

--
-- Table structure for table `property_consultation_requests`
--

CREATE TABLE `property_consultation_requests` (
  `id_property_consultation_request` bigint UNSIGNED NOT NULL,
  `buyer_user_id` bigint UNSIGNED NOT NULL,
  `property_id` bigint UNSIGNED DEFAULT NULL,
  `topic` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `preferred_contact_method` varchar(40) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'WhatsApp',
  `message` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `status` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'pending',
  `staff_notes` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
  `processed_by_user_id` bigint UNSIGNED DEFAULT NULL,
  `processed_at` datetime DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `property_consultation_requests`
--

INSERT INTO `property_consultation_requests` (`id_property_consultation_request`, `buyer_user_id`, `property_id`, `topic`, `preferred_contact_method`, `message`, `status`, `staff_notes`, `processed_by_user_id`, `processed_at`, `created_at`, `updated_at`) VALUES
(12, 18, NULL, 'Konsultasi umum', 'Chat Aplikasi', 'Halo, ada yang bisa kami bantu?', 'contacted', 'Staf siap membantu melalui chat.', 2, '2026-12-22 08:50:53', '2026-12-22 01:50:53', '2026-12-22 01:50:53');

-- --------------------------------------------------------

--
-- Table structure for table `property_gallery_images`
--

CREATE TABLE `property_gallery_images` (
  `id_property_gallery_image` bigint UNSIGNED NOT NULL,
  `property_id` bigint UNSIGNED NOT NULL,
  `image_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `title` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `subtitle` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `detail_primary` varchar(180) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `detail_secondary` varchar(180) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `sort_order` smallint UNSIGNED NOT NULL DEFAULT '1',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `property_gallery_images`
--

INSERT INTO `property_gallery_images` (`id_property_gallery_image`, `property_id`, `image_url`, `title`, `subtitle`, `detail_primary`, `detail_secondary`, `sort_order`, `created_at`, `updated_at`) VALUES
(121, 19, '/uploads/properties/prambanan_tipe_85.jpg', 'Tampak Depan (2 Lantai)', 'Fasad Utama Limasan Modern 2 Lantai', 'Bata ekspos & ukiran kayu jati', 'Balkon atas & carport luas', 1, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(122, 19, '/uploads/properties/pv_85_ruang_tamu.jpg', 'Ruang Tamu', 'Interior Mewah 2 Lantai Nuansa Jawa', 'Ruang tamu elegan dengan plafon void tinggi', 'Pintu gebyok ukir jati & lantai granit premium', 2, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(123, 19, '/uploads/properties/pv_85_ruang_keluarga.jpg', 'Ruang Keluarga', 'Area Kumpul Keluarga 2 Lantai', 'Pencahayaan alami & sirkulasi udara baik', 'Dekat taman samping & balkon', 3, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(124, 19, '/uploads/properties/pv_85_kamar_tidur.jpg', 'Kamar Tidur Utama', 'Master Bedroom Lantai 1 Mewah', 'Desain hangat & estetik, headboard ukir jati', 'Kamar mandi dalam & balkon pribadi', 4, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(125, 19, '/uploads/properties/pv_85_kamar_tidur2.jpg', 'Kamar Tidur Lantai 2', 'Kamar Tidur View Pegunungan Klaten', 'View menghadap pegunungan & sawah hijau', 'Balkon lantai 2 & jendela panoramik', 5, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(126, 19, '/uploads/properties/pv_85_dapur.jpg', 'Dapur Bersih', 'Area Dapur Modern 2 Lantai', 'Kitchen set minimalis rapi & modern', 'Wastafel stainless & rak bumbu lengkap', 6, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(127, 19, '/uploads/properties/pv_85_kamar_mandi.jpg', 'Kamar Mandi', 'Kamar Mandi Bersih Modern', 'Sanitair modern & shower', 'Keramik premium anti-slip', 7, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(128, 20, '/uploads/properties/prambanan_tipe_65.jpg', 'Tampak Depan (Grand Limasan)', 'Fasad Lebar Etnik Jawa Modern', 'Pintu Gebyok ukir jati mewah', 'Halaman & carport paving luas', 1, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(129, 20, '/uploads/properties/pv_65_ruang_tamu.jpg', 'Ruang Tamu', 'Interior Limasan Klasik Jawa Tradisional', 'Langit-langit kayu tinggi khas Limasan & dekorasi batik', 'Pintu gebyok ukir & suasana asri alami', 2, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(130, 20, '/uploads/properties/pv_65_kamar_tidur.jpg', 'Kamar Tidur Utama', 'Kamar Tidur Nyaman Grand Limasan', 'Ruangan luas & jendela lebar kayu jati', 'Pencahayaan alami maksimal', 3, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(131, 20, '/uploads/properties/pv_65_kamar_tidur2.jpg', 'Kamar Tidur Anak', 'Kamar Tidur Kedua', 'Cocok untuk anak/ruang kerja', 'Kusen kayu jati & sirkulasi baik', 4, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(132, 20, '/uploads/properties/pv_65_dapur.jpg', 'Dapur Minimalis', 'Dapur & Meja Makan Tipe 65', 'Area memasak bersih & lapang', 'Ventilasi udara terbuka alami', 5, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(133, 20, '/uploads/properties/pv_65_kamar_mandi.jpg', 'Kamar Mandi', 'Kamar Mandi Modern Tipe 65', 'Shower & closet duduk berkualitas', 'Keramik anti-slip estetik', 6, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(134, 21, '/uploads/properties/prambanan_tipe_45.jpg', 'Tampak Depan (Joglo Asri)', 'Fasad Joglo Tropis Modern Bata Ekspos', 'Bata ekspos merah & ukiran kayu jendela', 'Taman bunga & teras depan asri', 1, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(135, 21, '/uploads/properties/pv_45_ruang_tamu.jpg', 'Ruang Tamu', 'Interior Joglo Modern - View Candi Prambanan', 'Bata ekspos & kayu jati, nuansa etnik modern', 'View candi Prambanan dari jendela panoramik', 2, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(136, 21, '/uploads/properties/pv_45_kamar_tidur.jpg', 'Kamar Tidur Utama', 'Kamar Tidur Nyaman Joglo', 'Penataan fungsional & tenang', 'Sirkulasi udara segar alami dari taman', 3, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(137, 21, '/uploads/properties/pv_45_dapur.jpg', 'Dapur', 'Dapur Bersih Kompak Tipe 45', 'Meja dapur cor & kitchen sink modern', 'Mudah dibersihkan & ventilasi baik', 4, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(138, 21, '/uploads/properties/pv_45_kamar_mandi.jpg', 'Kamar Mandi', 'Kamar Mandi Bersih Tipe 45', 'Shower & kloset berkualitas', 'Dinding keramik estetik', 5, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(139, 22, '/uploads/properties/prambanan_tipe_36.jpg', 'Tampak Depan (Limasan Minimalis)', 'Fasad Limasan Compact & Elegan', 'Lisplang ukir putih & bata ekspos', 'Carport & jalan setapak batu alam', 1, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(140, 22, '/uploads/properties/pv_36_ruang_tamu.jpg', 'Ruang Tamu', 'Interior Limasan Minimalis Nyaman', 'Ruangan compact hangat & nyaman nuansa Jawa', 'Plafon kayu tinggi & jendela ventilasi jati', 2, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(141, 22, '/uploads/properties/pv_36_kamar_tidur.jpg', 'Kamar Tidur', 'Kamar Tidur Fungsional Tipe 36', 'Kenyamanan istirahat maksimal', 'Jendela ventilasi asri & sirkulasi udara', 3, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(142, 22, '/uploads/properties/pv_36_dapur.jpg', 'Dapur', 'Dapur Kompak Efisien Tipe 36', 'Penataan hemat ruang & praktis', 'Fasilitas memasak lengkap', 4, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(143, 22, '/uploads/properties/pv_36_kamar_mandi.jpg', 'Kamar Mandi', 'Kamar Mandi Bersih Tipe 36', 'Bersih & higienis', 'Shower & closet duduk', 5, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(144, 23, '/uploads/properties/joglo_amerta_prambanan.jpg', 'Tampak Depan (Klasik Modern)', 'Fasad Mewah Klasik Modern Eropa-Jawa', 'Pilar lengkung megah & pintu tinggi elegan', 'Halaman depan & carport luas', 1, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(145, 23, '/uploads/properties/ja_ruang_tamu.jpg', 'Ruang Tamu', 'Interior Ruang Tamu Mewah Joglo Amerta', 'Plafon tinggi & pencahayaan hangat nuansa premium', 'Lantai granit premium & ornamen mewah', 2, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(146, 23, '/uploads/properties/ja_ruang_keluarga.jpg', 'Ruang Keluarga', 'Area Kumpul Keluarga Joglo Amerta', 'Ruangan lapang & sirkulasi udara optimal', 'Kaca jendela besar & view taman', 3, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(147, 23, '/uploads/properties/ja_kamar_tidur.jpg', 'Kamar Tidur Utama', 'Master Bedroom Joglo Amerta', 'Desain estetik & tenang nuansa Jawa', 'Kamar mandi dalam & pencahayaan mewah', 4, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(148, 23, '/uploads/properties/ja_kamar_tidur2.jpg', 'Kamar Tidur Anak', 'Kamar Tidur Kedua Joglo Amerta', 'Fungsional untuk anak atau ruang kerja', 'Pencahayaan alami & sirkulasi udara baik', 5, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(149, 23, '/uploads/properties/ja_dapur.jpg', 'Dapur Minimalis', 'Dapur Bersih Joglo Amerta', 'Kitchen counter cor & wastafel modern', 'Ventilasi udara baik & bersih', 6, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(150, 23, '/uploads/properties/ja_kamar_mandi.jpg', 'Kamar Mandi', 'Kamar Mandi Modern Joglo Amerta', 'Sanitair lengkap, shower & closet duduk', 'Keramik dinding estetik premium', 7, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(151, 24, '/uploads/properties/bhumi_svarga_tipe_joglo_bata.jpg', 'Tampak Depan (Joglo Bata Klasik)', 'Fasad Joglo Bata Ekspos Klasik Jawa', 'Bata ekspos merah & atap genteng joglo', 'Pintu gebyok ukir jati & taman depan', 1, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(152, 24, '/uploads/properties/bs_joglo_bata_ruang_tamu.jpg', 'Ruang Tamu', 'Interior Klasik Jawa Modern', 'Suasana hangat & plafon tinggi khas joglo', 'Lantai keramik premium & ventilasi baik', 2, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(153, 24, '/uploads/properties/bs_joglo_bata_kamar_tidur.jpg', 'Kamar Tidur Utama', 'Kamar Tidur Nyaman Joglo Bata', 'Desain tenang & fungsional nuansa Jawa', 'Pencahayaan alami dari jendela kayu jati', 3, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(154, 24, '/uploads/properties/bs_joglo_bata_dapur.jpg', 'Dapur', 'Dapur Bersih Tipe Joglo Bata', 'Kitchen set rapi & modern', 'Ventilasi baik & bersih', 4, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(155, 24, '/uploads/properties/bs_joglo_bata_kamar_mandi.jpg', 'Kamar Mandi', 'Kamar Mandi Modern Joglo Bata', 'Sanitair lengkap & shower', 'Keramik estetik premium', 5, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(156, 25, '/uploads/properties/bhumi_svarga_tipe_limasan_kembar.jpg', 'Tampak Depan (Limasan Kembar)', 'Unit Kembar Limasan Area Sawah', 'Desain serasi berpasangan & taman kolektif', 'View area sawah & suasana asri', 1, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(157, 25, '/uploads/properties/bs_limasan_kembar_ruang_tamu.jpg', 'Ruang Tamu', 'Interior Limasan Kembar Hangat', 'Ruangan lapang & sirkulasi baik khas limasan', 'Pintu ukir kayu jati & dekorasi etnik', 2, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(158, 25, '/uploads/properties/bs_limasan_kembar_kamar_tidur.jpg', 'Kamar Tidur Utama', 'Kamar Tidur Limasan Kembar', 'Ruangan fungsional & estetik nuansa kayu', 'Jendela lebar & ventilasi asri sawah', 3, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(159, 25, '/uploads/properties/bs_limasan_kembar_dapur.jpg', 'Dapur', 'Dapur Kompak Limasan Kembar', 'Area memasak bersih & lapang', 'Fasilitas dapur lengkap', 4, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(160, 25, '/uploads/properties/bs_limasan_kembar_kamar_mandi.jpg', 'Kamar Mandi', 'Kamar Mandi Limasan Kembar', 'Shower & closet duduk berkualitas', 'Keramik anti-slip premium', 5, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(161, 26, '/uploads/properties/bhumi_svarga_tipe_joglo_modern.jpg', 'Tampak Depan (Joglo Modern)', 'Fasad Joglo Modern Putih & Bata', 'Cat putih bersih & atap joglo genteng merah', 'Taman bunga depan & jalan setapak', 1, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(162, 26, '/uploads/properties/bs_joglo_modern_ruang_tamu.jpg', 'Ruang Tamu', 'Ruang Tamu Cerah Joglo Modern', 'Interior terang & modern nuansa Jawa kontemporer', 'Plafon tinggi khas joglo & lantai premium', 2, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(163, 26, '/uploads/properties/bs_joglo_modern_kamar_tidur.jpg', 'Kamar Tidur Utama', 'Kamar Tidur Joglo Modern', 'Desain minimalis & nyaman', 'Pencahayaan alami maksimal dari jendela lebar', 3, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(164, 26, '/uploads/properties/bs_joglo_modern_dapur.jpg', 'Dapur', 'Dapur Minimalis Joglo Modern', 'Penataan rapi & efisien', 'Kitchen sink modern & bersih', 4, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(165, 26, '/uploads/properties/bs_joglo_modern_kamar_mandi.jpg', 'Kamar Mandi', 'Kamar Mandi Joglo Modern', 'Bersih & modern sanitair lengkap', 'Shower & closet duduk premium', 5, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(166, 27, '/uploads/properties/bhumi_svarga_tipe_limasan_luas.jpg', 'Tampak Depan (Limasan Luas)', 'Fasad Limasan Bata Lebar Motif Jawa', 'Bata ekspos luas & pagar motif batik Jawa', 'Carport lebar & halaman representatif', 1, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(167, 27, '/uploads/properties/bs_limasan_luas_ruang_tamu.jpg', 'Ruang Tamu', 'Ruang Tamu Luas Elegan', 'Ruangan lega & elegan khas limasan luas', 'Lantai granit & pencahayaan hangat optimal', 2, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(168, 27, '/uploads/properties/bs_limasan_luas_ruang_keluarga.jpg', 'Ruang Keluarga', 'Area Kumpul Keluarga Limasan', 'Ruang keluarga lapang & nyaman', 'Sirkulasi udara optimal & ventilasi baik', 3, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(169, 27, '/uploads/properties/bs_limasan_luas_kamar_tidur.jpg', 'Kamar Tidur Utama', 'Kamar Tidur Utama Limasan Luas', 'Desain hangat & luas nuansa Jawa', 'Kamar mandi dalam & sirkulasi baik', 4, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(170, 27, '/uploads/properties/bs_limasan_luas_kamar_tidur2.jpg', 'Kamar Tidur 2', 'Kamar Tidur Kedua Limasan Luas', 'Fungsional & nyaman dengan jendela lebar', 'Pencahayaan alami & sirkulasi baik', 5, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(171, 27, '/uploads/properties/bs_limasan_luas_dapur.jpg', 'Dapur', 'Dapur Luas Limasan', 'Area memasak lega & modern lengkap', 'Ventilasi udara terbuka & kitchen set rapi', 6, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(172, 27, '/uploads/properties/bs_limasan_luas_kamar_mandi.jpg', 'Kamar Mandi', 'Kamar Mandi Limasan Luas', 'Sanitair lengkap & modern premium', 'Keramik premium & anti-slip', 7, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(173, 28, '/uploads/properties/bhumi_svarga_tipe_2lantai.jpg', 'Tampak Depan (2 Lantai)', 'Fasad Joglo 2 Lantai Bata Ekspos Premium', 'Bata ekspos 2 lantai & atap joglo bertingkat', 'Balkon lantai 2, taman bunga & view pegunungan', 1, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(174, 28, '/uploads/properties/bs_2lantai_ruang_tamu.jpg', 'Ruang Tamu', 'Ruang Tamu Lantai 1 Mewah', 'Interior elegan dengan plafon tinggi khas joglo', 'Pintu ukir gebyok & lantai granit premium', 2, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(175, 28, '/uploads/properties/bs_2lantai_ruang_keluarga.jpg', 'Ruang Keluarga', 'Ruang Keluarga Lantai 1', 'Area santai keluarga yang lapang & nyaman', 'Pencahayaan alami & sirkulasi baik', 3, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(176, 28, '/uploads/properties/bs_2lantai_kamar_tidur.jpg', 'Kamar Tidur Utama', 'Master Bedroom Lantai 1 Premium', 'Desain mewah & tenang khas Jawa modern', 'Kamar mandi dalam & walk-in closet', 4, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(177, 28, '/uploads/properties/bs_2lantai_kamar_tidur2.jpg', 'Kamar Tidur Lantai 2', 'Kamar Tidur Lantai 2 View Balkon', 'View balkon & pegunungan Klaten indah', 'Kamar luas & pencahayaan maksimal', 5, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(178, 28, '/uploads/properties/bs_2lantai_dapur.jpg', 'Dapur Modern', 'Dapur Bersih 2 Lantai Premium', 'Kitchen set lengkap & modern', 'Wastafel & area memasak luas rapi', 6, '2026-11-05 02:32:55', '2026-11-05 02:32:55'),
(179, 28, '/uploads/properties/bs_2lantai_kamar_mandi.jpg', 'Kamar Mandi', 'Kamar Mandi Premium 2 Lantai', 'Sanitair mewah & shower modern', 'Keramik premium & dinding estetik', 7, '2026-11-05 02:32:55', '2026-11-05 02:32:55');

-- --------------------------------------------------------

--
-- Table structure for table `property_purchases`
--

CREATE TABLE `property_purchases` (
  `id_purchase` bigint UNSIGNED NOT NULL,
  `buyer_user_id` bigint UNSIGNED NOT NULL,
  `buyer_record_id` bigint UNSIGNED DEFAULT NULL,
  `property_id` bigint UNSIGNED NOT NULL,
  `payment_method` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `payment_account_number` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `payment_account_name` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `payment_amount` bigint UNSIGNED DEFAULT NULL,
  `payment_due_at` datetime DEFAULT NULL,
  `cancelled_at` datetime DEFAULT NULL,
  `buyer_name_snapshot` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `buyer_phone_snapshot` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `buyer_address_snapshot` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
  `notes` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
  `status` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'pending_payment',
  `payment_proof_path` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `payment_proof_uploaded_at` datetime DEFAULT NULL,
  `processed_by_user_id` bigint UNSIGNED DEFAULT NULL,
  `processed_by_name` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `rejection_reason` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `processed_at` datetime DEFAULT NULL,
  `midtrans_order_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `midtrans_transaction_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `midtrans_qr_url` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
  `midtrans_payment_status` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `midtrans_expiry_time` datetime DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `midtrans_gross_amount` bigint UNSIGNED DEFAULT NULL,
  `midtrans_environment` varchar(16) COLLATE utf8mb4_general_ci DEFAULT NULL,
  `midtrans_original_gross_amount` bigint UNSIGNED DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `property_purchases`
--

INSERT INTO `property_purchases` (`id_purchase`, `buyer_user_id`, `buyer_record_id`, `property_id`, `payment_method`, `payment_account_number`, `payment_account_name`, `payment_amount`, `payment_due_at`, `cancelled_at`, `buyer_name_snapshot`, `buyer_phone_snapshot`, `buyer_address_snapshot`, `notes`, `status`, `payment_proof_path`, `payment_proof_uploaded_at`, `processed_by_user_id`, `processed_by_name`, `rejection_reason`, `processed_at`, `midtrans_order_id`, `midtrans_transaction_id`, `midtrans_qr_url`, `midtrans_payment_status`, `midtrans_expiry_time`, `created_at`, `updated_at`, `midtrans_gross_amount`, `midtrans_environment`, `midtrans_original_gross_amount`) VALUES
(4, 1, 1, 20, 'Transfer Bank', NULL, NULL, 495000000, NULL, NULL, 'Hendra Kusuma', '081234567890', 'Jl. Palagan Tentara Pelajar No. 12, Sleman, DIY', 'Pembelian unit Prambanan Village Tipe 65 - Lunas via transfer BRI (Sosmed Instagram)', 'confirmed', NULL, NULL, 1, 'Admin Astana', NULL, '2026-10-15 11:00:00', NULL, NULL, NULL, NULL, NULL, '2026-10-15 03:30:00', '2026-12-21 09:32:36', NULL, NULL, NULL),
(5, 1, 2, 24, 'Cicilan', NULL, NULL, 495000000, NULL, NULL, 'Ratna Dewi Susanti', '085678901234', 'Jl. Godean Km 5, Gamping, Sleman, DIY', 'Pembelian unit Bhumi Svarga Tipe Joglo Bata Klasik - Cicilan selesai 24 bulan lunas (Sosmed Facebook)', 'confirmed', NULL, NULL, 1, 'Admin Astana', NULL, '2026-10-28 15:00:00', NULL, NULL, NULL, NULL, NULL, '2026-10-28 07:15:00', '2026-12-21 09:32:36', NULL, NULL, NULL),
(27, 18, 24, 21, 'QRIS', '-', 'Midtrans Payment Gateway', 385000000, '2026-12-25 09:56:56', '2026-12-22 09:56:57', 'Beby Tulip', NULL, NULL, NULL, 'cancelled', NULL, NULL, NULL, NULL, 'QRIS Midtrans gagal dibuat; silakan buat pesanan baru', NULL, NULL, NULL, NULL, 'pending', NULL, '2026-12-22 02:56:56', '2026-12-22 02:56:57', NULL, 'sandbox', NULL),
(28, 18, 24, 23, 'QRIS', '-', 'Midtrans Payment Gateway', 425000000, '2026-12-25 10:16:37', NULL, 'Beby Tulip', NULL, NULL, NULL, 'pending_payment', NULL, NULL, NULL, NULL, NULL, NULL, 'ASTANA-28-1797909397215', 'fed9fba6-8ae4-420d-9a8a-dff55fc67643', 'https://api.sandbox.midtrans.com/v2/qris/fed9fba6-8ae4-420d-9a8a-dff55fc67643/qr-code', 'pending', '2026-12-22 10:31:37', '2026-12-22 03:16:37', '2026-12-22 03:16:37', 1000000, 'sandbox', 425000000);

-- --------------------------------------------------------

--
-- Table structure for table `schema_migrations`
--

CREATE TABLE `schema_migrations` (
  `id` bigint UNSIGNED NOT NULL,
  `filename` varchar(255) NOT NULL,
  `applied_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `schema_migrations`
--

INSERT INTO `schema_migrations` (`id`, `filename`, `applied_at`) VALUES
(1, '0001_initial_schema.sql', '2026-11-04 15:53:14'),
(2, '0002_add_social_auth_columns.sql', '2026-11-04 15:53:14'),
(3, '0003_add_midtrans_payment_columns.sql', '2026-11-04 15:53:14'),
(4, '0004_add_buyer_records.sql', '2026-11-04 15:53:14'),
(5, '0005_remove_dummy_midtrans_qr.sql', '2026-11-06 01:04:07'),
(6, '0006_add_midtrans_gross_amount.sql', '2026-12-17 04:17:30'),
(7, '0007_add_backend_maintenance_operations.sql', '2026-12-17 04:17:30'),
(8, '0008_link_purchases_to_buyer_records.sql', '2026-12-17 05:27:13'),
(9, '0009_review_late_midtrans_settlements.sql', '2026-12-17 06:00:50'),
(10, '0010_review_unknown_midtrans_environment.sql', '2026-12-17 06:00:50'),
(11, '0011_add_consultation_message_interactions.sql', '2026-12-18 12:35:22'),
(12, '0012_add_consultation_message_deletion.sql', '2026-12-18 13:03:53'),
(13, '0013_add_midtrans_original_gross_amount.sql', '2026-12-22 02:40:07');

-- --------------------------------------------------------

--
-- Table structure for table `survey_requests`
--

CREATE TABLE `survey_requests` (
  `id_survey` bigint UNSIGNED NOT NULL,
  `buyer_user_id` bigint UNSIGNED NOT NULL,
  `property_id` bigint UNSIGNED NOT NULL,
  `requested_date` date NOT NULL,
  `requested_time` time DEFAULT NULL,
  `notes` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
  `status` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'pending',
  `approved_schedule_date` date DEFAULT NULL,
  `approved_schedule_time` time DEFAULT NULL,
  `rejection_reason` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `processed_by_user_id` bigint UNSIGNED DEFAULT NULL,
  `processed_at` datetime DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `todo_lists`
--

CREATE TABLE `todo_lists` (
  `id_todo_list` bigint UNSIGNED NOT NULL,
  `user_id` bigint UNSIGNED NOT NULL,
  `title` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `status` enum('pending','completed') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending',
  `due_date` date DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `todo_lists`
--

INSERT INTO `todo_lists` (`id_todo_list`, `user_id`, `title`, `description`, `status`, `due_date`, `created_at`, `updated_at`) VALUES
(6, 2, 'Cek ketersediaan properti', NULL, 'pending', NULL, '2026-11-05 09:56:34', '2026-11-05 09:56:34');

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id_user` bigint UNSIGNED NOT NULL,
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `email` varchar(191) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `phone` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '',
  `password_hash` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `role` enum('staf','admin','pembeli') CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'pembeli',
  `profile_photo_path` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `auth_provider` enum('local','google','facebook') CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'local',
  `provider_id` varchar(191) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`id_user`, `name`, `email`, `phone`, `password_hash`, `role`, `profile_photo_path`, `auth_provider`, `provider_id`, `is_active`, `created_at`, `updated_at`) VALUES
(1, 'Admin Astana', 'admin@astana.com', '085158277835', '$2b$10$hEpVttutVA/8O42zw71PauHChwmt2N8dAuohhh1TIFQ5HMW0lVQmW', 'admin', NULL, 'local', NULL, 1, '2026-11-05 01:29:49', '2026-11-05 01:39:01'),
(2, 'Staf Astana', 'staf@astana.com', '087762004351', '$2b$10$5lz5XG41yBnxKVvgV89.n.8CdezUulGF5xp8V8bvYZ5k7knnEv9Wi', 'staf', NULL, 'local', NULL, 1, '2026-11-05 01:36:53', '2026-11-05 01:36:53'),
(18, 'Beby Tulip', 'beby@gmail.com', '085158277845', '$2b$10$TuXZiSPxaipPQhW03VGShODs/Y2VPIb96XHsRphr3X..13EpA5XN2', 'pembeli', NULL, 'local', NULL, 1, '2026-12-21 14:45:25', '2026-12-21 14:45:25');

-- --------------------------------------------------------

--
-- Table structure for table `user_buyer_profiles`
--

CREATE TABLE `user_buyer_profiles` (
  `id_user_buyer_profile` bigint UNSIGNED NOT NULL,
  `user_id` bigint UNSIGNED NOT NULL,
  `whatsapp` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `contact_note` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `recipient_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `address_line` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `province` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `city` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `district` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `subdistrict` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `postal_code` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `landmark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `user_property_preferences`
--

CREATE TABLE `user_property_preferences` (
  `id_user_property_preference` bigint UNSIGNED NOT NULL,
  `user_id` bigint UNSIGNED NOT NULL,
  `preferred_categories` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `preferred_location` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `min_price` bigint UNSIGNED DEFAULT NULL,
  `max_price` bigint UNSIGNED DEFAULT NULL,
  `min_bedrooms` tinyint UNSIGNED DEFAULT NULL,
  `min_bathrooms` tinyint UNSIGNED DEFAULT NULL,
  `min_building_area` int UNSIGNED DEFAULT NULL,
  `min_land_area` int UNSIGNED DEFAULT NULL,
  `notes` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `user_property_preferences`
--

INSERT INTO `user_property_preferences` (`id_user_property_preference`, `user_id`, `preferred_categories`, `preferred_location`, `min_price`, `max_price`, `min_bedrooms`, `min_bathrooms`, `min_building_area`, `min_land_area`, `notes`, `created_at`, `updated_at`) VALUES
(1, 18, '[\"Bhumi Svarga\"]', 'Bhumi Svarga Prambanan Blok C, Jl. Bhumi Svarga Blok C no. 2, Area Sawah, Bugisan, Prambanan, Kabupaten Klaten, Jawa Tengah 57454', 100000000, 1000000000, NULL, NULL, NULL, NULL, 'Klaten', '2026-12-22 01:11:51', '2026-12-22 01:11:51');

--
-- Indexes for dumped tables
--

--
-- Indexes for table `backend_maintenance_operations`
--
ALTER TABLE `backend_maintenance_operations`
  ADD PRIMARY KEY (`operation_key`);

--
-- Indexes for table `buyer_records`
--
ALTER TABLE `buyer_records`
  ADD PRIMARY KEY (`id_buyer_record`),
  ADD UNIQUE KEY `buyer_records_linked_user_unique` (`linked_user_id`);

--
-- Indexes for table `consultation_messages`
--
ALTER TABLE `consultation_messages`
  ADD PRIMARY KEY (`id_consultation_message`),
  ADD KEY `consultation_messages_consultation_id_idx` (`consultation_id`),
  ADD KEY `consultation_messages_sender_user_id_idx` (`sender_user_id`),
  ADD KEY `consultation_messages_reply_to_message_id_idx` (`reply_to_message_id`),
  ADD KEY `consultation_messages_deleted_at_idx` (`deleted_at`),
  ADD KEY `consultation_messages_deleted_by_user_id_foreign` (`deleted_by_user_id`);

--
-- Indexes for table `consultation_message_user_hides`
--
ALTER TABLE `consultation_message_user_hides`
  ADD PRIMARY KEY (`message_id`,`user_id`),
  ADD KEY `consultation_message_user_hides_user_id_idx` (`user_id`);

--
-- Indexes for table `historical_sales`
--
ALTER TABLE `historical_sales`
  ADD PRIMARY KEY (`id_historical_sale`),
  ADD KEY `historical_sales_buyer_record_idx` (`buyer_record_id`),
  ADD KEY `historical_sales_property_idx` (`property_id`);

--
-- Indexes for table `invoices`
--
ALTER TABLE `invoices`
  ADD PRIMARY KEY (`id_invoice`),
  ADD UNIQUE KEY `invoice_number` (`invoice_number`),
  ADD UNIQUE KEY `purchase_id` (`purchase_id`);

--
-- Indexes for table `notifications`
--
ALTER TABLE `notifications`
  ADD PRIMARY KEY (`id_notification`);

--
-- Indexes for table `password_reset_requests`
--
ALTER TABLE `password_reset_requests`
  ADD PRIMARY KEY (`id_password_reset_request`),
  ADD KEY `password_reset_requests_user_id_index` (`user_id`),
  ADD KEY `password_reset_requests_expires_at_index` (`expires_at`);

--
-- Indexes for table `properties`
--
ALTER TABLE `properties`
  ADD PRIMARY KEY (`id_property`),
  ADD KEY `properties_status_index` (`status`);

--
-- Indexes for table `property_consultation_requests`
--
ALTER TABLE `property_consultation_requests`
  ADD PRIMARY KEY (`id_property_consultation_request`),
  ADD KEY `property_consultation_requests_status_index` (`status`),
  ADD KEY `property_consultation_requests_buyer_user_id_index` (`buyer_user_id`),
  ADD KEY `property_consultation_requests_property_id_index` (`property_id`),
  ADD KEY `property_consultation_requests_processed_by_user_id_index` (`processed_by_user_id`);

--
-- Indexes for table `property_gallery_images`
--
ALTER TABLE `property_gallery_images`
  ADD PRIMARY KEY (`id_property_gallery_image`),
  ADD KEY `property_gallery_images_property_id_index` (`property_id`);

--
-- Indexes for table `property_purchases`
--
ALTER TABLE `property_purchases`
  ADD PRIMARY KEY (`id_purchase`),
  ADD KEY `pp_buyer_user_id_index` (`buyer_user_id`),
  ADD KEY `pp_property_id_index` (`property_id`),
  ADD KEY `pp_status_index` (`status`),
  ADD KEY `pp_processed_by_user_id_index` (`processed_by_user_id`),
  ADD KEY `pp_payment_due_at_index` (`payment_due_at`),
  ADD KEY `pp_midtrans_order_id_index` (`midtrans_order_id`),
  ADD KEY `pp_buyer_record_id_index` (`buyer_record_id`);

--
-- Indexes for table `schema_migrations`
--
ALTER TABLE `schema_migrations`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `schema_migrations_filename_unique` (`filename`);

--
-- Indexes for table `survey_requests`
--
ALTER TABLE `survey_requests`
  ADD PRIMARY KEY (`id_survey`),
  ADD KEY `survey_requests_status_index` (`status`),
  ADD KEY `survey_requests_buyer_user_id_index` (`buyer_user_id`),
  ADD KEY `survey_requests_property_id_index` (`property_id`),
  ADD KEY `survey_requests_processed_by_user_id_index` (`processed_by_user_id`);

--
-- Indexes for table `todo_lists`
--
ALTER TABLE `todo_lists`
  ADD PRIMARY KEY (`id_todo_list`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id_user`),
  ADD UNIQUE KEY `users_email_unique` (`email`),
  ADD KEY `idx_users_provider` (`auth_provider`,`provider_id`);

--
-- Indexes for table `user_buyer_profiles`
--
ALTER TABLE `user_buyer_profiles`
  ADD PRIMARY KEY (`id_user_buyer_profile`);

--
-- Indexes for table `user_property_preferences`
--
ALTER TABLE `user_property_preferences`
  ADD PRIMARY KEY (`id_user_property_preference`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `buyer_records`
--
ALTER TABLE `buyer_records`
  MODIFY `id_buyer_record` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=26;

--
-- AUTO_INCREMENT for table `consultation_messages`
--
ALTER TABLE `consultation_messages`
  MODIFY `id_consultation_message` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=14;

--
-- AUTO_INCREMENT for table `historical_sales`
--
ALTER TABLE `historical_sales`
  MODIFY `id_historical_sale` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=21;

--
-- AUTO_INCREMENT for table `invoices`
--
ALTER TABLE `invoices`
  MODIFY `id_invoice` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `notifications`
--
ALTER TABLE `notifications`
  MODIFY `id_notification` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=43;

--
-- AUTO_INCREMENT for table `password_reset_requests`
--
ALTER TABLE `password_reset_requests`
  MODIFY `id_password_reset_request` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `properties`
--
ALTER TABLE `properties`
  MODIFY `id_property` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=29;

--
-- AUTO_INCREMENT for table `property_consultation_requests`
--
ALTER TABLE `property_consultation_requests`
  MODIFY `id_property_consultation_request` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=13;

--
-- AUTO_INCREMENT for table `property_gallery_images`
--
ALTER TABLE `property_gallery_images`
  MODIFY `id_property_gallery_image` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=180;

--
-- AUTO_INCREMENT for table `property_purchases`
--
ALTER TABLE `property_purchases`
  MODIFY `id_purchase` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=29;

--
-- AUTO_INCREMENT for table `schema_migrations`
--
ALTER TABLE `schema_migrations`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=14;

--
-- AUTO_INCREMENT for table `survey_requests`
--
ALTER TABLE `survey_requests`
  MODIFY `id_survey` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=13;

--
-- AUTO_INCREMENT for table `todo_lists`
--
ALTER TABLE `todo_lists`
  MODIFY `id_todo_list` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id_user` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=19;

--
-- AUTO_INCREMENT for table `user_buyer_profiles`
--
ALTER TABLE `user_buyer_profiles`
  MODIFY `id_user_buyer_profile` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT for table `user_property_preferences`
--
ALTER TABLE `user_property_preferences`
  MODIFY `id_user_property_preference` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `consultation_messages`
--
ALTER TABLE `consultation_messages`
  ADD CONSTRAINT `consultation_messages_deleted_by_user_id_foreign` FOREIGN KEY (`deleted_by_user_id`) REFERENCES `users` (`id_user`) ON DELETE SET NULL,
  ADD CONSTRAINT `consultation_messages_reply_to_message_id_foreign` FOREIGN KEY (`reply_to_message_id`) REFERENCES `consultation_messages` (`id_consultation_message`) ON DELETE SET NULL;

--
-- Constraints for table `consultation_message_user_hides`
--
ALTER TABLE `consultation_message_user_hides`
  ADD CONSTRAINT `consultation_message_user_hides_message_id_foreign` FOREIGN KEY (`message_id`) REFERENCES `consultation_messages` (`id_consultation_message`) ON DELETE CASCADE,
  ADD CONSTRAINT `consultation_message_user_hides_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id_user`) ON DELETE CASCADE;

--
-- Constraints for table `property_purchases`
--
ALTER TABLE `property_purchases`
  ADD CONSTRAINT `pp_buyer_record_id_foreign` FOREIGN KEY (`buyer_record_id`) REFERENCES `buyer_records` (`id_buyer_record`) ON DELETE SET NULL;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
