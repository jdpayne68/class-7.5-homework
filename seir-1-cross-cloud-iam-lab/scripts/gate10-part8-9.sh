#!/usr/bin/env bash
# Gate 10 Parts 8–9 — post-restart health. Uses the ADMIN (default) profile for independent verification only,
# as Gate 10 allows. Domain checks run inside BALBANK-APP01 via SSM Run Command (AWS-RunPowerShellScript).
set -uo pipefail
cd "$(dirname "$0")"
source lab-vars.env
AWS_REGION="us-east-1"

echo "== Verifier identity (admin, verification only)"
aws sts get-caller-identity --query Arn --output text

echo; echo "== Part 8 — SSM health (Screenshot 8) — polling until Online"
for i in $(seq 1 40); do
  PING=$(aws ssm describe-instance-information --region "$AWS_REGION" --filters "Key=InstanceIds,Values=$INSTANCE_ID" \
    --query "InstanceInformationList[0].PingStatus" --output text)
  [ "$PING" = "Online" ] && break
  echo "  $(date +%H:%M:%S) PingStatus=$PING ... waiting"; sleep 15
done
aws ssm describe-instance-information --region "$AWS_REGION" --filters "Key=InstanceIds,Values=$INSTANCE_ID" \
  --query "InstanceInformationList[0].{InstanceId:InstanceId,PingStatus:PingStatus,AgentVersion:AgentVersion,LastPing:LastPingDateTime}" \
  --output table

echo; echo "== Part 9 — Windows domain health inside BALBANK-APP01 (Screenshot 9)"
CMD_ID=$(aws ssm send-command --region "$AWS_REGION" --instance-ids "$INSTANCE_ID" \
  --document-name AWS-RunPowerShellScript --comment "SEIR Gate 10 Part 9 domain health" \
  --parameters 'commands=["Get-CimInstance Win32_ComputerSystem | Select-Object Name,Domain,PartOfDomain | Format-List","\"Test-ComputerSecureChannel: $(Test-ComputerSecureChannel)\"","nltest /dsgetdc:corp.balericabank.com"]' \
  --query "Command.CommandId" --output text)
echo "CommandId=$CMD_ID"
for i in $(seq 1 30); do
  ST=$(aws ssm get-command-invocation --region "$AWS_REGION" --command-id "$CMD_ID" --instance-id "$INSTANCE_ID" \
    --query Status --output text 2>/dev/null)
  case "$ST" in Success|Failed|Cancelled|TimedOut) break;; esac
  sleep 3
done
echo "Status: $ST"
aws ssm get-command-invocation --region "$AWS_REGION" --command-id "$CMD_ID" --instance-id "$INSTANCE_ID" \
  --query StandardOutputContent --output text
ERR=$(aws ssm get-command-invocation --region "$AWS_REGION" --command-id "$CMD_ID" --instance-id "$INSTANCE_ID" \
  --query StandardErrorContent --output text)
[ -n "$ERR" ] && [ "$ERR" != "None" ] && echo "STDERR: $ERR"
