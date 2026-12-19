# Server Setup Documentation

## 1. Server Overview

The project uses an Ubuntu Server virtual machine running in UTM on an Apple Silicon Mac.

- Operating system: Ubuntu Server 24.04 LTS
- Architecture: ARM64 (`aarch64`)
- VM hostname: `devops-vm`
- VM IP address: `192.168.64.4`
- SSH port: `22`
- HTTP port: `80`

## 2. Project Location

The Ansible project is located in the `ansible/` directory of the `devops-course-2026` repository.

The project is managed from the macOS host. The Ubuntu VM is the managed node.

## 3. Control Node and Managed Node

**Control node:**
- MacBook Air (Apple Silicon)
- macOS
- Ansible installed through Homebrew
- SSH private key stored locally at `~/.ssh/devops_vm`

**Managed node:**
- Ubuntu Server 24.04 LTS
- Host alias: `devops-vm`
- Address: `192.168.64.4`

## 4. Inventory

The project uses two inventory files:

- `inventory/bootstrap.ini` — initial configuration using the `student` account.
- `inventory/prod.ini` — normal configuration using the dedicated `devops` account.

Production inventory uses SSH key authentication.

## 5. Accounts and Access

**Bootstrap account:**
- Username: `student`
- Used for initial provisioning.

**Production account:**
- Username: `devops`
- Used for regular Ansible deployments.
- SSH public key authentication.
- Passwordless sudo for automation.

SSH password authentication and root login are disabled.

Passwords and private SSH keys are not stored in this documentation.

## 6. Ansible Roles

The main playbook is `ansible/site.yml`.

It applies the following roles:

- `base` — checks the operating system and architecture, installs required packages and Docker Engine.
- `ssh` — creates the automation account, configures SSH access and firewall rules.
- `nginx` — installs Nginx and configures it as a reverse proxy.
- `app` — pulls the application image, starts the Docker container and checks application health.

## 7. Application Deployment

The application image is stored in GitHub Container Registry (GHCR):

`ghcr.io/kadr1a/devops-ci-app`

The deployed image tag is the full Git commit SHA:

`adf6ffa39930172e367f0d7d597b00d23311d8da`

The Docker container is named `devops-ci-app`.

- Container port: `5000`
- Host binding: `127.0.0.1:5000`
- Public HTTP access: port `80` through Nginx
- Health endpoint: `/health`

The application is available at:

`http://192.168.64.4/`

Health check:

`http://192.168.64.4/health`

## 8. Initial Provisioning

Initial provisioning is performed from the `ansible/` directory:

```bash
ansible-playbook -i inventory/bootstrap.ini site.yml --ask-pass --ask-become-pass
```

This command uses the bootstrap account to configure the VM and create the production automation account.

## 9. Regular Deployment

After initial provisioning, deployments use the production inventory configured in `ansible.cfg`:

```bash
ansible-playbook site.yml
```

The playbook configures the server, Nginx and application container.

## 10. Ansible Verification and Audit

A read-only audit is available in `ansible/verify.yml`.

Run it from the `ansible/` directory:

```bash
ansible-playbook verify.yml
```

The audit checks:

- Effective SSH configuration.
- Disabled password authentication and root login.
- Docker container existence and running state.
- Direct application health response.

The audit does not change server configuration. Successful execution should

## 9. Контейнеризация: Docker и Docker Compose

- Docker Engine: 29.10.1 (linux/arm64).
- Docker Compose: v5.8.1.
- Пользователь `devops` входит в группы `sudo` и `docker`.
- Проект приложения на сервере: `/home/devops/app`.
- Переменные окружения хранятся в `/home/devops/app/.env`; права файла — `600`. Секреты в Git не добавляются.
- Docker Compose запускает два сервиса: `app` и `db`.
- Сеть Compose: `app_backend`.
- Именованный том PostgreSQL: `app_db_data`.
- Приложение доступно на сервере только через `127.0.0.1:5000`.
- PostgreSQL использует внутренний порт `5432`, который не опубликован на хост.
- Nginx проксирует HTTPS-запросы `https://devops.local/app/` на `http://127.0.0.1:5000/`.
- Для приложения настроена проверка `/health`; состояние БД проверяется через Docker healthcheck.
