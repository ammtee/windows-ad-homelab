<#
.SYNOPSIS
    Step 4: three Group Policy Objects that cover the usual service desk questions.
      - LAB-Password-Policy (domain level): length 12, lockout after 5 tries for 15 min
      - LAB-Staff-Desktop (Staff OU): lock screen after 10 min, mapped S: drive
      - LAB-Block-USB-Storage (Staff OU): deny removable storage
#>
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory, GroupPolicy
$domain = Get-ADDomain
$base = $domain.DistinguishedName

# Password and lockout live in the Default Domain Policy for domain accounts
Set-ADDefaultDomainPasswordPolicy -Identity $domain.DNSRoot -MinPasswordLength 12 -ComplexityEnabled $true `
    -LockoutThreshold 5 -LockoutDuration '00:15:00' -LockoutObservationWindow '00:15:00' -MaxPasswordAge '90.00:00:00'
Write-Host 'Domain password policy: 12 chars, complexity, lockout 5 tries / 15 min'

function New-LinkedGpo($Name, $Target) {
    $gpo = Get-GPO -Name $Name -ErrorAction SilentlyContinue
    if (-not $gpo) { $gpo = New-GPO -Name $Name }
    if ((Get-GPInheritance -Target $Target).GpoLinks.DisplayName -notcontains $Name) {
        New-GPLink -Name $Name -Target $Target | Out-Null
    }
    $gpo
}

$staff = "OU=Staff,$base"
New-LinkedGpo 'LAB-Staff-Desktop' $staff | Out-Null
# screen saver with password after 600 seconds
$key = 'HKCU\Software\Policies\Microsoft\Windows\Control Panel\Desktop'
Set-GPRegistryValue -Name 'LAB-Staff-Desktop' -Key $key -ValueName ScreenSaveActive -Type String -Value '1' | Out-Null
Set-GPRegistryValue -Name 'LAB-Staff-Desktop' -Key $key -ValueName ScreenSaverIsSecure -Type String -Value '1' | Out-Null
Set-GPRegistryValue -Name 'LAB-Staff-Desktop' -Key $key -ValueName ScreenSaveTimeOut -Type String -Value '600' | Out-Null
Write-Host 'LAB-Staff-Desktop: lock after 10 minutes. Add the S: drive map in GPMC (User Config > Preferences > Drive Maps).'

New-LinkedGpo 'LAB-Block-USB-Storage' $staff | Out-Null
Set-GPRegistryValue -Name 'LAB-Block-USB-Storage' `
    -Key 'HKLM\Software\Policies\Microsoft\Windows\RemovableStorageDevices' `
    -ValueName Deny_All -Type DWord -Value 1 | Out-Null
Write-Host 'LAB-Block-USB-Storage: removable storage denied'

Write-Host "`nOn a client: gpupdate /force, then gpresult /r to see which GPOs applied."
