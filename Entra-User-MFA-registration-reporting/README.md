# Identify Users Affected by SMS/Voice Authentication Retirement

## Overview

`Get-UsersMFARegistrationDetails.ps1` generates a Microsoft Entra ID report showing the authentication methods registered by each user. It helps identify users who have SMS or voice authentication configured and users who rely exclusively on phone-based methods.

The script:

1. Installs the required Microsoft Graph PowerShell modules when missing.
2. Connects to Microsoft Graph.
3. Requires the `AuditLog.Read.All` Microsoft Graph permission.
4. Retrieves authentication registration details for all users.
5. Creates Boolean columns for each supported authentication method.
6. Flags users with an SMS or voice method using `HasSmsOrVoiceMethod`.
7. Flags users with only phone-based methods using `PhoneOnlyMigrationRisk`.
8. Prints a summary count of users with SMS or voice methods.
9. Disconnects from Microsoft Graph only if the script created the connection.

---

## Prerequisites

The account running the script requires an appropriate Microsoft Entra role, such as:

- Reports Reader
- Security Reader
- Global Reader

The Microsoft Graph connection must include the following permission:

- `AuditLog.Read.All`

---

## Usage

Run the script using the default output directory (`Temp`):

```powershell
.\Get-UsersMFARegistrationDetails.ps1
```

Specify a custom output directory:

```powershell
.\Get-UsersMFARegistrationDetails.ps1 -OutputFolder "C:\Reports"
```

---

## Output Files

### Complete MFA Registration Report

**File name:**

```text
UserMFAState_yyyyMMdd_HHmmss.csv
```

This file contains every user returned by Microsoft Graph and includes:

- User ID, display name, and user principal name
- Administrator status
- Preferred secondary authentication method
- Registration information last-updated date
- A comma-separated list of registered methods
- `HasSmsOrVoiceMethod`: `True` when a mobile, alternate mobile, or office phone is registered
- `PhoneOnlyMigrationRisk`: `True` when the user has phone methods but no other registered method
- Individual `True` / `False` columns for supported methods, including:
  - Microsoft Authenticator
  - Passkeys
  - FIDO2 security keys
  - Windows Hello for Business
  - One-Time Passcode (OTP)
  - Temporary Access Pass (TAP)

---

### Phone-Only Migration Risk Report

**File name:**

```text
UserMFAState_PhoneOnlyRisk_yyyyMMdd_HHmmss.csv
```

This file contains only users whose registered methods consist entirely of:

- Mobile phone
- Alternate mobile phone
- Office phone

These users should receive priority when planning migration away from SMS and voice authentication because the report does not show another registered authentication method for them.

> **Note:** This file is generated only when at least one phone-only user is identified.

---

## Passkey Nudge Impact

Users with `HasSmsOrVoiceMethod` set to `True` can be filtered from the complete report to identify users who have an SMS or voice authentication method registered and may be in scope for the September 1 passkey nudge.

> **Important:** The script reports registration status only. Whether a user is actually shown the passkey nudge depends on several additional factors, including:
>
> - Microsoft Entra authentication method configuration
> - Passkey campaign targeting
> - User exclusions
> - Microsoft rollout conditions

---

## Summary

This script helps organizations:

- Identify users registered for SMS or voice authentication.
- Determine users at risk during migration away from SMS and voice-based MFA.
- Assess readiness for passkey adoption initiatives.
- Support planning for Microsoft's authentication modernization efforts.