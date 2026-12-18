#!/bin/bash

set -e

echo "=== SSH security audit ==="

SSH_PORT=$(sudo sshd -T | awk '$1 == "port" {print $2; exit}')
MAX_AUTH_TRIES=$(sudo sshd -T | awk '$1 == "maxauthtries" {print $2; exit}')
UFW_DEFAULT=$(sudo ufw status verbose | awk '/Default:/ {print $2; exit}')

if [ "$SSH_PORT" = "22" ]; then
    echo "FAIL: SSH port must not be 22"
    exit 1
fi

if [ "$MAX_AUTH_TRIES" != "3" ]; then
    echo "FAIL: MaxAuthTries must be 3"
    exit 1
fi

if [ "$UFW_DEFAULT" != "deny" ]; then
    echo "FAIL: UFW incoming default policy must be deny"
    exit 1
fi

echo "PASS: All security checks passed"
exit 0
