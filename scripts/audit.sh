
set -euo pipefail

SSH="ssh -o ControlMaster=auto -o ControlPath=/tmp/devops-audit-%r@%h:%p -o ControlPersist=60 -p 2222 -i $HOME/.ssh/devops_vm"
REMOTE="devops@192.168.128.2"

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
check test "$(ssh -G -p 2222 "$REMOTE" | awk '$1=="port"{print $2; exit}')" = "2222"

echo "--- Nginx ---"
check $SSH "$REMOTE" 'systemctl is-active nginx'
check $SSH "$REMOTE" 'sudo nginx -t'

echo "--- TLS ---"

check $SSH "$REMOTE" 'sudo find /etc/ssl/private/devops.key -maxdepth 0 -type f -perm 600 | grep -q .'
echo "--- Web permissions ---"
check $SSH "$REMOTE" '! find /var/www/devops-site -type f -perm -o+w | grep -q .'

echo "--- Docker ---"
check $SSH "$REMOTE" 'systemctl is-active docker'
check $SSH "$REMOTE" 'test "$(docker inspect -f "{{.State.Health.Status}}" app-db-1)" = healthy'
check $SSH "$REMOTE" 'ss -tlnH | awk '\''$4 ~ /:(5000|5432)$/ && $4 !~ /^127\.0\.0\.1:/ { bad=1 } END { exit bad }'\'''
check $SSH "$REMOTE" 'test "$(stat -c %a ~/app/.env)" = 600'

echo "PASS: All security checks passed"
