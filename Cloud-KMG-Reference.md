# Cloud KMG — System Reference

## What it is
Self-hosted central storage system, built as a cost-effective alternative to Google Drive.
Nextcloud (free, open-source, self-hosted) running on a Hetzner Cloud VPS, backed by a Hetzner Storage Box for actual file storage. ~$19/month total.

## Access points
- **Web UI (team/admin login):** https://cloud.kmgtools.us
- **AIO management interface (server admin only):** https://cloud.kmgtools.us:8443 — login with the AIO passphrase (saved separately, not in this doc)
- **VPS SSH:** `ssh root@178.104.85.162`
- **Storage Box hostname:** u649189.your-storagebox.de (WebDAV + SFTP, port 23 for SFTP)

## Architecture
- **VPS:** Hetzner Cloud CX-tier server (`kaiser-nextcloud`, 178.104.85.162), runs Nextcloud via Docker (AIO — All-in-One installer)
- **Storage backend:** Hetzner Storage Box (5TB, BX21 tier), mounted into Nextcloud as **External Storage** via WebDAV — this is where actual file data lives, not on the VPS disk
- **HTTPS:** automatic Let's Encrypt cert via Nextcloud AIO's built-in Apache/Caddy proxy
- **DNS:** `cloud.kmgtools.us` → A record → 178.104.85.162 (DNS-only, NOT proxied through Cloudflare — proxying breaks cert issuance and caps uploads at 100MB)

## Current state
- Admin account exists, logged in and working
- File upload + share link creation tested and confirmed working
- Optional containers running: Nextcloud Talk, Imaginary, Whiteboard (installed by default, not yet trimmed — low priority cleanup)
- No team/client accounts created yet — currently single-admin use only
- SFTP External Storage mount ("Kaiser Media Group (SFTP)", mount_id 4) created 2026-08-13 as a planned replacement for the original Local+davfs2 mount — as of 2026-08-19 it is NOT yet usable: `occ files_external:verify` and a raw SFTP login both succeed, but every directory listing (browser PROPFIND and `occ files:scan`) fails instantly with `StorageNotAvailableException` / "Storage is temporarily not available". Root cause still unresolved — confirmed NOT a DB availability-cache issue (`oc_storages.available=1`) and NOT a scan timeout (fails in 00:00:00). Next diagnostic step in progress: enabling debug logging to capture the real underlying error instead of the generic wrapper message. Old Local+davfs2 mount (mount_id 3) is still live and still the one actually in use.

## Deployment (this repo)
Nextcloud AIO is not docker-compose based — a single mastercontainer
(`nextcloud-aio-mastercontainer`) talks to the host's Docker socket and spins
up all the other AIO containers itself. There's no application code to edit
here; this repo exists purely as a git-backed record of the deployment and
maintenance scripts, so nothing lives only in chat history or a single local
folder.

- `start-aio.sh` — the exact command that created the running mastercontainer, for disaster recovery if the VPS is ever rebuilt
- `migrate-storage-to-sftp.ps1` — one-off script that created the SFTP External Storage mount (see "Current state" above — the mount it created is not yet working)

## For Studio integration (the "fun part")
Two Nextcloud APIs are what Studio needs to talk to:

1. **WebDAV** — for uploading files programmatically.
   Endpoint: `https://cloud.kmgtools.us/remote.php/dav/files/<username>/<path>`
   Auth: username + app password (generate a dedicated one for Studio, not your personal login — Settings → Security → Devices & sessions → Create new app password)

2. **OCS Share API** — for generating share links on demand (the links Studio would need to pull from/push to for the caption-burning, description-writing, scheduling workflow).
   Endpoint: `https://cloud.kmgtools.us/ocs/v2.php/apps/files_sharing/api/v1/shares`
   Docs: https://docs.nextcloud.com/server/latest/developer_manual/client_apis/OCS/ocs-share-api.html

## Recommended next steps for the Studio build
- Create a dedicated Nextcloud **app password** for Studio to use (not your admin login) — revocable independently if needed
- Decide folder structure (e.g., `/incoming`, `/captioned`, `/scheduled`) so Studio knows where to read/write at each stage of the pipeline
- Confirm whether Studio calls Nextcloud's API directly, or whether this needs a lightweight middle script/webhook — once that middleware exists, it's a real app and should follow the standard KMG dev workflow (local test → GitHub → pull on Hetzner → restart), unlike this repo

## Costs
- VPS: ~$7/month
- Storage Box (5TB): ~$12/month
- **Total: ~$19/month**, scales up only if you outgrow the 5TB tier (next: 10TB ~$23/mo)

## Outstanding housekeeping
- Storage Box password has been reset multiple times during setup and pasted in chat — confirm the current password in use is not one that was ever exposed in a chat log
- Postgres DB password (`POSTGRES_PASSWORD` for `nextcloud-aio-database`) was pasted in a chat log on 2026-08-13/14 while debugging the SFTP mount — treat as exposed, rotate if practical
- Consider adding a second Storage Box (different Hetzner region) for geographic redundancy — not yet done, was deferred
