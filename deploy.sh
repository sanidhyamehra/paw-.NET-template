#!/usr/bin/env bash
# deploy.sh — Build and start the stack on the Vultr server provisioned by OpenTofu.
# Requires: tofu, ssh, rsync (on Linux/macOS/WSL/Git-Bash).
# Usage:  SSH_KEY=~/.ssh/id_rsa bash deploy.sh

set -euo pipefail

BOLD="\033[1m"; GREEN="\033[0;32m"; YELLOW="\033[1;33m"; RED="\033[0;31m"; RESET="\033[0m"

log()  { echo -e "${BOLD}[deploy]${RESET} $*"; }
ok()   { echo -e "${GREEN}[deploy] ✓${RESET} $*"; }
warn() { echo -e "${YELLOW}[deploy] ⚠${RESET} $*"; }
die()  { echo -e "${RED}[deploy] ✗${RESET} $*" >&2; exit 1; }

# ── Resolve SSH key ────────────────────────────────────────────────────────────
SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_rsa}"
[[ -f "$SSH_KEY" ]] || die "SSH private key not found at $SSH_KEY. Set SSH_KEY=/path/to/key"

SSH_OPTS="-i $SSH_KEY -o StrictHostKeyChecking=no -o ConnectTimeout=10"

# ── Read server IP from OpenTofu state ─────────────────────────────────────────
log "Reading server IP from OpenTofu..."
SERVER_IP=$(cd infra && tofu output -raw server_ip 2>/dev/null) \
  || die "Could not read server_ip. Run 'cd infra && tofu apply' first."
[[ -n "$SERVER_IP" ]] || die "server_ip output is empty."
ok "Target server: $SERVER_IP"

# ── Wait for SSH ───────────────────────────────────────────────────────────────
log "Waiting for SSH on $SERVER_IP..."
for i in $(seq 1 30); do
  ssh $SSH_OPTS root@"$SERVER_IP" "echo ready" &>/dev/null && break
  [[ $i -eq 30 ]] && die "Timed out waiting for SSH."
  echo "  Attempt $i/30 — retrying in 10s..."
  sleep 10
done
ok "SSH is up."

# ── Wait for cloud-init to finish ─────────────────────────────────────────────
log "Waiting for cloud-init bootstrap to complete..."
for i in $(seq 1 30); do
  ssh $SSH_OPTS root@"$SERVER_IP" "test -f /var/lib/cloud/instance/deployment-ready" &>/dev/null && break
  [[ $i -eq 30 ]] && die "cloud-init did not finish in time."
  echo "  Still initialising ($i/30)..."
  sleep 15
done
ok "Cloud-init complete."

# ── Sync application files ─────────────────────────────────────────────────────
log "Syncing application files to /app..."
rsync -avz --delete \
  --exclude='.git' \
  --exclude='infra/.terraform' \
  --exclude='infra/*.tfstate*' \
  --exclude='infra/*.tfvars' \
  --exclude='obj' \
  --exclude='bin' \
  --exclude='.vs' \
  --exclude='*.user' \
  --exclude='logs' \
  --exclude='.env*' \
  -e "ssh $SSH_OPTS" \
  ./ root@"$SERVER_IP":/app/
ok "Files synced."

# ── Build and start containers ────────────────────────────────────────────────
log "Building and starting Docker containers..."
ssh $SSH_OPTS root@"$SERVER_IP" bash << 'REMOTE'
  set -e
  cd /app

  # Reload .env.prod into shell so Docker Compose can interpolate variables
  set -a; source /app/.env.prod; set +a

  docker compose -f docker-compose.prod.yml pull --ignore-pull-failures 2>/dev/null || true
  docker compose -f docker-compose.prod.yml up -d --build --remove-orphans

  echo "Waiting for API health check..."
  for i in $(seq 1 24); do
    STATUS=$(curl -sf http://localhost:8080/health 2>/dev/null || echo "")
    if [[ -n "$STATUS" ]]; then
      echo "API is healthy: $STATUS"
      break
    fi
    [[ $i -eq 24 ]] && { echo "WARNING: API health check timed out."; break; }
    echo "  Waiting ($i/24)..."
    sleep 10
  done
REMOTE
ok "Containers are running."

# ── Print summary ──────────────────────────────────────────────────────────────
DOMAIN=$(cd infra && tofu output -raw domain_name 2>/dev/null || echo "")
echo ""
echo -e "${BOLD}═══════════════════════════════════════${RESET}"
echo -e "${GREEN}  Deployment complete!${RESET}"
if [[ -n "$DOMAIN" ]]; then
  echo -e "  API URL   : https://$DOMAIN"
  echo -e "  Health    : https://$DOMAIN/health"
  echo -e ""
  echo -e "${YELLOW}  Run setup-ssl.sh to enable HTTPS.${RESET}"
else
  echo -e "  API URL   : http://$SERVER_IP"
  echo -e "  Health    : http://$SERVER_IP/health"
fi
echo -e "  SSH       : ssh root@$SERVER_IP"
echo -e "${BOLD}═══════════════════════════════════════${RESET}"
