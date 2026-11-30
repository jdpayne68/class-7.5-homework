# Gate 06 — Provisioning scope deviation (Steps 24–26)

**Lab expects:** Scope = "Sync only assigned users and groups", with group
`AWS_SCIM_Gate06_Test` assigned to the AWS IAM Identity Center enterprise app.

**Blocker:** Tenant license is **Microsoft Entra ID Free**. Entra returns
"Groups are not available for assignment due to your Active Directory plan level"
— group-to-app assignment requires Entra ID P1/P2.

**What was done instead (same small blast radius):**
- Scope by assignment: **All users and groups**
- Users attribute filter: `userPrincipalName ENDS_WITH @communitah.info`
  (in scope: chewbacca@communitah.info, scimtest@communitah.info only)
- Groups attribute filter: `displayName REGEX MATCH ^AWS_.*`
  (in scope: AWS_SCIM_Gate06_Test, later AWS_Balerica_* ; excludes GCP_Admins)
- Accidental deletion prevention ON, threshold 10; failure email notifications ON.

Tenant at the time: 6 users, 5 groups. Evidence: gate06-07 (original default scope),
gate06-11a..e (filters + final scope).

Lab domain `balerica-ai.org` replaced with the student's verified domain `communitah.info`.
