<#
.SYNOPSIS
    Step 1 on DC01: static IP, rename, install AD DS + DNS, create the lab.local forest.
    The server reboots twice (after the rename and after promotion). Run it again after
    each reboot; it skips what's already done.
#>
param(
    [string]$ComputerName = 'DC01',
    [string]$IPAddress = '192.168.50.10',
    [int]$PrefixLength = 24,
    [string]$Gateway = '192.168.50.1',
    [string]$DomainName = 'lab.local',
    [string]$NetbiosName = 'LAB'
)
$ErrorActionPreference = 'Stop'

$nic = Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1
if (-not (Get-NetIPAddress -InterfaceIndex $nic.ifIndex -IPAddress $IPAddress -ErrorAction SilentlyContinue)) {
    Write-Host "Setting static IP $IPAddress on $($nic.Name)"
    Remove-NetIPAddress -InterfaceIndex $nic.ifIndex -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
    Remove-NetRoute -InterfaceIndex $nic.ifIndex -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
    New-NetIPAddress -InterfaceIndex $nic.ifIndex -IPAddress $IPAddress -PrefixLength $PrefixLength -DefaultGateway $Gateway | Out-Null
    # a DC points DNS at itself
    Set-DnsClientServerAddress -InterfaceIndex $nic.ifIndex -ServerAddresses 127.0.0.1
}

if ($env:COMPUTERNAME -ne $ComputerName) {
    Write-Host "Renaming to $ComputerName and rebooting. Run this script again afterwards."
    Rename-Computer -NewName $ComputerName -Restart
    return
}

if (-not (Get-WindowsFeature AD-Domain-Services).Installed) {
    Install-WindowsFeature AD-Domain-Services, DNS -IncludeManagementTools | Out-Null
}

try {
    Get-ADDomain -ErrorAction Stop | Out-Null
    Write-Host "Already a domain controller for $((Get-ADDomain).DNSRoot). Next: 02-Configure-DHCP.ps1"
}
catch {
    Write-Host "Promoting to the first DC of $DomainName. You'll be asked for the DSRM password."
    Install-ADDSForest -DomainName $DomainName -DomainNetbiosName $NetbiosName `
        -InstallDns -SafeModeAdministratorPassword (Read-Host 'DSRM password' -AsSecureString) -Force
}
