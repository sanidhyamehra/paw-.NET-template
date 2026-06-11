#!/usr/bin/env bash
# setup-ssl.sh — Obtain a Let's Encrypt certificate and enable HTTPS via certbot --nginx.
# Run this AFTER deploy.sh once DNS has propagated (usually 5-15 minutes after tofu apply).

set -euo pipefail

BOLD="\033[1m"; GREEN="\033[0;32m"; YELLOW="\033[1;33m"; RED="\033[0;31m"; RESET="\033[0m"

log()  { echo -e "${BOLD}[ssl]${RESET} $*"; }
ok()   { echo -e "${GREEN}[ssl] ✓${RESET} $*"; }
die()  { echo -e "${RED}[ssl] ✗${RESET} $*" >&2; exit 1; }

SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_rsa}"
[[ -f "$SSH_KEY" ]] || die "SSH private key not found at $SSH_KEY"
SSH_OPTS="-i $SSH_KEY -o StrictHostKeyChecking=no -o ConnectTimeout=10"

# ── Read OpenTofu outputs ──────────────────────────────────────────────────────
SERVER_IP=$(cd infra && tofu output -raw server_ip 2>/dev/null) \
  || die "Run 'cd infra && tofu apply' first."
DOMAIN=$(cd infra && tofu output -raw domain_name 2>/dev/null) \
  || die "domain_name output is empty."
[[ -n "$DOMAIN" ]] || die "No domain configured. Set domain_name in terraform.tfvars and re-run tofu apply."

log "Setting up HTTPS for $DOMAIN on $SERVER_IP"

# ── DNS propagation check ─────────────────────────────────────────────────────
RESOLVED_IP=$(dig +short "$DOMAIN" 2>/dev/null | tail -1 || true)
if [[ "$RESOLVED_IP" != "$SERVER_IP" ]]; then
  echo -e "${YELLOW}WARNING: $DOMAIN resolves to '${RESOLVED_IP:-<nothing>}', expected $SERVER_IP.${RESET}"
  echo         "         DNS may not have propagated yet. Let's Encrypt will fail if the domain"
  echo         "         doesn't resolve to this server."
  read -rp "Continue anyway? [y/N] " CONFIRM
  [[ "${CONFIRM,,}" == "y" ]] || exit 0
fi

# ── Prompt for email ───────────────────────────────────────────────────────────
read -rp "Enter your email for Let's Encrypt notifications: " EMAIL
[[ -n "$EMAIL" ]] || die "Email is required."

# ── Run certbot on the server (using the --nginx plugin) ─────────────────────
log "Running certbot on the server (this takes ~30 seconds)..."

# Certbot --nginx automatically updates the Nginx site config for SSL.
ssh $SSH_OPTS root@"$SERVER_IP" \
  "certbot --nginx \
     --non-interactive \
     --agree-tos \
     --email '$EMAIL' \
     -d '$DOMAIN' \
     -d 'www.$DOMAIN' 2>/dev/null \
   || certbot --nginx \
     --non-interactive \
     --agree-tos \
     --email '$EMAIL' \
     -d '$DOMAIN'; \
   nginx -t && systemctl reload nginx; \
   systemctl enable --now certbot.timer; \
   echo 'Done.'"

ok "HTTPS is live at https://$DOMAIN"
ok "Certificate auto-renews every 60 days via systemd timer."
