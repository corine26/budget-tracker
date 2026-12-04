# Incident Response Runbook: Budget Tracker readiness failure

Service: budget-tracker (private local copy) | Readiness URL: http://localhost:8000/health/ready
Responder (driver): [name] | Reviewer: [name]

| Phase | Action | Owner | Done when |
|---|---|---|---|
| Detection | The checker script prints an ALERT after 2 consecutive readiness failures. Record the time as the incident start. | Responder | Alert line saved |
| Triage | Compare /health/live and /health/ready. Live 200 with ready 503 means the app runs but the database is unreachable. Check DB_PORT and that MySQL is running (never print passwords). | Responder | Failing component identified |
| Containment | Tell the partner. Pause all test writes (no new requests or status changes). | Responder + Reviewer | Both confirm writes are paused |
| Evidence preservation | Save the health.ready log lines and the checker output. Sanitized: no environment values, passwords or record contents. | Reviewer | Files saved outside Git |
| Recovery | Restore the saved DB_PORT in .env, run php artisan config:clear, restart php artisan serve. | Responder | DB_PORT equals the saved value |
| Verification | Readiness returns HTTP 200. Login works. Smoke tests pass (student login, create MON-RECOVERY-10, admin status update, student 403). MON-LAB-10 still exists. | Reviewer | All checks pass |
| Communication | Message the partner at detection, containment and recovery, each with a time. Send a final summary. | Responder | Three messages sent |
| Review | Write the blameless review. Add a corrective action with an owner to docs/backlog.md. | Both | Review committed |

Expected recovery: restore the original DB_PORT and clear the configuration cache.
Restoration is verified when readiness is HTTP 200 and database-backed functions work again.