# Case 05 — GitLab runner disk full stops all pipelines

**Severity:** SEV-2 (internal) · **Duration:** 2 hours · **Area:** CI/CD

## Symptoms
- All pipelines stuck in *pending* or failing with `no space left on device` during `docker build`.

## Investigation
```bash
df -h /var/lib/docker
docker system df
du -sh /var/lib/docker/overlay2 | sort -h
```
- The shared Docker-executor runner had accumulated ~400 GB of dangling images, build cache and stopped containers. Nothing pruned them.

## Resolution
1. Paused the runner in GitLab to stop new jobs.
2. `docker system prune -af --filter "until=24h"` and `docker builder prune -af` → reclaimed 360 GB.
3. Resumed the runner; re-ran failed pipelines.

## Prevention
- Systemd timer running a nightly prune with a 24h filter.
- `node_filesystem` prediction alert (fills within 4h) on runner hosts.
- Migrated heavy builds to the **Kubernetes executor** with ephemeral pods, so build artifacts disappear with the pod.
- Moved GitLab instance backups to object storage with lifecycle rules instead of local disk.
