#!/usr/bin/env bash
# deploy static site to devops-vm
# usage: scripts/deploy.sh [--dry-run]

set -euo pipefail

REMOTE="devops@192.168.128.2"
REMOTE_DIR="/var/www/devops-site/"
SITE_URL="https://devops.local"
CA_CERT="${HOME}/devops.crt"
SSH_KEY="${HOME}/.ssh/devops_vm"

ROOT_DIR="$(git rev-parse --show-toplevel)"
LOCAL_DIR="${ROOT_DIR}/site/"

cd "$ROOT_DIR"

# Проверка аргументов
DRY_RUN=false
if [[ "${1:-}" == "--dry-run" && "$#" -eq 1 ]]; then
    DRY_RUN=true
elif [[ "$#" -ne 0 ]]; then
    echo "Использование: scripts/deploy.sh [--dry-run]" >&2
    exit 1
fi

# Проверка обязательных файлов
if [[ ! -f "${LOCAL_DIR}index.html" ]]; then
    echo "ОШИБКА: site/index.html не найден" >&2
    exit 1
fi

if [[ ! -r "$CA_CERT" ]]; then
    echo "ОШИБКА: сертификат $CA_CERT недоступен" >&2
    exit 1
fi

if [[ ! -r "$SSH_KEY" ]]; then
    echo "ОШИБКА: SSH-ключ $SSH_KEY недоступен" >&2
    exit 1
fi

# Запрещаем деплой при любых незакоммиченных изменениях
if [[ -n "$(git status --porcelain)" ]]; then
    echo "ОШИБКА: рабочая копия Git не чистая. Сначала сделайте commit." >&2
    exit 1
fi

SSH_CMD="ssh -p 2222 -i ${SSH_KEY} -o BatchMode=yes -o ConnectTimeout=5"

RSYNC_ARGS=(-avz -e "$SSH_CMD" --delete \
    --chmod=Du=rwx,Dgo=rx,Fu=rw,Fgo=r)

if [[ "$DRY_RUN" == true ]]; then
    echo "Режим проверки: файлы не будут изменены."
    rsync "${RSYNC_ARGS[@]}" --dry-run "$LOCAL_DIR" "${REMOTE}:${REMOTE_DIR}"
    exit 0
fi

echo "Начинаем деплой..."
rsync "${RSYNC_ARGS[@]}" "$LOCAL_DIR" "${REMOTE}:${REMOTE_DIR}"

echo "Проверяем HTTPS..."
if ! curl -fsS --cacert "$CA_CERT" -o /dev/null "$SITE_URL"; then
    echo "ОШИБКА: сайт не прошёл HTTPS-проверку" >&2
    exit 1
fi

COMMIT="$(git rev-parse --short HEAD)"
echo "Деплой успешно завершён. Commit: $COMMIT"
exit 0
