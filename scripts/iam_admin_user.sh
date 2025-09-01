#!/usr/bin/env bash
set -euo pipefail

if [ -f .env ]; then source .env; else echo "[ERR] .env not found. Copy .env.example to .env"; exit 1; fi
: "${IAM_USERNAME:?}"
: "${AWS_REGION:?}"

echo "[!] This demo grants AdministratorAccess. Prefer least-privilege in production."
read -rp "Proceed creating user ${IAM_USERNAME}? (yes/no): " OK
[ "$OK" = "yes" ] || { echo "Aborted."; exit 1; }

echo "[+] Creating IAM user ${IAM_USERNAME}"
aws iam create-user --user-name "$IAM_USERNAME" >/dev/null || echo "[i] user may already exist"

echo "[+] Attaching AdministratorAccess policy"
aws iam attach-user-policy --user-name "$IAM_USERNAME" --policy-arn arn:aws:iam::aws:policy/AdministratorAccess

echo "[+] (Optional) Creating login profile for AWS console"
TMP_PASS="$(openssl rand -base64 12 | tr -d '=+/')"
aws iam create-login-profile --user-name "$IAM_USERNAME" --password "$TMP_PASS" --password-reset-required >/dev/null || echo "[i] login profile may already exist"

if [ "${CREATE_ACCESS_KEY:-false}" = "true" ]; then
  echo "[+] Creating access key (store securely!)"
  aws iam create-access-key --user-name "$IAM_USERNAME" --output json > iam_access_key.json
  echo "[✓] Access key saved to iam_access_key.json"
else
  echo "[i] Skipping access key creation (CREATE_ACCESS_KEY=false)"
fi

echo "[✓] Done. Temporary console password (rotate immediately): $TMP_PASS"
