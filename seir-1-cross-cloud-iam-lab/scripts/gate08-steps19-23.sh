#!/usr/bin/env bash
# Gate 08 Part 5 + Steps 19–23 + Parts 7–8 — create NOT-BALERICA-TEST01 (Option B), tag, stop, validate.
set -euo pipefail
cd "$(dirname "$0")"

AWS_REGION="us-east-1"
export AWS_DEFAULT_REGION="$AWS_REGION"
TAG_PROJECT="BalericaBank"; TAG_ENVIRONMENT="SEIR"; TAG_APPLICATION="BalericaLegacyBank"
CONTROL_PROJECT="OtherProject"

echo "== Consistency — add canonical tags to remaining Balerica network pieces (IGW + AD subnets)"
aws ec2 create-tags --resources igw-08de277d4490f1569 subnet-095453f0f2ed18b81 subnet-0c9dcbacb839ff33d \
  --tags Key=Project,Value="$TAG_PROJECT" Key=Environment,Value="$TAG_ENVIRONMENT" Key=Application,Value="$TAG_APPLICATION"
echo "done"

find_control() {
  aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=NOT-BALERICA-TEST01" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
    --query "Reservations[0].Instances[0].InstanceId" --output text
}

echo; echo "== Part 5 Option B — create NOT-BALERICA-TEST01 (default VPC, not the Balerica VPC)"
CONTROL_INSTANCE_ID=$(find_control)
if [ "$CONTROL_INSTANCE_ID" != "None" ] && [ -n "$CONTROL_INSTANCE_ID" ]; then
  echo "Already exists: $CONTROL_INSTANCE_ID — not creating another"
else
  DEFAULT_VPC=$(aws ec2 describe-vpcs --filters Name=is-default,Values=true --query "Vpcs[0].VpcId" --output text)
  SUBNET=$(aws ec2 describe-subnets --filters Name=vpc-id,Values="$DEFAULT_VPC" Name=availability-zone,Values=us-east-1a \
    --query "Subnets[0].SubnetId" --output text)
  AMI=$(aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
    --query Parameter.Value --output text)
  echo "Default VPC: $DEFAULT_VPC   Subnet: $SUBNET   AMI: $AMI"
  CONTROL_INSTANCE_ID=$(aws ec2 run-instances --image-id "$AMI" --instance-type t3.micro --subnet-id "$SUBNET" --count 1 \
    --tag-specifications \
      "ResourceType=instance,Tags=[{Key=Name,Value=NOT-BALERICA-TEST01},{Key=Project,Value=$CONTROL_PROJECT},{Key=Environment,Value=$TAG_ENVIRONMENT},{Key=Application,Value=ControlResource}]" \
      "ResourceType=volume,Tags=[{Key=Name,Value=NOT-BALERICA-TEST01},{Key=Project,Value=$CONTROL_PROJECT},{Key=Environment,Value=$TAG_ENVIRONMENT},{Key=Application,Value=ControlResource}]" \
    --query "Instances[0].InstanceId" --output text)
  echo "Launched $CONTROL_INSTANCE_ID — waiting for running, then stopping it (stopped is all Gate 11 needs)"
  aws ec2 wait instance-running --instance-ids "$CONTROL_INSTANCE_ID"
  aws ec2 stop-instances --instance-ids "$CONTROL_INSTANCE_ID" --query "StoppingInstances[0].CurrentState.Name" --output text
  aws ec2 wait instance-stopped --instance-ids "$CONTROL_INSTANCE_ID"
fi

echo; echo "== Step 19 — Locate control instance"
CONTROL_INSTANCE_ID=$(find_control)
echo "CONTROL_INSTANCE_ID=$CONTROL_INSTANCE_ID"

echo; echo "== Step 20 — Tag control resource (idempotent)"
aws ec2 create-tags --resources "$CONTROL_INSTANCE_ID" \
  --tags Key=Project,Value="$CONTROL_PROJECT" Key=Environment,Value="$TAG_ENVIRONMENT" Key=Application,Value=ControlResource

echo; echo "== Step 21 — Control tags"
aws ec2 describe-tags --filters "Name=resource-id,Values=$CONTROL_INSTANCE_ID" \
  --query "Tags[?Key=='Project' || Key=='Environment' || Key=='Application'].{Key:Key,Value:Value}" --output table

Q="Reservations[0].Instances[0].{InstanceId:InstanceId,State:State.Name,Name:Tags[?Key=='Name']|[0].Value,Project:Tags[?Key=='Project']|[0].Value,Environment:Tags[?Key=='Environment']|[0].Value,Application:Tags[?Key=='Application']|[0].Value}"
BALBANK_INSTANCE_ID=$(aws ec2 describe-instances \
  --filters "Name=tag:Name,Values=BALBANK-APP01" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query "Reservations[0].Instances[0].InstanceId" --output text)

echo; echo "== Part 7 — POSITIVE resource (Screenshot 3)"
aws ec2 describe-instances --instance-ids "$BALBANK_INSTANCE_ID" --query "$Q" --output table

echo; echo "== Part 8 — NEGATIVE resource (Screenshot 4)"
aws ec2 describe-instances --instance-ids "$CONTROL_INSTANCE_ID" --query "$Q" --output table

echo; echo "== Step 22 — Balerica resources (Project=BalericaBank, Environment=SEIR)"
aws resourcegroupstaggingapi get-resources \
  --tag-filters Key=Project,Values=BalericaBank Key=Environment,Values=SEIR \
  --query "ResourceTagMappingList[].{ARN:ResourceARN,Application:Tags[?Key=='Application']|[0].Value}" --output table

echo; echo "== Step 23 — Control project (Project=OtherProject)"
aws resourcegroupstaggingapi get-resources --tag-filters Key=Project,Values=OtherProject \
  --query "ResourceTagMappingList[].{ARN:ResourceARN,Application:Tags[?Key=='Application']|[0].Value}" --output table
