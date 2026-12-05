# Case 03 — OOMKilled pods after dependency upgrade

**Severity:** SEV-3 · **Duration:** 2 days to full fix (mitigated in 20 min) · **Area:** Application

## Symptoms
- 5xx spikes on the API roughly every 40 minutes after a release.
- `kubectl get pods` showed restarts climbing; `Last State: Terminated, Reason: OOMKilled, Exit Code: 137`.

## Investigation
- Grafana: `container_memory_working_set_bytes` grew linearly from 180Mi to the 384Mi limit, then the pod was killed — a classic leak "sawtooth".
- Diff between releases: an HTTP client library was upgraded; it created a new connection agent per request without keep-alive reuse.
- Captured a heap snapshot in staging under load (`node --inspect`) → thousands of retained socket objects.

## Mitigation
- Rolled back with `helm rollback api <prev-revision>` — errors stopped immediately.

## Root cause & fix
- Library upgrade changed default agent behavior. Fixed by creating a single shared keep-alive agent at startup.
- Load-tested for 2 hours in staging: memory flat at ~200Mi.

## Prevention
- Added `ContainerOOMKilled` alert.
- Added a 30-minute soak test in staging to the pipeline before production promotion.
- Kept memory limit = 2× steady-state working set; CPU limits removed to avoid throttling.
