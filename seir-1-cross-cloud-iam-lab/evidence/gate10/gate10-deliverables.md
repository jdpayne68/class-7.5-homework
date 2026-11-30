# Gate 10 — Positive Test: Entra User Operates Balerica Bank — Deliverables

2026-11-30 · Final checker Gate 10 (with `--operator-profile balerica-operator`): **2 PASS / 0 FAIL / 1 MANUAL** (MANUAL = portal screenshot, supplied below)

| Item | Value |
|---|---|
| Test user | chewbacca@communitah.info (lab's chewbacca@balerica-ai.org) |
| Entra object ID | 996667ba-662c-4994-9048-d35d3c8e2b8e — member of AWS_Balerica_Operators: **True** |
| AWS Identity Store user ID | c4c83448-f021-709f-0718-a6750274b34b — in AWS Operators group e428a468-50e1-7083-e993-c1f9ac3bf791 |
| AWS account | JP-AWS · 390402551087 |
| Permission set | BalericaBank-Operator |
| CLI profile | `balerica-operator` (IAM Identity Center sso-session, no static keys; login via device code in a private window) |
| Federated caller | arn:aws:sts::390402551087:assumed-role/AWSReservedSSO_BalericaBank-Operator_426d248ea91261f7/chewbacca@communitah.info |
| Positive resource | BALBANK-APP01 · i-0530122d10265c30a · Project=BalericaBank · Environment=SEIR |
| Dry-run | `stop-instances --dry-run` → **DryRunOperation** ("Request would have succeeded") |
| Real STOP (as Operator) | running → stopping → **stopped** (Proof #1) |
| Real START (as Operator) | stopped → pending → **running** (Proof #2) |
| Public IP after restart | 44.222.243.78 (was 44.222.95.32 — expected; lab relies on private IP 10.20.30.67 / AD DNS) |
| Tags after restart | Project=BalericaBank, Environment=SEIR, Application=BalericaLegacyBank — intact |
| Caller after test | still AWSReservedSSO_BalericaBank-Operator (Part 11) |
| SSM after restart | Online, agent 3.3.5828.0 (verified with admin profile — verification only) |
| Domain health (via SSM Run Command 2f2a2eea-…) | Domain corp.balericabank.com · PartOfDomain True · Test-ComputerSecureChannel **True** · nltest found DC IP-C61302FD (10.20.10.178) |

Note: Windows computer name is **EC2AMAZ-IDM02GF**; `BALBANK-APP01` is the EC2 Name tag. Gate 02 "Important Naming Warning" says these differ and to record the real hostname — recorded.

Evidence rule respected: stop/start were executed only with `--profile balerica-operator`; the admin profile (JPAdmin) was used only for the independent SSM/domain verification.

## Evidence
| File | Theo screenshot |
|---|---|
| gate10-01-identity-chain-profile.png | **#1** Entra Operators membership (True) + AWS membership + profile |
| ../gate09/gate09-05-portal-chewbacca-operator.png | **#2** Access portal: JP-AWS → BalericaBank-Operator (same day, same user) |
| gate10-02-federated-cli-identity.png | **#3** Federated CLI identity |
| gate10-03a-discover-dryrun-stop.png | **#4** discovery, **#5** dry-run, **#6** successful stop |
| gate10-03b-start-tags-caller.png | **#7** successful start, tags, caller still Operator |
| gate10-04-ssm-domain-health.png | **#8** SSM Online, **#9** Windows domain health |
