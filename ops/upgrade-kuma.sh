#!/bin/bash
# Pull newer images for the pinned major versions (kuma:2, caddy:2) and recreate containers.
set -e
cd /opt/kuma
docker compose pull
docker compose up -d
docker image prune -f
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'
