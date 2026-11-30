#!/usr/bin/env bash
# Gate 07 Steps 1–12 — create Balerica Entra groups, put Chewbacca (direct) in Operators only.
set -euo pipefail
cd "$(dirname "$0")"
source lab-vars.env

GROUP_READONLY="AWS_Balerica_ReadOnly"
GROUP_OPERATORS="AWS_Balerica_Operators"
GROUP_ADMINS="AWS_Balerica_Admins"

echo "== Step 1 — Entra tenant context"
az account show --query "{TenantId:tenantId,User:user.name}" -o table

echo; echo "== Step 3 — Test user"
az ad user show --id "$TEST_UPN" --query "{DisplayName:displayName,UPN:userPrincipalName,ObjectId:id}" -o table
ENTRA_CHEWIE_ID=$(az ad user show --id "$TEST_UPN" --query id -o tsv)

echo; echo "== Step 4 — Existing AWS_Balerica_* groups (expect none)"
az ad group list --query "[?starts_with(displayName,'AWS_Balerica_')].{Name:displayName,ObjectId:id}" -o table

echo; echo "== Steps 5–7 — Create groups (skip if already present)"
for G in "$GROUP_READONLY" "$GROUP_OPERATORS" "$GROUP_ADMINS"; do
  if [ -n "$(az ad group list --display-name "$G" --query '[0].id' -o tsv)" ]; then
    echo "$G already exists — not creating a duplicate"
  else
    az ad group create --display-name "$G" --mail-nickname "$G" --query "{Name:displayName,ObjectId:id}" -o table
  fi
done

echo; echo "== Step 8 — Verify all three"
az ad group list --query "[?starts_with(displayName,'AWS_Balerica_')].{Name:displayName,ObjectId:id}" -o table

echo; echo "== Step 10 — Add Chewbacca to Operators (direct)"
if [ "$(az ad group member check --group "$GROUP_OPERATORS" --member-id "$ENTRA_CHEWIE_ID" --query value -o tsv)" = "true" ]; then
  echo "Already a member"
else
  az ad group member add --group "$GROUP_OPERATORS" --member-id "$ENTRA_CHEWIE_ID"
fi

echo; echo "== Step 11 — Operators membership"
az ad group member list --group "$GROUP_OPERATORS" --query "[].{DisplayName:displayName,UPN:userPrincipalName,ObjectId:id}" -o table

echo; echo "== Step 12 — Membership checks (expect Admins=false, ReadOnly=false, Operators=true)"
for G in "$GROUP_ADMINS" "$GROUP_READONLY" "$GROUP_OPERATORS"; do
  printf "%-24s %s\n" "$G" "$(az ad group member check --group "$G" --member-id "$ENTRA_CHEWIE_ID" --query value -o tsv)"
done
