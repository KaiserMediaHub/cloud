#!/bin/bash
# Cloud KMG — Nextcloud AIO mastercontainer startup command.
#
# This is NOT run automatically by anything — it's a backup record of the exact
# command that originally created the running "nextcloud-aio-mastercontainer"
# container on the Hetzner VPS (178.104.85.162), reconstructed from
# `docker inspect nextcloud-aio-mastercontainer` on 2026-08-19.
#
# Nextcloud AIO is NOT docker-compose based — this single mastercontainer talks
# to the host's Docker socket and spins up all the other AIO containers
# (apache, nextcloud, database, redis, imaginary, talk, whiteboard,
# notify-push) itself. There is nothing else to version-control for the
# container topology; AIO manages that internally.
#
# If the VPS is ever rebuilt from scratch, this is the command to re-run to
# get back to a working mastercontainer. After that, you go through AIO's own
# setup wizard at https://<server-ip>:8443 to reconnect it to the existing
# Storage Box mount and restore from backup (see Cloud-KMG-Reference.md).
#
# Do NOT run this on the live server while the existing mastercontainer is
# running — it will conflict (same container name, same ports).

docker run \
  -d \
  --name nextcloud-aio-mastercontainer \
  --restart always \
  -p 80:80 \
  -p 8080:8080 \
  -p 8443:8443 \
  -v nextcloud_aio_mastercontainer:/mnt/docker-aio-config \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  -v /mnt/storagebox:/mnt/storagebox \
  -e NEXTCLOUD_MOUNT="/mnt/storagebox/" \
  nextcloud/all-in-one:latest
