#!/usr/bin/env bash
# Gate 08 Steps 1–12 — tag BALBANK-APP01, its EBS volume, and its DEDICATED VPC / subnet / SG.
set -euo pipefail
cd "$(dirname "$0")"

AWS_REGION="us-east-1"
TAG_PROJECT="BalericaBank"
TAG_ENVIRONMENT="SEIR"
TAG_APPLICATION="BalericaLegacyBank"
TAGS=(Key=Project,Value="$TAG_PROJECT" Key=Environment,Value="$TAG_ENVIRONMENT" Key=Application,Value="$TAG_APPLICATION")
Q_CANON="Tags[?Key=='Project' || Key=='Environment' || Key=='Application'].{Key:Key,Value:Value}"

echo "== Step 1 — AWS identity"
aws sts get-caller-identity --query "{Account:Account,Arn:Arn}" --output table

echo; echo "== Step 4 — Locate BALBANK-APP01"
BALBANK_INSTANCE_ID=$(aws ec2 describe-instances --region "$AWS_REGION" \
  --filters "Name=tag:Name,Values=BALBANK-APP01" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query "Reservations[0].Instances[0].InstanceId" --output text)
echo "BALBANK_INSTANCE_ID=$BALBANK_INSTANCE_ID"

echo; echo "== Step 5 — Existing tags BEFORE"
aws ec2 describe-tags --region "$AWS_REGION" --filters "Name=resource-id,Values=$BALBANK_INSTANCE_ID" \
  --query "Tags[].{Key:Key,Value:Value}" --output table

echo; echo "== Step 6 — Tag BALBANK-APP01"
aws ec2 create-tags --region "$AWS_REGION" --resources "$BALBANK_INSTANCE_ID" --tags "${TAGS[@]}"

echo; echo "== Step 7 — APP01 tags AFTER"
aws ec2 describe-tags --region "$AWS_REGION" --filters "Name=resource-id,Values=$BALBANK_INSTANCE_ID" \
  --query "$Q_CANON" --output table

echo; echo "== Part 2 / Steps 8–9 — EBS volumes"
BALBANK_VOLUME_IDS=$(aws ec2 describe-instances --instance-ids "$BALBANK_INSTANCE_ID" --region "$AWS_REGION" \
  --query "Reservations[0].Instances[0].BlockDeviceMappings[].Ebs.VolumeId" --output text)
echo "Volumes: $BALBANK_VOLUME_IDS"
aws ec2 create-tags --region "$AWS_REGION" --resources $BALBANK_VOLUME_IDS --tags "${TAGS[@]}"
aws ec2 describe-volumes --volume-ids $BALBANK_VOLUME_IDS --region "$AWS_REGION" \
  --query "Volumes[].{VolumeId:VolumeId,Project:Tags[?Key=='Project']|[0].Value,Environment:Tags[?Key=='Environment']|[0].Value,Application:Tags[?Key=='Application']|[0].Value}" \
  --output table

echo; echo "== Part 3 — Network resources"
BALBANK_VPC_ID=$(aws ec2 describe-instances --instance-ids "$BALBANK_INSTANCE_ID" --region "$AWS_REGION" \
  --query "Reservations[0].Instances[0].VpcId" --output text)
BALBANK_SUBNET_ID=$(aws ec2 describe-instances --instance-ids "$BALBANK_INSTANCE_ID" --region "$AWS_REGION" \
  --query "Reservations[0].Instances[0].SubnetId" --output text)
BALBANK_SG_IDS=$(aws ec2 describe-instances --instance-ids "$BALBANK_INSTANCE_ID" --region "$AWS_REGION" \
  --query "Reservations[0].Instances[0].SecurityGroups[].GroupId" --output text)
echo "VPC:       $BALBANK_VPC_ID"
echo "Subnet:    $BALBANK_SUBNET_ID"
echo "SGs:       $BALBANK_SG_IDS"

echo; echo "-- Shared-resource check: every network interface in the VPC"
aws ec2 describe-network-interfaces --region "$AWS_REGION" --filters "Name=vpc-id,Values=$BALBANK_VPC_ID" \
  --query "NetworkInterfaces[].{Subnet:SubnetId,SG:Groups[0].GroupId,Owner:Description}" --output table
echo "Decision: VPC holds only BALBANK-APP01 + Balerica Managed AD -> DEDICATED"
echo "          APP01 subnet + SG are used only by BALBANK-APP01  -> DEDICATED"

echo; echo "== Steps 10–12 — Tag dedicated VPC, subnet, SG"
aws ec2 create-tags --region "$AWS_REGION" --resources "$BALBANK_VPC_ID" "$BALBANK_SUBNET_ID" $BALBANK_SG_IDS --tags "${TAGS[@]}"
for R in "$BALBANK_VPC_ID" "$BALBANK_SUBNET_ID" $BALBANK_SG_IDS; do
  echo "-- $R"
  aws ec2 describe-tags --region "$AWS_REGION" --filters "Name=resource-id,Values=$R" --query "$Q_CANON" --output table
done
