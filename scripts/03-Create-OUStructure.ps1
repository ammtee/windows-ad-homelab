<#
.SYNOPSIS
    Step 3: OUs, security groups and a few test users, laid out like a small company.

    lab.local
    ├── Staff
    │   ├── Finance
    │   ├── HR
    │   └── IT
    ├── Computers
    │   ├── Laptops
    │   └── Desktops
    ├── Groups
    ├── Service Accounts
    └── Disabled Users
#>
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
$base = (Get-ADDomain).DistinguishedName

function New-OUIfMissing($Name, $Path) {
    if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$Name'" -SearchBase $Path -SearchScope OneLevel)) {
        New-ADOrganizationalUnit -Name $Name -Path $Path -ProtectedFromAccidentalDeletion $true
        Write-Host "OU  $Name"
    }
}

foreach ($ou in 'Staff', 'Computers', 'Groups', 'Service Accounts', 'Disabled Users') { New-OUIfMissing $ou $base }
foreach ($dept in 'Finance', 'HR', 'IT') { New-OUIfMissing $dept "OU=Staff,$base" }
foreach ($type in 'Laptops', 'Desktops') { New-OUIfMissing $type "OU=Computers,$base" }

$groups = 'GG-Finance', 'GG-HR', 'GG-IT', 'GG-RemoteSupport', 'GG-Printers-Floor2'
foreach ($g in $groups) {
    if (-not (Get-ADGroup -Filter "Name -eq '$g'")) {
        New-ADGroup -Name $g -GroupScope Global -GroupCategory Security -Path "OU=Groups,$base"
        Write-Host "GRP $g"
    }
}

# new computers that join the domain land here instead of the default Computers container
redircmp "OU=Desktops,OU=Computers,$base" | Out-Null

Write-Host "`nNow create users with the onboarding script from it-support-toolkit:"
Write-Host '  .\New-ADUsersFromCsv.ps1 -CsvPath .\new-starters.csv -TicketNumber LAB-001'
