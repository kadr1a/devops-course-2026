#!/usr/bin/env bash
set -euo pipefail

echo "=== Server security audit ==="

check() {
    if "$@"; then
        echo "PASS: $*"
    else
        echo "FAIL: $*"
        exit 1
    fi
}

echo "--- SSH ---"
check test "$(ssh -G -p 2222 devops@192.168.128.2 | awk '$1=="port"{print $2; exit}')" = "2222"

echo "--- Nginx ---"
check test "$(ssh -p 2222 -i "$HOME/.ssh/devops_vm" devops@192.168.128.2 'systemctl is-active nginx')" = "active"
check ssh -p 2222 -i "$HOME/.ssh/devops_vm" devops@192.168.128.2 'sudo nginx -t'

echo "--- TLS ---"
check ssh -p 2222 -i "$HOME/.ssh/devops_vm" devops@192.168.128.2 'sudo openssl x509 -checkend 2592000 -noout -in /etc/ssl/certs/devops.crt'
check ssh -p 2222 -i "$HOME/.ssh/devops_vm" devops@192.168.128.2 'sudo sh -c '\''test "$(stat -c %a /etc/ssl/private/devops.key)" = 600'\'''

echo "--- Web permissions ---"
check ssh -p 2222 -i "$HOME/.ssh/devops_vm" devops@192.168.128.2 '! find /var/www/devops-site -type f -perm -o+w | grep -q .'

echo "PASS: All security checks passed"
