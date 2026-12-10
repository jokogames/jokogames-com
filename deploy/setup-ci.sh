#!/usr/bin/env bash
# One-time setup, run by hand from Git Bash: gives the CI of jokogames/jokogames-com a deploy key of
# its own and its secrets. Needs gh (logged in) and SSH access to root@jokogames.com with your usual key.
#
#   bash deploy/setup-ci.sh
#
# Asks for the Scaleway Transactional Email credentials: SMTP user = the Scaleway project ID,
# SMTP password = the secret key of an IAM API key allowed to send e-mails. Leave them empty to
# set them later by running the script again.
set -euo pipefail

REPO=jokogames/jokogames-com
HOST=jokogames.com
KEY="$HOME/.ssh/jokogames-com-ci"

if [ ! -f "$KEY" ]; then
    echo "==> making the deploy key $KEY"
    ssh-keygen -q -t ed25519 -N "" -C "jokogames-com-ci" -f "$KEY"
fi
pub=$(cat "$KEY.pub")
echo "==> allowing it on root@$HOST"
# /root/.ssh/instance_keys is the file Scaleway's scw-fetch-ssh-keys merges back
# into authorized_keys when it regenerates it (at boot): keys only in
# authorized_keys get dropped then.
ssh "root@$HOST" "install -d -m 700 /root/.ssh \
    && touch /root/.ssh/authorized_keys /root/.ssh/instance_keys \
    && (grep -qxF '$pub' /root/.ssh/instance_keys || echo '$pub' >> /root/.ssh/instance_keys) \
    && (grep -qxF '$pub' /root/.ssh/authorized_keys || echo '$pub' >> /root/.ssh/authorized_keys)"

echo "==> GitHub secrets of $REPO"
gh secret set DEPLOY_HOST --repo "$REPO" --body "$HOST"
gh secret set DEPLOY_USER --repo "$REPO" --body root
gh secret set DEPLOY_SSH_KEY --repo "$REPO" < "$KEY"

read -r -p "Scaleway project ID (SMTP user, empty = later): " smtp_user
if [ -n "$smtp_user" ]; then
    read -r -s -p "Scaleway API secret key (SMTP password, hidden): " smtp_password
    echo
    gh secret set SMTP_USERNAME --repo "$REPO" --body "$smtp_user"
    printf '%s' "$smtp_password" | gh secret set SMTP_PASSWORD --repo "$REPO"
fi
echo "==> done: the next v* tag deploys"
