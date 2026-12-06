# Medical Records API — Consent-Based Access

A backend design for a lifetime medical record system where a doctor can only read
a patient's history **while the patient's consent is active**, and every read is
written to an audit trail.

## The problem
Medical records are fragmented across hospitals. Any centralised fix creates a
privacy problem: who is allowed to see a lifetime of someone's health data?

## Design decisions
1. **Consent is a record, not a checkbox.** Consent is a row with `granted_at`,
   `revoked_at`, `scope` and `doctor_id`. Revoking sets `revoked_at`; the row is never deleted.
2. **Every read is logged.** `audit_log` records who read which record, when, and under which consent.
3. **Revoking consent does not delete history.** The patient keeps the data; only access changes.
4. **Unique health identifier** links records across facilities without exposing personal details.

## Contents
- `db/schema.sql` — normalised MySQL schema (patients, doctors, consents, records, audit_log) with FKs and indexes
- `src/Database.php` — PDO connection helper
- `src/PatientRepository.php` — consent check + audit logging, using prepared statements

## Run it
```bash
mysql -u root -p < db/schema.sql
```
Then point `src/Database.php` at your local MySQL (XAMPP works).

## Roadmap (next commits)
- [ ] `POST /consent` and `DELETE /consent/{id}` endpoints
- [ ] `GET /patients/{id}/records` with a consent check middleware
- [ ] Session-based doctor authentication
- [ ] Test suite with a seeded database
- [ ] ER diagram in `docs/er-diagram.png`

## Project status
Schema and repository layer are written. HTTP layer is next.

## Author
Harsh Mishra — MCA, BIT Mesra · [LinkedIn](https://www.linkedin.com/in/harsh-mishra-150516307)
