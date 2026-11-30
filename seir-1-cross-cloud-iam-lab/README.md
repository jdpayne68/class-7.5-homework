# SEIR-1 — Balerica Bank AWS Cross-Cloud IAM Lab (Gates 01–12)

Lab source: [BalericaAI/SEIR-1 › SEIR-1_AWS_Cross_Cloud_lab](https://github.com/BalericaAI/SEIR-1/tree/main/SEIR-1_AWS_Cross_Cloud_lab)
Completed 2026-11-28 → 2026-11-30 · region us-east-1

## What was built
Microsoft Entra ID (SAML + SCIM) → AWS IAM Identity Center → `AWS_Balerica_Operators` → `BalericaBank-Operator`
permission set → EC2 start/stop/reboot **only** where `Project=BalericaBank` and `Environment=SEIR`,
alongside AWS Managed Microsoft AD `corp.balericabank.com` with a domain-joined `BALBANK-APP01`.

## Result
Final master checker (`--expect-revoked`, after Gate 12): **92 PASS · 4 FAIL · 0 ERROR** — see
[`balerica_all_gates_report.json`](balerica_all_gates_report.json) and
[`evidence/gate12/final-checker-expect-revoked.txt`](evidence/gate12/final-checker-expect-revoked.txt).

- The 4 FAILs are Gate 07 enterprise-app **group** assignment checks: the tenant is **Entra ID Free**, which cannot
  assign groups to enterprise apps. Documented in [`evidence/gate07/DEVIATION-app-assignment.md`](evidence/gate07/DEVIATION-app-assignment.md)
  (see also [`evidence/gate06/DEVIATION-scope.md`](evidence/gate06/DEVIATION-scope.md)).
- Gates 10/11 show MANUAL in revoked mode only because no Operator session can exist after Gate 12; both
  passed earlier with `--operator-profile balerica-operator` (see their deliverables).

## Evidence by gate
| Gate | Topic | Write-up |
|---|---|---|
| 01–05 | Managed AD, domain join, EC2 role, Identity Center, Entra SAML | screenshots in `evidence/gate01`–`gate05` |
| 06 | SCIM provisioning | [deliverables](evidence/gate06/gate06-deliverables.md) |
| 07 | Balerica groups + Entra→AWS sync test | [deliverables](evidence/gate07/gate07-deliverables.md) |
| 08 | Resource tagging + NOT-BALERICA-TEST01 control | [deliverables](evidence/gate08/gate08-deliverables.md) |
| 09 | BalericaBank-Operator permission set | [deliverables](evidence/gate09/gate09-deliverables.md) |
| 10 | Positive test — real stop/start as Chewbacca | [deliverables](evidence/gate10/gate10-deliverables.md) |
| 11 | Negative test — denied on OtherProject, tags, terminate | [deliverables](evidence/gate11/gate11-deliverables.md) |
| 12 | Entra revocation → AWS access off | [deliverables](evidence/gate12/gate12-deliverables.md) |

Policy: [`balerica_operator_policy.json`](balerica_operator_policy.json) · Helper scripts: [`scripts/`](scripts/)
(they `source lab-vars.env`, a local file of resource IDs that is intentionally not committed).

Teardown and rebuild plan: [`TEARDOWN-and-FRIDAY-REBUILD.md`](TEARDOWN-and-FRIDAY-REBUILD.md).
No secrets are committed — the SCIM token was never saved, screenshotted or stored.
