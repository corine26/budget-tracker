# Blameless Incident Review: simulated database outage (Laboratory 10)

## Timeline
| Time | Event |
|---|---|
| [time] | DB_PORT changed to an unused port to simulate an outage (incident start) |
| [time] | Checker reported the second readiness failure; ALERT raised (detection) |
| [time] | Partner notified; test writes paused (communication, containment) |
| [time] | Sanitized evidence saved |
| [time] | Original DB_PORT restored and configuration cleared (recovery) |
| [time] | Readiness HTTP 200; smoke tests passed |

## Impact
[Database-backed pages failed for [ ] minutes. Liveness stayed HTTP 200. Fictional data only; no data lost.]

## Verified cause
[DB_PORT temporarily pointed to an unused port, so the application could not connect to MySQL.]

## Contributing factors
- [The change was made on purpose for the exercise.]
- [The readiness check was run by hand, so detection depended on a person.]

## Recovery result
[Service restored by restoring the saved port; MON-LAB-10 record intact; post-recovery tests passed.]

## Corrective action
- [Run the readiness checker on a schedule and deliver the alert to the responder.] Owner: [name]. Due: [date].