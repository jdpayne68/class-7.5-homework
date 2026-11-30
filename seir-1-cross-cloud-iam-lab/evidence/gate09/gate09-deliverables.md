# Gate 09 — BalericaBank-Operator Permission Set — Deliverables

2026-11-30 · created via CLI path (Part 3), verified in console · Final checker Gate 09: **19 PASS / 0 FAIL**

| Item | Value |
|---|---|
| IAM Identity Center Instance ARN | arn:aws:sso:::instance/ssoins-7223b71a0d1998d6 |
| Identity Store ID | d-9067da39ae |
| AWS_Balerica_Operators Group ID | e428a468-50e1-7083-e993-c1f9ac3bf791 |
| BalericaBank-Operator Permission Set ARN | arn:aws:sso:::permissionSet/ssoins-7223b71a0d1998d6/ps-72234f3f20942f37 |
| Session duration | PT1H (1 hour) |
| AWS Account ID | 390402551087 (JP-AWS) |
| Account assignment request | d4912ec9-d880-4a2a-95ca-2617333baead — **SUCCEEDED** |
| Provisioned to | 390402551087 (Provisioned) |
| AWSReservedSSO role | AWSReservedSSO_BalericaBank-Operator_426d248ea91261f7 (not edited) |
| Portal test | chewbacca@communitah.info sees JP-AWS → BalericaBank-Operator |

## Inline policy
Stored in `../../balerica_operator_policy.json` (identical to Theo's Gate 09 policy):
- `AllowEC2Discovery` — Describe{Instances,InstanceStatus,Tags,Volumes,SecurityGroups,Subnets,Vpcs} on `*`
- `OperateBalericaBankInstances` — Start/Stop/RebootInstances on `arn:aws:ec2:us-east-1:390402551087:instance/*`
  when `aws:ResourceTag/Project=BalericaBank` AND `aws:ResourceTag/Environment=SEIR`
- Not granted: TerminateInstances, CreateTags, DeleteTags, iam:*, organizations:*, sso-admin:*, AdministratorAccess (0 managed policies)

## Understanding
- **Entra group** = who (workforce membership) · **Permission set** = what, defined once in Identity Center · **IAM role** = the per-account AWSReservedSSO_* role Identity Center provisions from the permission set (change the set + reprovision, never the role).
- Describe needs `Resource:"*"`, so Operators can *see* NOT-BALERICA-TEST01; Start/Stop/Reboot are instance-scoped and tag-conditioned, so they cannot *operate* it.
- No Deny statement exists: OtherProject instances fail because no Allow matches → **implicit deny**.
- No tagging rights, so Operators cannot move a resource across the Project boundary.

## Evidence
| File | Theo screenshot |
|---|---|
| gate09-01a-ids-resources.png | Steps 1–5 |
| gate09-01b-policy-created.png | Step 6, 12–14 |
| gate09-01c-describe-ps-inline-policy.png | **#5** CLI permission set + Step 16 |
| gate09-01d-assignment-role.png | Step 19 SUCCEEDED, **#6** account assignment, **#7** AWSReservedSSO role |
| gate09-02-console-permission-set.png | **#1** permission set |
| gate09-03a-ps-general-1hour.png | Part 10 session duration, no managed policies |
| gate09-03b/03c-inline-policy-*.png | **#2** inline policy |
| gate09-04a-aws-accounts.png | account view |
| gate09-04b-operators-group-assignment.png | **#3** Operators group assignment |
| gate09-04c-provisioned-account.png | **#4** provisioned account |
| gate09-05-portal-chewbacca-operator.png | **#8** access portal |
