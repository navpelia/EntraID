# Requires Microsoft Graph PowerShell SDK
# Required Role:
# Reports Reader, Security Reader, Global Reader, etc.
# Required Graph Permission:
# AuditLog.Read.All
#
# Purpose: Export per-user MFA/authentication method registration details & Identify users relying solely on SMS/Voice methods (which are being retired by Microsoft)

[CmdletBinding()]
param(
    [string]$OutputFolder = "C:\Temp"
)

$RequiredModules = 'Microsoft.Graph.Authentication', 'Microsoft.Graph.Reports'
foreach ($module in $RequiredModules) {
    if (-not (Get-Module -ListAvailable -Name $module)) {
        Write-Host "Installing $module..."
        Install-Module -Name $module -Scope CurrentUser -Force -ErrorAction Stop
    }
}

# Only connect (and later disconnect) if this script initiates the session
$ScriptInitiatedConnection = $false
if (-not (Get-MgContext)) {
    Connect-MgGraph -Scopes "AuditLog.Read.All" -NoWelcome
    $ScriptInitiatedConnection = $true
}

#Verify required Graph scope
$context = Get-MgContext
if ($context.Scopes -notcontains "AuditLog.Read.All") {
    throw "The connected account does not have AuditLog.Read.All consented."
}

if (-not (Test-Path $OutputFolder)) {
    New-Item -ItemType Directory -Path $OutputFolder | Out-Null
}

# Phone-based methods being retired by Microsoft; everything else is treated as a "strong" method
$PhoneMethods = 'mobilePhone', 'alternateMobilePhone', 'officePhone'

# Maps report-friendly column names to the raw Graph method identifiers
$MethodColumns = [ordered]@{
    MobilePhone                         = 'mobilePhone'
    AlternateMobilePhone                = 'alternateMobilePhone'
    OfficePhone                         = 'officePhone'
    Email                               = 'email'
    AppNotification                     = 'microsoftAuthenticatorPush'
    MicrosoftAuthenticatorPasswordless  = 'microsoftAuthenticatorPasswordless'
    SoftwareOneTimePasscode             = 'softwareOneTimePasscode'
    HardwareOneTimePasscode             = 'hardwareOneTimePasscode'
    Fido2                               = 'fido2SecurityKey'
    WindowsHelloForBusiness             = 'windowsHelloForBusiness'
    TemporaryAccessPass                 = 'temporaryAccessPass'
    PassKeyDeviceBoundAuthenticator     = 'passKeyDeviceBoundAuthenticator'
    PassKeyDeviceBoundWindowsHello      = 'passKeyDeviceBoundWindowsHello'
    ExternalAuthMethod                  = 'externalAuthMethod'
}

$MethodSelectProps = foreach ($entry in $MethodColumns.GetEnumerator()) {
    $methodId = $entry.Value
    @{ Name = $entry.Key; Expression = { $_.MethodsRegistered -contains $methodId }.GetNewClosure() }
}

$ComputedProps = @(
    @{ Name = 'MethodsRegisteredList'; Expression = { $_.MethodsRegistered -join ', ' } }
    @{ Name = 'HasSmsOrVoiceMethod'; Expression = { [bool]($_.MethodsRegistered | Where-Object { $_ -in $PhoneMethods }) } }
    @{ Name = 'PhoneOnlyMigrationRisk'; Expression = {
            $hasPhoneMethod = [bool]($_.MethodsRegistered | Where-Object { $_ -in $PhoneMethods })
            $hasOtherMethod = [bool]($_.MethodsRegistered | Where-Object { $_ -notin $PhoneMethods })
            $hasPhoneMethod -and -not $hasOtherMethod
        }
    }
)

$BaseProps = 'Id', 'UserPrincipalName', 'UserDisplayName','IsAdmin',
    'UserPreferredMethodForSecondaryAuthentication', 'LastUpdatedDateTime'

$AllProps = $BaseProps + $ComputedProps + $MethodSelectProps

try {
    $UserMFAState = Get-MgReportAuthenticationMethodUserRegistrationDetail -All -ErrorAction Stop

    $DateStamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $OutputFile = Join-Path $OutputFolder "UserMFAState_$DateStamp.csv"

    $Report = $UserMFAState | Select-Object $AllProps | Sort-Object UserDisplayName
    $Report | Export-Csv -Path $OutputFile -NoTypeInformation -Encoding UTF8

    Write-Host "Report exported to $OutputFile"

    # Highlight users with no non-phone method registered - these need migration attention first
    $AtRiskUsers = $Report | Where-Object { $_.PhoneOnlyMigrationRisk }
    if ($AtRiskUsers) {
        $AtRiskFile = Join-Path $OutputFolder "UserMFAState_PhoneOnlyRisk_$DateStamp.csv"
        $AtRiskUsers | Export-Csv -Path $AtRiskFile -NoTypeInformation -Encoding UTF8
        Write-Host "$($AtRiskUsers.Count) user(s) rely solely on SMS/Voice methods - exported to $AtRiskFile"
    }
    else {
        Write-Host "No users found relying solely on SMS/Voice methods."
    }

    $SmsVoiceCount = ($Report | Where-Object { $_.HasSmsOrVoiceMethod }).Count
    Write-Host "$SmsVoiceCount of $($Report.Count) user(s) have at least one SMS/Voice method registered."
}
catch {
    Write-Error $_
}
finally {
    if ($ScriptInitiatedConnection) {
        Disconnect-MgGraph | Out-Null
    }
}