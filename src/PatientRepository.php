<?php
declare(strict_types=1);

require_once __DIR__ . '/Database.php';

/**
 * Reads patient records only while an active consent exists,
 * and writes every read (or denial) to the audit log.
 */
final class PatientRepository
{
    public function __construct(private PDO $db) {}

    public function hasActiveConsent(int $patientId, int $doctorId): bool
    {
        $sql = 'SELECT consent_id FROM consents
                WHERE patient_id = :patient
                  AND doctor_id  = :doctor
                  AND revoked_at IS NULL
                  AND (expires_at IS NULL OR expires_at > NOW())
                LIMIT 1';

        $stmt = $this->db->prepare($sql);
        $stmt->execute([':patient' => $patientId, ':doctor' => $doctorId]);
        return (bool) $stmt->fetchColumn();
    }

    /** @return array<int, array<string, mixed>> */
    public function recordsFor(int $patientId, int $doctorId, ?string $ip = null): array
    {
        if (!$this->hasActiveConsent($patientId, $doctorId)) {
            $this->audit($patientId, $doctorId, null, 'denied', $ip);
            throw new RuntimeException('No active consent for this patient.');
        }

        $consentId = $this->activeConsentId($patientId, $doctorId);
        $this->audit($patientId, $doctorId, $consentId, 'read', $ip);

        $sql = 'SELECT record_id, record_type, summary, recorded_at
                FROM medical_records
                WHERE patient_id = :patient
                ORDER BY recorded_at DESC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute([':patient' => $patientId]);
        return $stmt->fetchAll();
    }

    public function revokeConsent(int $patientId, int $doctorId): void
    {
        $sql = 'UPDATE consents SET revoked_at = NOW()
                WHERE patient_id = :patient AND doctor_id = :doctor AND revoked_at IS NULL';
        $stmt = $this->db->prepare($sql);
        $stmt->execute([':patient' => $patientId, ':doctor' => $doctorId]);
    }

    private function activeConsentId(int $patientId, int $doctorId): ?int
    {
        $sql = 'SELECT consent_id FROM consents
                WHERE patient_id = :patient AND doctor_id = :doctor
                  AND revoked_at IS NULL
                  AND (expires_at IS NULL OR expires_at > NOW())
                LIMIT 1';
        $stmt = $this->db->prepare($sql);
        $stmt->execute([':patient' => $patientId, ':doctor' => $doctorId]);
        $id = $stmt->fetchColumn();
        return $id === false ? null : (int) $id;
    }

    private function audit(int $patientId, int $doctorId, ?int $consentId, string $action, ?string $ip): void
    {
        $sql = 'INSERT INTO audit_log (patient_id, doctor_id, consent_id, action, ip_address)
                VALUES (:patient, :doctor, :consent, :action, :ip)';
        $stmt = $this->db->prepare($sql);
        $stmt->execute([
            ':patient' => $patientId,
            ':doctor'  => $doctorId,
            ':consent' => $consentId,
            ':action'  => $action,
            ':ip'      => $ip,
        ]);
    }
}
