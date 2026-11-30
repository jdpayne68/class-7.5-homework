# Gate 11 — Negative Test: Deny Non-Balerica Resources — Deliverables

2026-11-30 ~3:08 PM CST · all tests run as Chewbacca via `--profile balerica-operator`, all state-changing calls `--dry-run`
Final checker Gate 11: **PASS** (StartInstances --dry-run → UnauthorizedOperation for NOT-BALERICA-TEST01)

Caller: `arn:aws:sts::390402551087:assumed-role/AWSReservedSSO_BalericaBank-Operator_426d248ea91261f7/chewbacca@communitah.info`

| Resource | ID | Project | Environment | State |
|---|---|---|---|---|
| BALBANK-APP01 | i-0530122d10265c30a | BalericaBank | SEIR | running (untouched) |
| NOT-BALERICA-TEST01 | i-0dd6fa60eb3078153 | OtherProject | SEIR | stopped (unchanged) |

## Authorization matrix (observed)
| Action | BALBANK-APP01 | NOT-BALERICA-TEST01 |
|---|---|---|
| Describe | ALLOW | ALLOW (still visible) |
| Start / Stop | ALLOW (DryRunOperation; real stop/start in Gate 10) | **DENY** (UnauthorizedOperation) |
| Reboot | ALLOW (Gate 09 policy) | **DENY** (UnauthorizedOperation) |
| Terminate | DENY (UnauthorizedOperation) | DENY (UnauthorizedOperation) |
| Modify Project tag | DENY (delete-tags UnauthorizedOperation) | DENY (create-tags Project=BalericaBank UnauthorizedOperation) |

## Two different reasons for denial
- Start/Stop/Reboot on the control: the action *is* in the permission set, but the resource fails `aws:ResourceTag/Project=BalericaBank` → no matching Allow → **implicit deny**.
- Terminate / CreateTags / DeleteTags: the action is **never granted** by BalericaBank-Operator at all.

## Authentication ≠ authorization
After every denial, `sts get-caller-identity` still returned the Operator session: the user is **authenticated** (Entra SAML → Identity Center works) and AWS **intentionally denied** the resource operation. Access Denied here does not mean SAML is broken.

## Evidence
| File | Theo screenshot |
|---|---|
| gate11-01a-caller-resources-pos-neg-dryruns.png | **#1** caller, **#2** both resources, **#3** positive dry-run, **#4** negative dry-run, start/stop/reboot denials, **#6** terminate denial |
| gate11-01b-terminate-tags-visible-untouched.png | **#6** terminate, **#7** tag mutation denial, **#5** control still visible/unchanged, auth still works, APP01 untouched |
