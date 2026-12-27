#!/usr/bin/env bash
# Make the signing key for the YourFlix APT repository and store it as the
# APT_SIGNING_KEY secret on GitHub. Run it once; keep using the same key, because
# every installed copy of YourFlix trusts only that one.
#
#   scripts/apt-signing-key.sh            make the key and set the secret
#   scripts/apt-signing-key.sh --backup DIR   also keep a copy of the private key in DIR
#
# The key is made in a temporary GnuPG home and deleted afterwards. Without
# --backup, the only copy is the GitHub secret. That's enough to keep signing,
# but if the secret is ever deleted you'll need a new key, and users will have
# to install the new public key. A backup on an encrypted drive or in a password
# manager avoids that.
set -euo pipefail

REPO=${YOURFLIX_REPO:-itsfoss/yourflix}
BACKUP=""
if [[ "${1:-}" == "--backup" ]]; then
  BACKUP=${2:?--backup needs a directory}
  [[ -d "$BACKUP" ]] || { echo "$BACKUP is not a directory" >&2; exit 1; }
fi

command -v gpg >/dev/null || { echo "gpg is needed" >&2; exit 1; }
command -v gh >/dev/null || { echo "The GitHub CLI (gh) is needed" >&2; exit 1; }

if gh secret list --repo "$REPO" | grep -q '^APT_SIGNING_KEY\b'; then
  echo "APT_SIGNING_KEY already exists on $REPO. Replacing it would break updates for" >&2
  echo "everyone who trusts the current key. Delete the secret first if you really mean it." >&2
  exit 1
fi

export GNUPGHOME
GNUPGHOME=$(mktemp -d)
trap 'gpgconf --kill all 2>/dev/null || true; rm -rf "$GNUPGHOME"' EXIT

# Ed25519, signing only, no expiry and no passphrase: CI has to use it unattended.
gpg --batch --passphrase '' --quick-generate-key "YourFlix APT repository" ed25519 sign 0 2>/dev/null
FPR=$(gpg --list-secret-keys --with-colons | awk -F: '/^fpr/{print $10; exit}')

gpg --batch --armor --export-secret-keys "$FPR" | gh secret set APT_SIGNING_KEY --repo "$REPO"

if [[ -n "$BACKUP" ]]; then
  umask 077
  gpg --batch --armor --export-secret-keys "$FPR" > "$BACKUP/yourflix-apt-signing-key.asc"
  echo "Private key backup: $BACKUP/yourflix-apt-signing-key.asc (keep it safe and offline)"
fi

echo "Created the signing key and stored it as APT_SIGNING_KEY on $REPO."
echo "Fingerprint: $FPR"
