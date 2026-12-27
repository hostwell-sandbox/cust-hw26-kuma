#!/bin/bash
# Read-only health report (runs ON the VM via Run Command).
/usr/local/bin/kuma-status
echo "== cloud-init"; cloud-init status || true
echo "== last kuma log lines"; docker logs --tail 5 kuma 2>&1 || true
