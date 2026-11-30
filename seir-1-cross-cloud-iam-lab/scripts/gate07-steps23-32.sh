#!/usr/bin/env bash
# Gate 07 Steps 23–32 — verify the three SCIM groups and Chewbacca's membership from AWS.
set -euo pipefail
cd "$(dirname "$0")"
source lab-vars.env

gid() {
  aws identitystore get-group-id --identity-store-id "$IDENTITY_STORE_ID" --region "$SSO_REGION" \
    --alternate-identifier "{\"UniqueAttribute\":{\"AttributePath\":\"displayName\",\"AttributeValue\":\"$1\"}}" \
    --query GroupId --output text
}

echo "== Step 23 — Identity Store ID"
aws sso-admin list-instances --region "$SSO_REGION" --query "Instances[0].IdentityStoreId" --output text

echo; echo "== Steps 24–26 — AWS group IDs"
AWS_READONLY_GROUP_ID=$(gid AWS_Balerica_ReadOnly);   echo "ReadOnly:  $AWS_READONLY_GROUP_ID"
AWS_OPERATORS_GROUP_ID=$(gid AWS_Balerica_Operators); echo "Operators: $AWS_OPERATORS_GROUP_ID"
AWS_ADMINS_GROUP_ID=$(gid AWS_Balerica_Admins);       echo "Admins:    $AWS_ADMINS_GROUP_ID"

echo; echo "== Step 27 — Describe groups"
for G in "$AWS_READONLY_GROUP_ID" "$AWS_OPERATORS_GROUP_ID" "$AWS_ADMINS_GROUP_ID"; do
  aws identitystore describe-group --identity-store-id "$IDENTITY_STORE_ID" --group-id "$G" --region "$SSO_REGION" \
    --query "{DisplayName:DisplayName,GroupId:GroupId,EntraObjectId:ExternalIds[0].Id}" --output table
done

echo; echo "== Steps 28–29 — Chewbacca in AWS identity store"
AWS_TEST_USER_ID=$(aws identitystore get-user-id --identity-store-id "$IDENTITY_STORE_ID" --region "$SSO_REGION" \
  --alternate-identifier "{\"UniqueAttribute\":{\"AttributePath\":\"userName\",\"AttributeValue\":\"$TEST_UPN\"}}" \
  --query UserId --output text)
aws identitystore describe-user --identity-store-id "$IDENTITY_STORE_ID" --user-id "$AWS_TEST_USER_ID" --region "$SSO_REGION" \
  --query "{UserName:UserName,DisplayName:DisplayName,UserId:UserId}" --output table

echo; echo "== Step 30 — Operators memberships (must contain $AWS_TEST_USER_ID)"
aws identitystore list-group-memberships --identity-store-id "$IDENTITY_STORE_ID" --group-id "$AWS_OPERATORS_GROUP_ID" \
  --region "$SSO_REGION" --query "GroupMemberships[].{MembershipId:MembershipId,UserId:MemberId.UserId}" --output table

echo; echo "== Step 31 — Admins memberships (Chewbacca must NOT appear)"
aws identitystore list-group-memberships --identity-store-id "$IDENTITY_STORE_ID" --group-id "$AWS_ADMINS_GROUP_ID" \
  --region "$SSO_REGION" --query "GroupMemberships[].MemberId.UserId" --output table

echo; echo "== Step 32 — ReadOnly memberships (Chewbacca must NOT appear)"
aws identitystore list-group-memberships --identity-store-id "$IDENTITY_STORE_ID" --group-id "$AWS_READONLY_GROUP_ID" \
  --region "$SSO_REGION" --query "GroupMemberships[].MemberId.UserId" --output table

echo; echo "== Summary"
for pair in "ReadOnly:$AWS_READONLY_GROUP_ID" "Operators:$AWS_OPERATORS_GROUP_ID" "Admins:$AWS_ADMINS_GROUP_ID"; do
  n=${pair%%:*}; g=${pair#*:}
  if aws identitystore is-member-in-groups --identity-store-id "$IDENTITY_STORE_ID" --region "$SSO_REGION" \
       --member-id "{\"UserId\":\"$AWS_TEST_USER_ID\"}" --group-ids "$g" \
       --query "Results[0].MembershipExists" --output text | grep -q True; then
    printf "%-10s YES\n" "$n"
  else
    printf "%-10s NO\n" "$n"
  fi
done
