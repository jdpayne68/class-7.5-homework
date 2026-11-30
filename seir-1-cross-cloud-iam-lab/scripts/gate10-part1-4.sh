#!/usr/bin/env bash
# Gate 10 Parts 1–2 (identity chain) + Part 4 prep (balerica-operator SSO profile).
set -euo pipefail
cd "$(dirname "$0")"
source lab-vars.env

SSO_REGION="us-east-1"
GROUP_OPERATORS="AWS_Balerica_Operators"

echo "== Part 1 — Entra: Chewbacca in $GROUP_OPERATORS? (Screenshot 1)"
ENTRA_USER_ID=$(az ad user show --id "$TEST_UPN" --query id --output tsv)
echo "Entra user: $TEST_UPN  ($ENTRA_USER_ID)"
az ad group member check --group "$GROUP_OPERATORS" --member-id "$ENTRA_USER_ID" --output table

echo; echo "== Part 2 — AWS Identity Store"
IDENTITY_STORE_ID=$(aws sso-admin list-instances --region "$SSO_REGION" --query "Instances[0].IdentityStoreId" --output text)
AWS_TEST_USER_ID=$(aws identitystore get-user-id --identity-store-id "$IDENTITY_STORE_ID" --region "$SSO_REGION" \
  --alternate-identifier "{\"UniqueAttribute\":{\"AttributePath\":\"userName\",\"AttributeValue\":\"$TEST_UPN\"}}" \
  --query UserId --output text)
AWS_OPERATORS_GROUP_ID=$(aws identitystore get-group-id --identity-store-id "$IDENTITY_STORE_ID" --region "$SSO_REGION" \
  --alternate-identifier '{"UniqueAttribute":{"AttributePath":"displayName","AttributeValue":"AWS_Balerica_Operators"}}' \
  --query GroupId --output text)
echo "AWS user ID:            $AWS_TEST_USER_ID"
echo "AWS Operators group ID: $AWS_OPERATORS_GROUP_ID"
echo "-- Operators members (must include $AWS_TEST_USER_ID)"
aws identitystore list-group-memberships --identity-store-id "$IDENTITY_STORE_ID" --group-id "$AWS_OPERATORS_GROUP_ID" \
  --region "$SSO_REGION" --query "GroupMemberships[].MemberId.UserId" --output table

echo; echo "== Part 4 — Create AWS CLI profile 'balerica-operator' (IAM Identity Center, no static keys)"
CFG="$HOME/.aws/config"
if grep -q '^\[profile balerica-operator\]' "$CFG" 2>/dev/null; then
  echo "Profile already exists — leaving it alone"
else
  cp "$CFG" "$CFG.bak-gate10"
  cat >> "$CFG" <<EOF

[profile balerica-operator]
sso_session = balerica
sso_account_id = 390402551087
sso_role_name = BalericaBank-Operator
region = us-east-1
output = json

[sso-session balerica]
sso_start_url = $PORTAL_URL
sso_region = us-east-1
sso_registration_scopes = sso:account:access
EOF
  echo "Added (backup at ~/.aws/config.bak-gate10)"
fi
echo "-- profile as configured:"
aws configure list --profile balerica-operator
