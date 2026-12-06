-- Medical Records — consent-based access
-- MySQL 8 / MariaDB compatible. Normalised to 3NF.

CREATE DATABASE IF NOT EXISTS medical_records
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE medical_records;

CREATE TABLE patients (
    patient_id      BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    health_id       CHAR(12)    NOT NULL UNIQUE,   -- public-facing unique health identifier
    full_name       VARCHAR(120) NOT NULL,
    date_of_birth   DATE         NOT NULL,
    phone           VARCHAR(15)  NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE doctors (
    doctor_id       BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    license_no      VARCHAR(40)  NOT NULL UNIQUE,
    full_name       VARCHAR(120) NOT NULL,
    hospital        VARCHAR(160) NULL,
    email           VARCHAR(160) NOT NULL UNIQUE,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Consent is append-only. Revoking sets revoked_at; the row is never deleted.
CREATE TABLE consents (
    consent_id      BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    patient_id      BIGINT UNSIGNED NOT NULL,
    doctor_id       BIGINT UNSIGNED NOT NULL,
    scope           VARCHAR(120) NOT NULL DEFAULT 'full-history',
    granted_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at      TIMESTAMP    NULL,
    revoked_at      TIMESTAMP    NULL,
    CONSTRAINT fk_consent_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    CONSTRAINT fk_consent_doctor  FOREIGN KEY (doctor_id)  REFERENCES doctors(doctor_id),
    INDEX idx_consent_lookup (patient_id, doctor_id, revoked_at)
);

CREATE TABLE medical_records (
    record_id       BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    patient_id      BIGINT UNSIGNED NOT NULL,
    doctor_id       BIGINT UNSIGNED NOT NULL,
    record_type     VARCHAR(40)  NOT NULL,          -- diagnosis | prescription | lab | imaging
    summary         TEXT         NOT NULL,
    recorded_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_record_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    CONSTRAINT fk_record_doctor  FOREIGN KEY (doctor_id)  REFERENCES doctors(doctor_id),
    INDEX idx_record_patient_time (patient_id, recorded_at)
);

-- Every access attempt lands here, allowed or denied.
CREATE TABLE audit_log (
    audit_id        BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    patient_id      BIGINT UNSIGNED NOT NULL,
    doctor_id       BIGINT UNSIGNED NOT NULL,
    consent_id      BIGINT UNSIGNED NULL,
    action          ENUM('read','denied') NOT NULL,
    ip_address      VARCHAR(45)  NULL,
    occurred_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_audit_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    CONSTRAINT fk_audit_doctor  FOREIGN KEY (doctor_id)  REFERENCES doctors(doctor_id),
    INDEX idx_audit_patient_time (patient_id, occurred_at)
);
