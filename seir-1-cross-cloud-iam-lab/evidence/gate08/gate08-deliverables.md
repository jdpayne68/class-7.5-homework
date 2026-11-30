# Gate 08 — Tag the Balerica Bank AWS Estate — Deliverables

Account 390402551087 · Region us-east-1 · 2026-11-30

Canonical tags: `Project=BalericaBank` · `Environment=SEIR` · `Application=BalericaLegacyBank`

## Positive resource
| Field | Value |
|---|---|
| Name | BALBANK-APP01 |
| Instance ID | i-0530122d10265c30a |
| Tags | Project=BalericaBank, Environment=SEIR, Application=BalericaLegacyBank (Name tag preserved) |
| State | running |

## Control (negative) resource — Option B, created for this lab
| Field | Value |
|---|---|
| Name | NOT-BALERICA-TEST01 |
| Instance ID | i-0dd6fa60eb3078153 (t3.micro, Amazon Linux 2023) |
| Location | **default VPC** vpc-0104bbda10ae7683f, subnet-023294df264a00f08 — deliberately *outside* the Balerica VPC |
| Tags | Project=OtherProject, Environment=SEIR, Application=ControlResource |
| Root volume | vol-05b5a031513ae3d99 (same OtherProject tags) |
| State | stopped (sufficient for Gate 11 negative test) |

## Balerica resource inventory
| Type | Name | ID | Dedicated/Shared | Reason |
|---|---|---|---|---|
| EC2 | BALBANK-APP01 | i-0530122d10265c30a | Dedicated | Primary Balerica app server |
| EBS | APP01 root | vol-0fd3eabbcbe893b28 | Dedicated | Attached only to APP01 |
| VPC | balerica-bank-vpc | vpc-0e22b4468daec8759 | Dedicated | Only APP01 + Balerica Managed AD ENIs inside |
| Subnet | APP01 subnet | subnet-0ba5d9751b93d324c | Dedicated | Only APP01's ENI |
| Subnet | AD subnet A | subnet-095453f0f2ed18b81 | Dedicated | Only Balerica Managed AD ENI |
| Subnet | AD subnet B | subnet-0c9dcbacb839ff33d | Dedicated | Only Balerica Managed AD ENI |
| Security group | APP01 SG | sg-0ed69305e39faa866 | Dedicated | Used only by APP01 |
| Internet gateway | balerica-igw | igw-08de277d4490f1569 | Dedicated | Attached only to the Balerica VPC |
| Directory Service | corp.balericabank.com | d-906666726f | Dedicated | Balerica Managed AD (supporting infrastructure) |
| ENIs + SG (AD-owned) | AD controllers | eni-066d696e124886a16, eni-06fe3ced041ea362c, sg-0b50177bfdee21e18 | Dedicated | Tags propagated automatically by Directory Service from d-906666726f |
| VPC | balerica-bank-vpc (duplicate) | vpc-0c0f6162316a459d9 | Dedicated (empty) | Pre-existing Project/Environment tags from an earlier Gate 01 attempt; no subnets/ENIs; free; flagged for teardown review. Not given Application tag. |

## Inventoried and NOT tagged (not Balerica)
| Service | Result |
|---|---|
| S3 | 6 buckets (3-tier-web-app-jdp, hermes-memory-offhost-prod-2026, jps-lr-demo-bucket, regulacloud-tfstate-…, terraform-state-jdp, terraform-state-jdpayne) — all personal/other projects → **not tagged** |
| Lambda | none |
| Secrets Manager | none (metadata only checked; no values read) |
| RDS | none |
| DynamoDB | none |

No shared infrastructure was labelled Balerica-owned.

## Understanding checks
- Tags do not grant anything by themselves — they matter only when an IAM policy condition (`aws:ResourceTag/Project`) uses them.
- `ec2:Start/Stop/RebootInstances` support tag conditions; most `ec2:Describe*` require `Resource="*"`, so Operators will *see* NOT-BALERICA-TEST01 but must be *denied* start/stop on it.
- `Project` is an authorization boundary, so Operators must not get `ec2:CreateTags`/`DeleteTags` — otherwise they could retag OtherProject → BalericaBank and cross the boundary.

## Evidence
| File | Shows |
|---|---|
| gate08-01a-app01-tags.png | Steps 1–7: identity, APP01 tags before/after (Screenshot 1) |
| gate08-01b-ebs-tags.png | Steps 8–9: EBS volume tags |
| gate08-01c-network-dedicated-tags.png | Steps 10–12: dedicated-check + VPC/subnet/SG tags |
| gate08-02a-inventory.png | Steps 13–17: tagged resources, S3, Lambda, Secrets |
| gate08-02b-inventory-db-directory.png | Step 18 + Managed AD tags |
| gate08-03a-control-created-positive-cli.png | Control created/stopped, control tags (Screenshot 2), APP01 CLI (Screenshot 3) |
| gate08-03b-negative-cli-inventory.png | Control CLI (Screenshot 4), Steps 22–23 inventory (Screenshot 5) |
