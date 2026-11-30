# Gate 07 — Enterprise app assignment deviation (Parts 2–3, Steps 13–19)

**Lab expects:** assign AWS_Balerica_ReadOnly / _Operators / _Admins to the AWS IAM Identity
Center enterprise app, then remove Chewbacca's direct Gate 05 user assignment.

**Blocker:** Tenant is **Microsoft Entra ID Free**. Group-to-app assignment requires Entra ID P1/P2
("Groups are not available for assignment due to your Active Directory plan level").

**What was done instead:**
- *Provisioning scope* (the purpose of Part 2): handled by the Gate 06 scoping filters —
  Scope = All users and groups, Groups filter `displayName REGEX MATCH ^AWS_.*`,
  Users filter `userPrincipalName ENDS_WITH @communitah.info`. All three Balerica groups and
  Chewbacca's Operators membership provisioned successfully (gate07-02a/b/c, gate07-03a/b).
- *Sign-in access* (the purpose of Part 3): Chewbacca's **direct user assignment was kept**
  (gate07-06). Removing it with no group assignment available would trigger Gate 07's stop
  condition "SAML stops working after removing the old direct Enterprise Application assignment".
- Group membership remains the Entra source of truth for AWS authorization (SCIM → Identity
  Center groups → permission sets in Gate 09). App assignment on Free only gates *sign-in*.

With P1/P2 the intended model (group-based app assignment) can be applied by assigning the three
groups and then removing the direct user assignment.
