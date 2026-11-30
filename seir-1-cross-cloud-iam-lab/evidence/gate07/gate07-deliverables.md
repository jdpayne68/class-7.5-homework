# Gate 07 Deliverables

| Item | Value |
|---|---|
| Entra Tenant ID | 9f00f448-86e9-4eb7-92f2-32e4c4976458 |
| Identity Store ID | d-9067da39ae |
| AWS_Balerica_ReadOnly — Entra / AWS | 558042f7-13f4-4e74-8e54-895852b1b5db / 14a89478-d041-7085-35e5-ee96ae35c4a7 |
| AWS_Balerica_Operators — Entra / AWS | de96bc91-057f-4135-b9d7-99671abc6583 / e428a468-50e1-7083-e993-c1f9ac3bf791 |
| AWS_Balerica_Admins — Entra / AWS | 505cc58e-3f33-4ecf-8e14-908e570b46e9 / b4289428-d071-7043-7396-209a3f99522a |
| Chewbacca — Entra / AWS | 996667ba-662c-4994-9048-d35d3c8e2b8e / c4c83448-f021-709f-0718-a6750274b34b |
| Operators membership (initial) | a4380428-b0b1-7006-55b3-34b685a51765 — Chewbacca YES in Operators, NO in ReadOnly/Admins |

## Part 9 sync test (Entra change -> AWS change)
- 22:05 Step 33: removed Chewbacca from Entra Operators (Entra false, AWS still True) — gate07-10a
- 22:08:40 automatic 40-min SCIM cycle completed -> AWS False (22:10 check: false/False) — gate07-10c
- Note: group provision-on-demand returned "RedundantExport" (group attributes unchanged); the
  membership delta was applied by the scheduled cycle, not on-demand.
- 22:17 Step 35: restored Chewbacca to Entra Operators (Entra true); synced by the scheduled cycle.
- 23:20 FINAL check: Entra true / AWS True — gate07-10e. Gate 07 final state restored.

Deviation (Entra ID Free, app assignment): see DEVIATION-app-assignment.md.
