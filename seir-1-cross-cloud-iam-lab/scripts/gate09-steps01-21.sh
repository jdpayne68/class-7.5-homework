#!/usr/bin/env bash
# Gate 09 Steps 1–21 + Part 5 — BalericaBank-Operator permission set (CLI path, Part 3), assign Operators group.
set -euo pipefail
cd "$(dirname "$0")"

AWS_REGION="us-east-1"
SSO_REGION="us-east-1"
PERMISSION_SET_NAME="BalericaBank-Operator"
OPERATOR_GROUP="AWS_Balerica_Operators"
Q_INST="Reservations[0].Instances[0].{InstanceId:InstanceId,Name:Tags[?Key=='Name']|[0].Value,Project:Tags[?Key=='Project']|[0].Value,Environment:Tags[?Key=='Environment']|[0].Value}"

echo "== Step 1 — Account"
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text); echo "$AWS_ACCOUNT_ID"

echo; echo "== Step 2 — Identity Center instance"
INSTANCE_ARN=$(aws sso-admin list-instances --region "$SSO_REGION" --query "Instances[0].InstanceArn" --output text)
IDENTITY_STORE_ID=$(aws sso-admin list-instances --region "$SSO_REGION" --query "Instances[0].IdentityStoreId" --output text)
echo "INSTANCE_ARN=$INSTANCE_ARN"; echo "IDENTITY_STORE_ID=$IDENTITY_STORE_ID"

echo; echo "== Step 3 — Operators group ID"
OPERATORS_GROUP_ID=$(aws identitystore get-group-id --identity-store-id "$IDENTITY_STORE_ID" --region "$SSO_REGION" \
  --alternate-identifier "{\"UniqueAttribute\":{\"AttributePath\":\"displayName\",\"AttributeValue\":\"$OPERATOR_GROUP\"}}" \
  --query GroupId --output text)
[ -n "$OPERATORS_GROUP_ID" ] || { echo "STOP: Operators group not found"; exit 1; }
echo "OPERATORS_GROUP_ID=$OPERATORS_GROUP_ID"

echo; echo "== Step 4 — Positive resource"
BALBANK_INSTANCE_ID=$(aws ec2 describe-instances --region "$AWS_REGION" \
  --filters "Name=tag:Name,Values=BALBANK-APP01" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query "Reservations[0].Instances[0].InstanceId" --output text)
aws ec2 describe-instances --instance-ids "$BALBANK_INSTANCE_ID" --region "$AWS_REGION" --query "$Q_INST" --output table

echo; echo "== Step 5 — Negative control resource"
CONTROL_INSTANCE_ID=$(aws ec2 describe-instances --region "$AWS_REGION" \
  --filters "Name=tag:Name,Values=NOT-BALERICA-TEST01" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query "Reservations[0].Instances[0].InstanceId" --output text)
aws ec2 describe-instances --instance-ids "$CONTROL_INSTANCE_ID" --region "$AWS_REGION" --query "$Q_INST" --output table

echo; echo "== Build + Step 6 — Inspect balerica_operator_policy.json"
cat > balerica_operator_policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowEC2Discovery",
      "Effect": "Allow",
      "Action": [
        "ec2:DescribeInstances",
        "ec2:DescribeInstanceStatus",
        "ec2:DescribeTags",
        "ec2:DescribeVolumes",
        "ec2:DescribeSecurityGroups",
        "ec2:DescribeSubnets",
        "ec2:DescribeVpcs"
      ],
      "Resource": "*"
    },
    {
      "Sid": "OperateBalericaBankInstances",
      "Effect": "Allow",
      "Action": [
        "ec2:StartInstances",
        "ec2:StopInstances",
        "ec2:RebootInstances"
      ],
      "Resource": "arn:aws:ec2:${AWS_REGION}:${AWS_ACCOUNT_ID}:instance/*",
      "Condition": {
        "StringEquals": {
          "aws:ResourceTag/Project": "BalericaBank",
          "aws:ResourceTag/Environment": "SEIR"
        }
      }
    }
  ]
}
EOF
python3 -m json.tool balerica_operator_policy.json >/dev/null && echo "JSON valid"
cat balerica_operator_policy.json

echo; echo "== Step 12 — Existing permission sets / Step 13 — create if missing"
PERMISSION_SET_ARN=""
for PS in $(aws sso-admin list-permission-sets --instance-arn "$INSTANCE_ARN" --region "$SSO_REGION" --query "PermissionSets[]" --output text); do
  NAME=$(aws sso-admin describe-permission-set --instance-arn "$INSTANCE_ARN" --permission-set-arn "$PS" --region "$SSO_REGION" \
    --query "PermissionSet.Name" --output text)
  if [ "$NAME" = "$PERMISSION_SET_NAME" ]; then PERMISSION_SET_ARN="$PS"; break; fi
done
if [ -n "$PERMISSION_SET_ARN" ]; then
  echo "Already exists — NOT creating a duplicate"
else
  PERMISSION_SET_ARN=$(aws sso-admin create-permission-set --instance-arn "$INSTANCE_ARN" --name "$PERMISSION_SET_NAME" \
    --description "Operational access to tagged Balerica Bank SEIR resources" --session-duration "PT1H" \
    --region "$SSO_REGION" --query "PermissionSet.PermissionSetArn" --output text)
  echo "Created"
fi
echo "PERMISSION_SET_ARN=$PERMISSION_SET_ARN"

echo; echo "== Step 14 — Attach inline policy"
aws sso-admin put-inline-policy-to-permission-set --instance-arn "$INSTANCE_ARN" --permission-set-arn "$PERMISSION_SET_ARN" \
  --inline-policy file://balerica_operator_policy.json --region "$SSO_REGION"
echo "attached"

echo; echo "== Step 15 — Describe permission set (Screenshot 5)"
aws sso-admin describe-permission-set --instance-arn "$INSTANCE_ARN" --permission-set-arn "$PERMISSION_SET_ARN" \
  --region "$SSO_REGION" --output table

echo; echo "== Step 16 — Inline policy as stored"
aws sso-admin get-inline-policy-for-permission-set --instance-arn "$INSTANCE_ARN" --permission-set-arn "$PERMISSION_SET_ARN" \
  --region "$SSO_REGION" --query InlinePolicy --output text | python3 -m json.tool

echo; echo "== Step 18 — Assign Operators group to account (skip if already assigned)"
EXISTING=$(aws sso-admin list-account-assignments --instance-arn "$INSTANCE_ARN" --account-id "$AWS_ACCOUNT_ID" \
  --permission-set-arn "$PERMISSION_SET_ARN" --region "$SSO_REGION" \
  --query "AccountAssignments[?PrincipalId=='$OPERATORS_GROUP_ID'] | length(@)" --output text)
if [ "$EXISTING" != "0" ]; then
  echo "Assignment already exists"
else
  ASSIGNMENT_REQUEST_ID=$(aws sso-admin create-account-assignment --instance-arn "$INSTANCE_ARN" \
    --target-id "$AWS_ACCOUNT_ID" --target-type AWS_ACCOUNT --permission-set-arn "$PERMISSION_SET_ARN" \
    --principal-type GROUP --principal-id "$OPERATORS_GROUP_ID" --region "$SSO_REGION" \
    --query "AccountAssignmentCreationStatus.RequestId" --output text)
  echo "ASSIGNMENT_REQUEST_ID=$ASSIGNMENT_REQUEST_ID"

  echo; echo "== Step 19 — Assignment status (polling until not IN_PROGRESS)"
  for i in $(seq 1 30); do
    STATUS=$(aws sso-admin describe-account-assignment-creation-status --instance-arn "$INSTANCE_ARN" \
      --account-assignment-creation-request-id "$ASSIGNMENT_REQUEST_ID" --region "$SSO_REGION" \
      --query "AccountAssignmentCreationStatus.Status" --output text)
    [ "$STATUS" != "IN_PROGRESS" ] && break
    sleep 3
  done
  aws sso-admin describe-account-assignment-creation-status --instance-arn "$INSTANCE_ARN" \
    --account-assignment-creation-request-id "$ASSIGNMENT_REQUEST_ID" --region "$SSO_REGION" \
    --query "AccountAssignmentCreationStatus.{Status:Status,FailureReason:FailureReason,TargetId:TargetId,PrincipalType:PrincipalType,PrincipalId:PrincipalId}" \
    --output table
fi

echo; echo "== Step 20 — Account assignments (Screenshot 6)"
aws sso-admin list-account-assignments --instance-arn "$INSTANCE_ARN" --account-id "$AWS_ACCOUNT_ID" \
  --permission-set-arn "$PERMISSION_SET_ARN" --region "$SSO_REGION" --output table

echo; echo "== Step 21 — Verify group"
aws identitystore describe-group --identity-store-id "$IDENTITY_STORE_ID" --group-id "$OPERATORS_GROUP_ID" \
  --region "$SSO_REGION" --query "{DisplayName:DisplayName,GroupId:GroupId}" --output table

echo; echo "== Provisioned accounts for the permission set"
aws sso-admin list-accounts-for-provisioned-permission-set --instance-arn "$INSTANCE_ARN" \
  --permission-set-arn "$PERMISSION_SET_ARN" --region "$SSO_REGION" --output table

echo; echo "== Part 5 — AWSReservedSSO role (Screenshot 7) — do NOT edit it"
sleep 5
aws iam list-roles --query "Roles[?starts_with(RoleName, 'AWSReservedSSO_BalericaBank-Operator')].{RoleName:RoleName,Arn:Arn}" --output table
