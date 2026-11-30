# Gate 12 — Remove Entra Group Access and Prove AWS Revocation — Deliverables

2026-11-30 · Final checker `--expect-revoked`, Gate 12: **3 PASS / 0 FAIL / 1 MANUAL** (MANUAL = fresh-session proof, supplied below)

## Timeline (CST)
| Time | Event |
|---|---|
| 15:19 (before) | ACCESS ON: Entra true · AWS membership b4187408-6031-7051-3ff2-f7fc05abebd3 · Operator ARN valid |
| **15:19:17** | `az ad group member remove` — Chewbacca removed from Entra AWS_Balerica_Operators (the **only** change) |
| 15:19 | Entra false · AWS still True (SCIM not yet synced — expected) |
| 15:24 | Provision on demand (group) → SkipReason **RedundantExport** (on-demand does not push membership deltas; Theo's fallback = normal cycle; AWS membership was NOT edited manually) |
| **15:28:53** | Entra provisioning log: AWS_Balerica_Operators · Update · Source de96bc91-… → Target e428a468-… · **Success** |
| 15:29:04 | AWS Operators membership for c4c83448-… → **gone** |
| 15:31 | Membership `[]`; user object still exists; group, permission set, GROUP assignment all present |
| 15:39 | Fresh CLI: `aws sso logout` → new login as Chewbacca succeeded → `get-caller-identity` → **ForbiddenException: No access** (GetRoleCredentials) |
| 15:40 | Fresh private portal as Chewbacca: signed in, **"You don't have any AWS accounts"** |

## Control matrix (observed)
| Component | Before | After |
|---|---|---|
| Entra Chewbacca user | Exists | Exists |
| Entra Operators membership | YES | **NO** |
| Identity Center user c4c83448-… | Exists | Exists (fine — membership revocation, not deletion) |
| Identity Center Operators membership | YES | **NO** |
| AWS_Balerica_Operators group e428a468-… | Exists | Exists |
| BalericaBank-Operator ps-72234f3f20942f37 (PT1H) | Exists | Exists |
| GROUP account assignment 390402551087 | Exists | Exists |
| Direct USER assignment for Chewbacca | none (`[]`) | none |
| BALBANK-APP01 i-0530122d10265c30a | running, tags intact | running, tags intact |
| Domain (via SSM) | corp.balericabank.com, PartOfDomain True, SecureChannel True | same |
| EC2 workload role BalericaLegacyBankEC2Role | Present (instance profile attached) | Present |
| New Chewbacca Operator session | YES | **NO** |

Authentication still works (Entra login + `aws sso login` succeed); AWS **authorization** is revoked — the group-driven design, not expired credentials.

## Final master checker (`--expect-revoked`) — `final-checker-expect-revoked.txt`
PASS 92 · FAIL 4 · ERROR 0 · MANUAL 10.
- The 4 FAILs are **Gate 07 enterprise-app group assignment** checks — Entra ID **Free** cannot assign groups to apps; documented in `../gate07/DEVIATION-app-assignment.md` (Chewbacca's direct app assignment kept for sign-in; SCIM group scoping handles authorization).
- Gates 10/11 show MANUAL in revoked mode (no Operator session can exist any more). Both PASSED earlier with `--operator-profile balerica-operator` — see gate10/gate11 deliverables.

## Evidence
| File | Theo screenshot |
|---|---|
| gate12-01a-access-on-baseline.png | **#1** ACCESS ON, Steps 2–9 (no direct user assignment) |
| gate12-01b-entra-removed.png | **#2** Operator role access (fresh ARN), **#3** Entra membership removed |
| gate12-02-ondemand-redundantexport.png | Part 5 provision-on-demand result |
| gate12-06-provisioning-log-operators-update.png | **#4** SCIM provisioning log (Update, Success, 3:28:53 PM) |
| gate12-03a-aws-membership-gone-arch-intact.png | **#5** AWS membership `[]`, **#6** group, **#7** permission set, **#8** assignment |
| gate12-05-fresh-portal-no-accounts.png | **#9** fresh portal session |
| gate12-04-fresh-cli-forbidden.png | **#10** fresh CLI result |
| gate12-03b-app01-domain-ec2role.png | **#11** APP01 health, **#12** Windows domain health, EC2 role |
