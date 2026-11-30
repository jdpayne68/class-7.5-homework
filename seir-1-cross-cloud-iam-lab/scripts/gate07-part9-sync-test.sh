#!/usr/bin/env bash
# Gate 07 Part 9 — prove ENTRA CHANGE -> AWS CHANGE.
#   bash gate07-part9-sync-test.sh remove   # Step 33: remove Chewbacca from Entra Operators
#   bash gate07-part9-sync-test.sh check    # after Provision on demand: is he in AWS Operators?
#   bash gate07-part9-sync-test.sh restore  # Step 35: put Chewbacca back in Entra Operators
set -euo pipefail
cd "$(dirname "$0")"
source lab-vars.env
GROUP_OPERATORS="AWS_Balerica_Operators"

entra_check() {
  printf "Entra  Operators member? %s\n" \
    "$(az ad group member check --group "$GROUP_OPERATORS" --member-id "$ENTRA_CHEWIE_ID" --query value -o tsv)"
}
aws_check() {
  printf "AWS    Operators member? %s\n" \
    "$(aws identitystore is-member-in-groups --identity-store-id "$IDENTITY_STORE_ID" --region "$SSO_REGION" \
        --member-id "{\"UserId\":\"$TEST_USER_ID\"}" --group-ids "$AWS_OPERATORS_GROUP_ID" \
        --query "Results[0].MembershipExists" --output text)"
}

case "${1:-check}" in
  remove)  echo "== Step 33 — remove Chewbacca from Entra Operators"
           az ad group member remove --group "$GROUP_OPERATORS" --member-id "$ENTRA_CHEWIE_ID"
           entra_check; aws_check ;;
  restore) echo "== Step 35 — restore Chewbacca to Entra Operators"
           az ad group member add --group "$GROUP_OPERATORS" --member-id "$ENTRA_CHEWIE_ID"
           entra_check; aws_check ;;
  check)   echo "== $(date '+%H:%M:%S') — membership state"
           entra_check; aws_check ;;
  *)       echo "usage: $0 remove|check|restore"; exit 1 ;;
esac
