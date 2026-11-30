#!/usr/bin/env bash
# Gate 12 Parts 1–4 — ACCESS ON baseline, then remove Chewbacca from Entra Operators (the ONLY change in Gate 12).
set -uo pipefail
cd "$(dirname "$0")"
source lab-vars.env

GROUP_OPERATORS="AWS_Balerica_Operators"
SSO_REGION="us-east-1"
OPERATOR_PROFILE="balerica-operator"

echo "== Step 2 — Entra membership (ACCESS ON source state)"
ENTRA_USER_ID=$(az ad user show --id "$TEST_UPN" --query id --output tsv)
echo "Entra object ID: $ENTRA_USER_ID"
echo "Entra Operators member? $(az ad group member check --group "$GROUP_OPERATORS" --member-id "$ENTRA_USER_ID" --query value -o tsv)"

echo; echo "== Steps 3–5 — Identity Center IDs"
INSTANCE_ARN=$(aws sso-admin list-instances --region "$SSO_REGION" --query "Instances[0].InstanceArn" --output text)
IDENTITY_STORE_ID=$(aws sso-admin list-instances --region "$SSO_REGION" --query "Instances[0].IdentityStoreId" --output text)
AWS_TEST_USER_ID=$(aws identitystore get-user-id --identity-store-id "$IDENTITY_STORE_ID" --region "$SSO_REGION" \
  --alternate-identifier "{\"UniqueAttribute\":{\"AttributePath\":\"userName\",\"AttributeValue\":\"$TEST_UPN\"}}" --query UserId --output text)
AWS_OPERATORS_GROUP_ID=$(aws identitystore get-group-id --identity-store-id "$IDENTITY_STORE_ID" --region "$SSO_REGION" \
  --alternate-identifier '{"UniqueAttribute":{"AttributePath":"displayName","AttributeValue":"AWS_Balerica_Operators"}}' --query GroupId --output text)
echo "INSTANCE_ARN=$INSTANCE_ARN"; echo "IDENTITY_STORE_ID=$IDENTITY_STORE_ID"
echo "AWS_TEST_USER_ID=$AWS_TEST_USER_ID"; echo "AWS_OPERATORS_GROUP_ID=$AWS_OPERATORS_GROUP_ID"

echo; echo "== Step 6 — AWS membership BEFORE (expect one object)"
aws identitystore list-group-memberships --identity-store-id "$IDENTITY_STORE_ID" --group-id "$AWS_OPERATORS_GROUP_ID" --region "$SSO_REGION" \
  --query "GroupMemberships[?MemberId.UserId=='${AWS_TEST_USER_ID}'].{MembershipId:MembershipId,UserId:MemberId.UserId}" --output json

echo; echo "== Steps 7–8 — Permission set + GROUP account assignment"
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
aws sso-admin describe-permission-set --instance-arn "$INSTANCE_ARN" --permission-set-arn "$PERMISSION_SET_ARN" --region "$SSO_REGION" \
  --query "PermissionSet.{Name:Name,SessionDuration:SessionDuration}" --output table
aws sso-admin list-account-assignments --instance-arn "$INSTANCE_ARN" --account-id "$AWS_ACCOUNT_ID" --permission-set-arn "$PERMISSION_SET_ARN" \
  --region "$SSO_REGION" --query "AccountAssignments[].{PrincipalType:PrincipalType,PrincipalId:PrincipalId}" --output table

echo; echo "== Step 9 — NO direct USER assignment for Chewbacca (expect [])"
aws sso-admin list-account-assignments --instance-arn "$INSTANCE_ARN" --account-id "$AWS_ACCOUNT_ID" --permission-set-arn "$PERMISSION_SET_ARN" \
  --region "$SSO_REGION" --query "AccountAssignments[?PrincipalType=='USER' && PrincipalId=='${AWS_TEST_USER_ID}']" --output json

echo; echo "== Part 3 — Fresh ACCESS ON proof (Operator profile) — Screenshot 1/2"
aws sts get-caller-identity --profile "$OPERATOR_PROFILE" --query Arn --output text \
  || echo "(Operator session expired — run: aws sso login --profile $OPERATOR_PROFILE --use-device-code, then re-run this script)"

echo
read -r -p "Part 4 will REMOVE Chewbacca from Entra $GROUP_OPERATORS (the Gate 12 change). Press Enter to continue, Ctrl-C to abort... "

echo; echo "== Part 4 — Remove Chewbacca from Entra $GROUP_OPERATORS  @ $(date '+%Y-%m-%d %H:%M:%S %Z')"
az ad group member remove --group "$GROUP_OPERATORS" --member-id "$ENTRA_USER_ID" && echo "removed"

echo; echo "== Step 10 — Entra membership now (expect false) — Screenshot 3"
echo "Entra Operators member? $(az ad group member check --group "$GROUP_OPERATORS" --member-id "$ENTRA_USER_ID" --query value -o tsv)"
echo "AWS still shows (SCIM has not synced yet — expected):"
aws identitystore is-member-in-groups --identity-store-id "$IDENTITY_STORE_ID" --region "$SSO_REGION" \
  --member-id "{\"UserId\":\"$AWS_TEST_USER_ID\"}" --group-ids "$AWS_OPERATORS_GROUP_ID" --query "Results[0].MembershipExists" --output text
