# **Enforce Tenant Restrictions v2 using Global Secure Access (Windows)**

## 🔍 Overview

Tenant Restrictions v2 (**Universal Tenant Restrictions**) let you control which external tenants users can sign in to from corporate devices and networks.
When enforced using the Global Secure Access (GSA) client on Windows, TRv2:

- ✅ Uses a default deny / allow-list model
- ✅ Blocks personal Microsoft accounts and unauthorized tenants
- ✅ Applies across all browsers and Entra‑integrated apps
- ✅ Requires no proxy or extra licensing (included in E5)



🤖 Summary
- Tenant Restrictions v2 are configured in Microsoft Entra but only enforced once the GSA client signals them. Without enforcement, policies do nothing.


🧠 How enforcement works (important distinction)

| Stage | What happens |
|------|-------------|
| **Configured** | Tenant Restrictions v2 policies exist in **Cross-tenant access settings** |
| **Enforced** | GSA client tags Microsoft Entra ID & Graph traffic with TRv2 headers |
| **Result** | Unauthorized external tenant sign-ins are blocked |


⚠️ Important
Tenant Restrictions v2 do NOT take effect until enforcement is enabled via Global Secure Access.



## ✅ Prerequisites

| Requirement | Notes |
|------------|------|
| Microsoft 365 E5 | Global Secure Access included |
| Roles | Global Secure Access Administrator + Security Administrator |
| Windows devices | Windows 10 or 11 |
| GSA client | Installed and running |
| Tenant Restrictions v2 | Default + partner policies configured |
| GSA FQDNs & IP Address | Whitelist FQDNs & IPs + No TLS inspection |

- FQDN and IP addresses where the Global Secure Access service receives traffic - https://learn.microsoft.com/en-us/entra/global-secure-access/reference-points-of-presence#fqdn-and-ip-addresses-where-the-global-secure-access-service-receives-traffic

- Global Secure Access (GSA) client deployed to target Windows devices that will enforce the restrictions (the GSA client is supported on Windows 10/11; ensure the device is Azure AD joined/registered). If the GSA client isn’t already installed on the device, download it from the Global Secure Access section of Entra admin center and install it (requires local admin rights).
  
- Microsoft Traffic Forwarding profile enabled in Global Secure Access for the users/devices you plan to enforce the policy on. The Microsoft traffic profile ensures that login traffic (to Azure AD, Microsoft 365, etc.) is tunnelled via the GSA client, which is required for Tenant Restrictions to work. In the Entra admin center, go to Global Secure Access > Connect > Traffic forwarding, enable the Microsoft traffic profile, and assign it to your test user or a pilot group.

<img width="480" height="652" alt="image" src="https://github.com/user-attachments/assets/6dab6915-f6a2-4796-b7f6-b5e2854efebc" />

---

### 🛠️ Step 1 — Configure Tenant Restrictions v2 (policy only)
\
📍 Microsoft Entra admin center
Identity > External Identities > Cross-tenant access settings

**Configure default policy (deny by default)**

1. Open Default settings
2. Under Tenant restrictions, select Edit
3. Set:
	- External users and groups → Block access
	- External applications → Block access
4. Save

| 📌 This blocks all external tenants unless explicitly allowed.

<img width="707" height="325" alt="image" src="https://github.com/user-attachments/assets/fe3da2eb-9ed3-43e5-992b-7b57f8a358fc" />


---

### ➕ **(Optional) Allow a partner tenant**

1. In Organizational settings, select Add organization
2. Search by tenant domain or tenant ID
3. Open the organization and override Tenant restrictions
4. Set Allow access (all apps or selected apps)
5. Save

---

### 🛠️ Step 2 — Enable enforcement with Global Secure Access
📍 Microsoft Entra admin center
Global Secure Access > Settings > Session management

1. Open Universal Tenant Restrictions
2. Turn ON:\
   Enable Tenant Restrictions for Microsoft Entra ID and Microsoft Graph

| ✅ This is the enforcement switch

<img width="1008" height="653" alt="image" src="https://github.com/user-attachments/assets/78757b05-27ab-4abb-8b7a-266170f19429" />

---

### 🧪 Step 3 — Validate behavior (Windows + GSA client)
Expected results

| Scenario | Result |
|-------|--------|
| Sign in with blocked external tenant | ❌ Blocked |
| Sign in with personal Microsoft account | ❌ Blocked |
| Sign in with allowed partner tenant | ✅ Allowed |
| Sign in to home tenant | ✅ Allowed |


User error message example\
|“Access is blocked. Your IT department has restricted which organizations can be accessed.”

---

👥 User impact & safeguards
User impact

- External tenant sign-ins blocked on GSA-protected Windows devices
- Clear sign-in error shown
- No impact to home-tenant access

🔐 Break-glass guidance

- Maintain at least one admin account or device NOT using GSA
- Do not include break-glass accounts in GSA traffic profiles

---

🔄 Rollback (emergency)\
📍 Global Secure Access > Settings > Session management

- Turn OFF\
	Universal Tenant Restrictions within the Session Management page

|⚠️ Policies remain configured but are no longer enforced
