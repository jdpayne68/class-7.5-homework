#!/usr/bin/env bash
# Gate 12 Parts 6, 7, 11, 12, 13 — after SCIM sync. ADMIN profile = independent verification only.
set -uo pipefail
cd "$(dirname "$0")"
source lab-vars.env
SSO_REGION="us-east-1"; AWS_REGION="us-east-1"
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

echo "== $(date '+%H:%M:%S') Entra Operators member? $(az ad group member check --group AWS_Balerica_Operators --member-id "$ENTRA_CHEWIE_ID" --query value -o tsv)   (expect false)"

echo; echo "== Part 6 — AWS Operators membership for Chewbacca (expect []) — Screenshot 5"
aws identitystore list-group-memberships --identity-store-id "$IDENTITY_STORE_ID" --group-id "$AWS_OPERATORS_GROUP_ID" --region "$SSO_REGION" \
  --query "GroupMemberships[?MemberId.UserId=='${TEST_USER_ID}'].{MembershipId:MembershipId,UserId:MemberId.UserId}" --output json

echo; echo "== User object may still exist (that is fine — Gate 12 is membership revocation, not deletion)"
aws identitystore describe-user --identity-store-id "$IDENTITY_STORE_ID" --user-id "$TEST_USER_ID" --region "$SSO_REGION" \
  --query "{UserName:UserName,DisplayName:DisplayName,UserId:UserId}" --output table

echo; echo "== Step 11 — Operators group STILL exists — Screenshot 6"
aws identitystore describe-group --identity-store-id "$IDENTITY_STORE_ID" --group-id "$AWS_OPERATORS_GROUP_ID" --region "$SSO_REGION" \
  --query "{DisplayName:DisplayName,GroupId:GroupId}" --output table

echo; echo "== Step 12 — Permission set STILL exists — Screenshot 7"
aws sso-admin describe-permission-set --instance-arn "$INSTANCE_ARN" --permission-set-arn "$PERMISSION_SET_ARN" --region "$SSO_REGION" \
  --query "PermissionSet.{Name:Name,SessionDuration:SessionDuration,PermissionSetArn:PermissionSetArn}" --output table

echo; echo "== Step 13 — GROUP account assignment STILL exists — Screenshot 8"
aws sso-admin list-account-assignments --instance-arn "$INSTANCE_ARN" --account-id "$AWS_ACCOUNT_ID" --permission-set-arn "$PERMISSION_SET_ARN" \
  --region "$SSO_REGION" --query "AccountAssignments[?PrincipalType=='GROUP' && PrincipalId=='${AWS_OPERATORS_GROUP_ID}']" --output table

echo; echo "== Part 11 — BALBANK-APP01 unchanged — Screenshot 11"
aws ec2 describe-instances --instance-ids "$INSTANCE_ID" --region "$AWS_REGION" \
  --query "Reservations[0].Instances[0].{InstanceId:InstanceId,State:State.Name,Project:Tags[?Key=='Project']|[0].Value,Environment:Tags[?Key=='Environment']|[0].Value,Application:Tags[?Key=='Application']|[0].Value}" \
  --output table

echo; echo "== Part 12 — Windows domain health via SSM Run Command — Screenshot 12"
CMD_ID=$(aws ssm send-command --region "$AWS_REGION" --instance-ids "$INSTANCE_ID" --document-name AWS-RunPowerShellScript \
  --comment "SEIR Gate 12 Part 12 domain health" \
  --parameters 'commands=["Get-CimInstance Win32_ComputerSystem | Select-Object Name,Domain,PartOfDomain | Format-List","\"Test-ComputerSecureChannel: $(Test-ComputerSecureChannel)\""]' \
  --query "Command.CommandId" --output text)
for i in $(seq 1 30); do
  ST=$(aws ssm get-command-invocation --region "$AWS_REGION" --command-id "$CMD_ID" --instance-id "$INSTANCE_ID" --query Status --output text 2>/dev/null)
  case "$ST" in Success|Failed|Cancelled|TimedOut) break;; esac; sleep 3
done
echo "Status: $ST"
aws ssm get-command-invocation --region "$AWS_REGION" --command-id "$CMD_ID" --instance-id "$INSTANCE_ID" --query StandardOutputContent --output text

echo; echo "== Part 13 — EC2 workload role untouched (machine identity, separate from Chewbacca)"
aws iam get-role --role-name BalericaLegacyBankEC2Role --query "Role.{RoleName:RoleName,Arn:Arn}" --output table
aws ec2 describe-instances --instance-ids "$INSTANCE_ID" --region "$AWS_REGION" \
  --query "Reservations[0].Instances[0].IamInstanceProfile.Arn" --output text
