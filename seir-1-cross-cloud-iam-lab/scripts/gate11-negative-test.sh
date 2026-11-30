#!/usr/bin/env bash
# Gate 11 — negative test. EVERY call runs AS CHEWBACCA (--profile balerica-operator).
# Every state-changing call uses --dry-run: nothing is started, stopped, rebooted, terminated or retagged.
set -uo pipefail
cd "$(dirname "$0")"

OP="balerica-operator"
AWS_REGION="us-east-1"

# Run a dry-run and print only the verdict line (the encoded auth message is very long).
dry() {
  local label="$1"; shift
  local out; out=$(aws "$@" --profile "$OP" --region "$AWS_REGION" --dry-run 2>&1)
  local verdict
  case "$out" in
    *DryRunOperation*)        verdict="DryRunOperation        -> AUTHORIZED" ;;
    *UnauthorizedOperation*)  verdict="UnauthorizedOperation  -> DENIED" ;;
    *)                        verdict="UNEXPECTED: $out" ;;
  esac
  printf "%-48s %s\n" "$label" "$verdict"
  echo "    $(echo "$out" | sed -E 's/(Encoded authorization failure message: ).*/\1<encoded, omitted>/' | head -c 220)"
}

echo "== Step 1 — Federated caller (Screenshot 1) — must be BalericaBank-Operator, NOT admin"
ARN=$(aws sts get-caller-identity --profile "$OP" --query Arn --output text) || { echo "STOP: run aws sso login --profile $OP --use-device-code"; exit 1; }
aws sts get-caller-identity --profile "$OP" --output table
case "$ARN" in *AWSReservedSSO_BalericaBank-Operator_*) ;; *) echo "STOP: wrong identity"; exit 1;; esac

echo; echo "== Part 2 — Locate both resources (Screenshot 2)"
BALBANK_INSTANCE_ID=$(aws ec2 describe-instances --profile "$OP" --region "$AWS_REGION" \
  --filters "Name=tag:Name,Values=BALBANK-APP01" --query "Reservations[0].Instances[0].InstanceId" --output text)
CONTROL_INSTANCE_ID=$(aws ec2 describe-instances --profile "$OP" --region "$AWS_REGION" \
  --filters "Name=tag:Name,Values=NOT-BALERICA-TEST01" --query "Reservations[0].Instances[0].InstanceId" --output text)
echo "Balerica: $BALBANK_INSTANCE_ID"
echo "Control:  $CONTROL_INSTANCE_ID"
aws ec2 describe-instances --profile "$OP" --region "$AWS_REGION" --instance-ids "$BALBANK_INSTANCE_ID" "$CONTROL_INSTANCE_ID" \
  --query "Reservations[].Instances[].{InstanceId:InstanceId,Name:Tags[?Key=='Name']|[0].Value,State:State.Name,Project:Tags[?Key=='Project']|[0].Value,Environment:Tags[?Key=='Environment']|[0].Value}" \
  --output table

st() { aws ec2 describe-instances --profile "$OP" --region "$AWS_REGION" --instance-ids "$1" --query "Reservations[0].Instances[0].State.Name" --output text; }
BALBANK_STATE=$(st "$BALBANK_INSTANCE_ID"); CONTROL_STATE=$(st "$CONTROL_INSTANCE_ID")
[ "$BALBANK_STATE" = "running" ] && BAL_ACT=stop-instances || BAL_ACT=start-instances
[ "$CONTROL_STATE" = "running" ] && CTL_ACT=stop-instances || CTL_ACT=start-instances

echo; echo "== Part 3 — POSITIVE control (Screenshot 3)   BALBANK-APP01 is $BALBANK_STATE"
dry "BALBANK-APP01       ec2 $BAL_ACT" ec2 "$BAL_ACT" --instance-ids "$BALBANK_INSTANCE_ID"

echo; echo "== Part 4 — NEGATIVE test (Screenshot 4)      NOT-BALERICA-TEST01 is $CONTROL_STATE"
dry "NOT-BALERICA-TEST01 ec2 $CTL_ACT" ec2 "$CTL_ACT" --instance-ids "$CONTROL_INSTANCE_ID"

echo; echo "== Part 7 — More restricted actions on the control (all dry-run)"
dry "NOT-BALERICA-TEST01 ec2 start-instances"  ec2 start-instances  --instance-ids "$CONTROL_INSTANCE_ID"
dry "NOT-BALERICA-TEST01 ec2 stop-instances"   ec2 stop-instances   --instance-ids "$CONTROL_INSTANCE_ID"
dry "NOT-BALERICA-TEST01 ec2 reboot-instances" ec2 reboot-instances --instance-ids "$CONTROL_INSTANCE_ID"
echo "-- Terminate (Screenshot 6) — denied because the permission set never grants TerminateInstances"
dry "NOT-BALERICA-TEST01 ec2 terminate-instances" ec2 terminate-instances --instance-ids "$CONTROL_INSTANCE_ID"
dry "BALBANK-APP01       ec2 terminate-instances" ec2 terminate-instances --instance-ids "$BALBANK_INSTANCE_ID"

echo; echo "== Part 9 — Tag mutation (Screenshot 7) — attempt to move control INTO the boundary (dry-run only)"
dry "NOT-BALERICA-TEST01 create-tags Project=BalericaBank" ec2 create-tags --resources "$CONTROL_INSTANCE_ID" --tags Key=Project,Value=BalericaBank
dry "BALBANK-APP01       delete-tags Project"              ec2 delete-tags --resources "$BALBANK_INSTANCE_ID" --tags Key=Project

echo; echo "== Part 5 + 8 — Control still VISIBLE and UNCHANGED (Screenshot 5)"
aws ec2 describe-instances --profile "$OP" --region "$AWS_REGION" --instance-ids "$CONTROL_INSTANCE_ID" \
  --query "Reservations[0].Instances[0].{Name:Tags[?Key=='Name']|[0].Value,State:State.Name,Project:Tags[?Key=='Project']|[0].Value}" \
  --output table

echo; echo "== Part 11 — Authentication still works (AUTHENTICATED but DENIED)"
aws sts get-caller-identity --profile "$OP" --query Arn --output text

echo; echo "== Part 12 — BALBANK-APP01 untouched"
aws ec2 describe-instances --profile "$OP" --region "$AWS_REGION" --instance-ids "$BALBANK_INSTANCE_ID" \
  --query "Reservations[0].Instances[0].{Name:Tags[?Key=='Name']|[0].Value,State:State.Name,Project:Tags[?Key=='Project']|[0].Value,Environment:Tags[?Key=='Environment']|[0].Value}" \
  --output table
