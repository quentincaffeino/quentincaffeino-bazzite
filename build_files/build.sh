#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

# Replace Tailscale with NetBird
if rpm -q tailscale; then
    dnf5 remove -y tailscale
fi
rm -f /etc/yum.repos.d/tailscale.repo

# The netbird %post scriptlet runs "netbird service install/start", which needs a
# running systemd and fails in the build. Skip it and redo its steps by hand.
dnf5 install -y --setopt=tsflags=noscripts netbird netbird-ui
chmod 0600 /etc/sysconfig/netbird
# Writes /etc/systemd/system/netbird.service, then fails at the systemctl step.
/usr/bin/netbird service install || true
test -f /etc/systemd/system/netbird.service
systemctl enable netbird
