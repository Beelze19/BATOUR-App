-- BATOUR: skema database MySQL/MariaDB (XAMPP).
-- Cara pakai: phpMyAdmin > tab "Import" > pilih file ini > Go.
-- File ini membuat database "batour" beserta semua tabelnya.

CREATE DATABASE IF NOT EXISTS batour CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE batour;

CREATE TABLE IF NOT EXISTS users (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(100) NOT NULL,
  email         VARCHAR(150) NOT NULL UNIQUE,
  phone         VARCHAR(30)  NOT NULL DEFAULT '',
  password_hash VARCHAR(255) NOT NULL,
  role          ENUM('user','admin') NOT NULL DEFAULT 'user',
  created_at    DATETIME NOT NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS branches (
  id      VARCHAR(40)  PRIMARY KEY,
  name    VARCHAR(100) NOT NULL,
  address VARCHAR(255) NOT NULL DEFAULT ''
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS destinations (
  id          VARCHAR(40)  PRIMARY KEY,
  name        VARCHAR(150) NOT NULL,
  category    VARCHAR(50)  NOT NULL DEFAULT '',
  description TEXT,
  open_hours  VARCHAR(50)  NOT NULL DEFAULT '',
  price       BIGINT NOT NULL DEFAULT 0,
  active      TINYINT(1) NOT NULL DEFAULT 1,
  created_at  DATETIME NOT NULL,
  updated_at  DATETIME NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS homestays (
  id              VARCHAR(40)  PRIMARY KEY,
  branch_id       VARCHAR(40)  NOT NULL,
  name            VARCHAR(100) NOT NULL,
  price_per_night BIGINT NOT NULL DEFAULT 0,
  capacity        INT NOT NULL DEFAULT 1,
  facilities      TEXT,
  active          TINYINT(1) NOT NULL DEFAULT 1,
  created_at      DATETIME NOT NULL,
  updated_at      DATETIME NULL,
  INDEX idx_branch (branch_id)
) ENGINE=InnoDB;

-- Foto destinasi/homestay. File disimpan di folder storage/, nama file di sini.
-- Urutan terkecil (sort_order) = foto sampul.
CREATE TABLE IF NOT EXISTS photos (
  id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  owner_type VARCHAR(20) NOT NULL,          -- 'destinations' atau 'homestays'
  owner_id   VARCHAR(40) NOT NULL,
  file       VARCHAR(150) NOT NULL,
  sort_order INT NOT NULL DEFAULT 0,
  INDEX idx_owner (owner_type, owner_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS bookings (
  id                 VARCHAR(40) PRIMARY KEY,
  user_id            INT UNSIGNED NOT NULL,
  user_name          VARCHAR(100) NOT NULL,
  type               ENUM('homestay','tour') NOT NULL,
  homestay_id        VARCHAR(40) NULL,
  homestay_name      VARCHAR(100) NULL,
  branch_name        VARCHAR(100) NULL,
  check_in           DATE NULL,
  check_out          DATE NULL,
  nights             INT NULL,
  guests             INT NULL,
  destination_ids    TEXT NULL,             -- JSON
  destination_names  TEXT NULL,             -- JSON
  participants       INT NULL,
  tour_date          DATE NULL,
  with_guide         TINYINT(1) NOT NULL DEFAULT 0,
  total_price        BIGINT NOT NULL,
  va_number          VARCHAR(30) NOT NULL,
  status             VARCHAR(20) NOT NULL,  -- awaiting_payment, pending, confirmed, rejected, cancelled, completed
  status_reason      VARCHAR(255) NULL,
  payment_type       VARCHAR(10) NULL,      -- full / dp
  paid_amount        BIGINT NULL,
  payment_proof_file VARCHAR(150) NULL,
  paid_at            DATETIME NULL,
  confirmed_at       DATETIME NULL,
  created_at         DATETIME NOT NULL,
  updated_at         DATETIME NULL,
  expires_at         DATETIME NOT NULL,
  INDEX idx_user (user_id),
  INDEX idx_status (status, created_at)
) ENGINE=InnoDB;

-- Kunci tanggal kamar (anti double booking). Satu baris = satu kamar pada satu malam.
-- PRIMARY KEY (homestay_id, date) membuat database sendiri menolak pesanan ganda.
CREATE TABLE IF NOT EXISTS availability (
  homestay_id VARCHAR(40) NOT NULL,
  date        DATE NOT NULL,
  booking_id  VARCHAR(40) NULL,
  user_id     INT UNSIGNED NULL,
  user_name   VARCHAR(100) NOT NULL DEFAULT '',
  status      VARCHAR(20) NOT NULL,         -- awaiting_payment, pending, confirmed, blocked
  expires_at  DATETIME NULL,
  note        VARCHAR(255) NOT NULL DEFAULT '',
  PRIMARY KEY (homestay_id, date),
  INDEX idx_date (date),
  INDEX idx_booking (booking_id)
) ENGINE=InnoDB;
