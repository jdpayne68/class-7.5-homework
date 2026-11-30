#!/usr/bin/env bash
# Gate 08 Steps 13–18 — inventory candidate Balerica resources; tag only what is genuinely Balerica.
set -euo pipefail
cd "$(dirname "$0")"
source lab-vars.env

AWS_REGION="us-east-1"
TAG_PROJECT="BalericaBank"; TAG_ENVIRONMENT="SEIR"; TAG_APPLICATION="BalericaLegacyBank"

echo "== Step 13 — Resources already tagged Project=$TAG_PROJECT"
aws resourcegroupstaggingapi get-resources --region "$AWS_REGION" --tag-filters Key=Project,Values="$TAG_PROJECT" \
  --query "ResourceTagMappingList[].ResourceARN" --output table

echo; echo "== Step 14 — S3 buckets (none are Balerica -> NOT tagged)"
aws s3api list-buckets --query "Buckets[].Name" --output table

echo; echo "== Step 16 — Lambda functions"
aws lambda list-functions --region "$AWS_REGION" --query "Functions[].{Name:FunctionName,ARN:FunctionArn}" --output table
echo "(empty = none)"

echo; echo "== Step 17 — Secrets Manager (names only, no values)"
aws secretsmanager list-secrets --region "$AWS_REGION" --query "SecretList[].{Name:Name,ARN:ARN}" --output table
echo "(empty = none)"

echo; echo "== Step 18 — Databases"
echo "-- RDS"
aws rds describe-db-instances --region "$AWS_REGION" --query "DBInstances[].{Identifier:DBInstanceIdentifier,Engine:Engine}" --output table
echo "-- DynamoDB"
aws dynamodb list-tables --region "$AWS_REGION" --query "TableNames" --output table
echo "(empty = none)"

echo; echo "== Supporting infrastructure — Balerica Managed AD ($DIRECTORY_ID)"
aws ds describe-directories --directory-ids "$DIRECTORY_ID" --region "$AWS_REGION" \
  --query "DirectoryDescriptions[0].{Id:DirectoryId,Name:Name,Vpc:VpcSettings.VpcId}" --output table
aws ds add-tags-to-resource --resource-id "$DIRECTORY_ID" --region "$AWS_REGION" \
  --tags Key=Project,Value="$TAG_PROJECT" Key=Environment,Value="$TAG_ENVIRONMENT" Key=Application,Value="$TAG_APPLICATION"
aws ds list-tags-for-resource --resource-id "$DIRECTORY_ID" --region "$AWS_REGION" --output table
