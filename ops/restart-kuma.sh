#!/bin/bash
set -e
cd /opt/kuma && docker compose restart && docker ps --format 'table {{.Names}}\t{{.Status}}'
