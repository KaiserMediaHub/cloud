# cloud — Cloud KMG ops backup

Git-backed backup of the Cloud KMG (Nextcloud) deployment scripts and reference
docs. See [`Cloud-KMG-Reference.md`](Cloud-KMG-Reference.md) for the full system
writeup.

This repo does **not** follow the standard KMG dev workflow (local test →
push → pull → restart) — there's no application code here to run locally.
Nextcloud AIO is a self-managed Docker appliance, not custom code; see the
"Deployment" section of the reference doc for why. This repo exists purely so
the deployment/maintenance scripts and docs have real version history instead
of living only in chat and a single local folder.

## Contents
- `start-aio.sh` — the mastercontainer's original startup command, for disaster recovery
- `migrate-storage-to-sftp.ps1` — script that created the SFTP External Storage mount (still being debugged as of 2026-08-19)
- `Cloud-KMG-Reference.md` — full system reference

## Keeping this in sync
Whenever a script here changes on your machine, or a new one gets written,
push it:

```
cd "C:\Users\bengt\Documents\Claude\Projects\Kaiser Content System\cloud"
git add .
git commit -m "Description of what changed"
git push origin main
```

There's no server-side pull step — nothing here runs on the VPS.
