#!/usr/bin/env bash
# Gate 10 Parts 5–7, 10, 11 — every EC2 call below runs AS CHEWBACCA via --profile balerica-operator.
set -uo pipefail
cd "$(dirname "$0")"

OP="balerica-operator"
AWS_REGION="us-east-1"
Q_STATE="Reservations[0].Instances[0].State.Name"

echo "== Caller (must be AWSReservedSSO_BalericaBank-Operator)"
aws sts get-caller-identity --profile "$OP" --query Arn --output text || { echo "STOP: not logged in"; exit 1; }

echo; echo "== Part 5 — Discover BALBANK-APP01 as Operator (Screenshot 4)"
aws ec2 describe-instances --profile "$OP" --region "$AWS_REGION" --filters "Name=tag:Name,Values=BALBANK-APP01" \
  --query "Reservations[].Instances[].{InstanceId:InstanceId,Name:Tags[?Key=='Name']|[0].Value,State:State.Name,Project:Tags[?Key=='Project']|[0].Value,Environment:Tags[?Key=='Environment']|[0].Value}" \
  --output table
BALBANK_INSTANCE_ID=$(aws ec2 describe-instances --profile "$OP" --region "$AWS_REGION" \
  --filters "Name=tag:Name,Values=BALBANK-APP01" --query "Reservations[0].Instances[0].InstanceId" --output text)
echo "BALBANK_INSTANCE_ID=$BALBANK_INSTANCE_ID"

echo; echo "== Part 6 — Authorization preflight (Screenshot 5)"
CURRENT_STATE=$(aws ec2 describe-instances --profile "$OP" --region "$AWS_REGION" --instance-ids "$BALBANK_INSTANCE_ID" \
  --query "$Q_STATE" --output text)
echo "CURRENT_STATE=$CURRENT_STATE"
if [ "$CURRENT_STATE" = "running" ]; then DRY=stop-instances; else DRY=start-instances; fi
echo "-- aws ec2 $DRY --dry-run  (expect DryRunOperation = AUTHORIZED)"
aws ec2 "$DRY" --profile "$OP" --region "$AWS_REGION" --instance-ids "$BALBANK_INSTANCE_ID" --dry-run 2>&1

echo
read -r -p "Part 7 will really STOP then START BALBANK-APP01 (lab instance, ~3-5 min). Press Enter to continue, Ctrl-C to abort... "

echo; echo "== Step 5 — STOP as Operator (Screenshot 6)"
aws ec2 stop-instances --profile "$OP" --region "$AWS_REGION" --instance-ids "$BALBANK_INSTANCE_ID" \
  --query "StoppingInstances[0].{InstanceId:InstanceId,Previous:PreviousState.Name,Current:CurrentState.Name}" --output table || exit 1
echo "== Step 6 — waiting for stopped..."
aws ec2 wait instance-stopped --profile "$OP" --region "$AWS_REGION" --instance-ids "$BALBANK_INSTANCE_ID"
echo "State: $(aws ec2 describe-instances --profile "$OP" --region "$AWS_REGION" --instance-ids "$BALBANK_INSTANCE_ID" --query "$Q_STATE" --output text)   <- Positive Authorization Proof #1"

echo; echo "== Step 7 — START as Operator (Screenshot 7)"
aws ec2 start-instances --profile "$OP" --region "$AWS_REGION" --instance-ids "$BALBANK_INSTANCE_ID" \
  --query "StartingInstances[0].{InstanceId:InstanceId,Previous:PreviousState.Name,Current:CurrentState.Name}" --output table || exit 1
echo "== Step 8 — waiting for running..."
aws ec2 wait instance-running --profile "$OP" --region "$AWS_REGION" --instance-ids "$BALBANK_INSTANCE_ID"
echo "State: $(aws ec2 describe-instances --profile "$OP" --region "$AWS_REGION" --instance-ids "$BALBANK_INSTANCE_ID" --query "$Q_STATE" --output text)   <- Positive Authorization Proof #2"

echo; echo "== Part 10 — Tags survived"
aws ec2 describe-instances --profile "$OP" --region "$AWS_REGION" --instance-ids "$BALBANK_INSTANCE_ID" \
  --query "Reservations[0].Instances[0].{Name:Tags[?Key=='Name']|[0].Value,Project:Tags[?Key=='Project']|[0].Value,Environment:Tags[?Key=='Environment']|[0].Value,Application:Tags[?Key=='Application']|[0].Value,State:State.Name,NewPublicIP:PublicIpAddress}" \
  --output table

echo; echo "== Part 11 — Caller is STILL the Operator"
aws sts get-caller-identity --profile "$OP" --output table
