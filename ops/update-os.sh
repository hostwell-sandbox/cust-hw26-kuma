#!/bin/bash
# Apply OS updates now (the platform also patches on its own schedule). Reboots only if required.
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get -y -q -o Dpkg::Options::=--force-confold upgrade
if [ -f /var/run/reboot-required ]; then echo "REBOOT REQUIRED - use the 'restart-vm' action"; else echo "No reboot needed"; fi
