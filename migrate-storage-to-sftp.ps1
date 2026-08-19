<#
Cloud KMG — migrate Storage Box External Storage from Local+davfs2 to native SFTP.

What this does:
  - Creates a NEW External Storage mount in Nextcloud ("Kaiser Media Group (SFTP)")
    backed by SFTP, pointed at the same Storage Box, same root folder.
  - Does NOT touch or remove the existing Local+davfs2 mount (mount_id 3) — that
    stays live so nothing breaks while you verify the new one works.
  - Prompts you for the Storage Box password directly in this window (never
    saved to disk).

Run it:
  Right-click this file -> "Run with PowerShell"
  (or open PowerShell and run:  .\migrate-storage-to-sftp.ps1)

You'll see an SSH connection open to the VPS, then a password prompt, then
step-by-step output as it creates and verifies the mount. Takes under a minute.
#>

$remoteScript = @'
set -e
CONTAINER=nextcloud-aio-nextcloud

read -s -p "Storage Box SFTP password (u649189): " SBPASS
echo
echo

echo "Creating SFTP External Storage mount..."
CREATE_OUTPUT=$(docker exec -u www-data "$CONTAINER" php occ files_external:create \
  "Kaiser Media Group (SFTP)" sftp password::password \
  -c host=u649189.your-storagebox.de -c root=/ -c port=23)
echo "$CREATE_OUTPUT"

MOUNT_ID=$(echo "$CREATE_OUTPUT" | grep -oE '[0-9]+' | tail -1)
if [ -z "$MOUNT_ID" ]; then
  echo "Could not determine new mount ID from output above — stopping."
  exit 1
fi
echo "New mount ID: $MOUNT_ID"

echo "Setting credentials..."
docker exec -u www-data "$CONTAINER" php occ files_external:config "$MOUNT_ID" user u649189
docker exec -u www-data "$CONTAINER" php occ files_external:config "$MOUNT_ID" password "$SBPASS"

echo "Making it visible to the admin group..."
docker exec -u www-data "$CONTAINER" php occ files_external:applicable "$MOUNT_ID" --add-group=admin

echo "Verifying mount..."
docker exec -u www-data "$CONTAINER" php occ files_external:verify "$MOUNT_ID"

echo
echo "Current External Storage mounts:"
docker exec -u www-data "$CONTAINER" php occ files_external:list

echo
echo "Done. Mount ID $MOUNT_ID is the new SFTP mount."
echo "Log into https://cloud.kmgtools.us as admin, confirm 'Kaiser Media Group (SFTP)'"
echo "shows the same files as the existing mount, then try a large upload into it."
'@

# Send the script as a base64-encoded argument, write it to a temp file on the
# VPS, then run that FILE as its own command (not through a pipe). If bash reads
# the script itself via a pipe, its stdin is that pipe -- so "read" inside the
# script can't get your keyboard input, it just consumes leftover script text
# instead. Running "bash /tmp/file.sh" as a standalone command leaves stdin
# attached to the real terminal, so the password prompt actually works.
$bytes = [System.Text.Encoding]::UTF8.GetBytes($remoteScript)
$b64 = [Convert]::ToBase64String($bytes)
$remoteCommand = "echo $b64 | base64 -d > /tmp/kmg-sftp-migrate.sh && bash /tmp/kmg-sftp-migrate.sh; rm -f /tmp/kmg-sftp-migrate.sh"

ssh -tt root@178.104.85.162 $remoteCommand
