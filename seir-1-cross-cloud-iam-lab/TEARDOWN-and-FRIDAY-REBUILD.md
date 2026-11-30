# SEIR-1 Cross-Cloud — Teardown (2026-11-30) and Friday rebuild

## Torn down (billable) — each confirmed by the student
| Resource | ID | Action | When |
|---|---|---|---|
| BALBANK-APP01 (t3.medium) + 30 GB root vol | i-0530122d10265c30a / vol-0fd3eabbcbe893b28 | **Terminated** (volume DeleteOnTermination) | 15:55 CST |
| Managed Microsoft AD corp.balericabank.com (Standard) | d-906666726f | **Deleted** | confirmed gone 15:57:54 CST |

## Kept
| Resource | Why |
|---|---|
| NOT-BALERICA-TEST01 i-0dd6fa60eb3078153 (stopped, 8 GB) | ~$0.02/day; ready as the negative control |
| IAM Identity Center instance ssoins-7223b71a0d1998d6, portal d-9067da39ae | free — **directory connection kept** |
| Entra enterprise app (SAML + SCIM provisioning, PT40M cycle) | free — **directory connection kept** |
| Entra + AWS groups AWS_Balerica_ReadOnly/Operators/Admins, users | free |
| Permission set BalericaBank-Operator + Operators group account assignment | free |
| BalericaLegacyBankEC2Role (+ instance profile), key pair balerica-app01-key | free |
| VPC vpc-0e22b4468daec8759, subnets, IGW, route table, SG sg-0ed69305e39faa866 | free |
| CLI profile `balerica-operator` in ~/.aws/config | local |
| Empty duplicate VPC vpc-0c0f6162316a459d9 (Gate 01 leftover) | free; delete any time if wanted |

Current state of Chewbacca: **removed from Entra AWS_Balerica_Operators** (Gate 12 final state).

## Friday rebuild order (~45–60 min, mostly waiting on AD)
1. **Gate 01** — recreate Managed AD `corp.balericabank.com`, Standard, in VPC vpc-0e22b4468daec8759,
   subnets subnet-0c9dcbacb839ff33d + subnet-095453f0f2ed18b81 (~25–40 min to Active). New directory ID + new DNS IPs.
2. **Gate 02** — launch a new BALBANK-APP01 (Windows, t3.medium) in subnet-0ba5d9751b93d324c, SG sg-0ed69305e39faa866,
   key balerica-app01-key, instance profile BalericaLegacyBankEC2Role; seamless domain join to the new directory.
   (Check `curl https://checkip.amazonaws.com` — SG allows RDP only from <student-home-IP>/32.)
3. **Gate 08 tagging** — re-run `bash gate08-steps01-12.sh` (tags new APP01 + volume) and re-tag the new directory
   (`gate08-steps13-18.sh` uses $DIRECTORY_ID — update lab-vars.env first).
4. Update `lab-vars.env`: DIRECTORY_ID, DS_DNS1/DS_DNS2, DS_SG, INSTANCE_ID.
5. If a positive test is needed again: re-add Chewbacca to Entra AWS_Balerica_Operators and wait for SCIM (≤40 min).
6. Identity Center / SCIM / permission set need **no** rebuild.
