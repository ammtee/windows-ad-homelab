<#
.SYNOPSIS
    Step 2 on DC01: DHCP server with one scope for the lab clients.
#>
param(
    [string]$ScopeStart = '192.168.50.100',
    [string]$ScopeEnd = '192.168.50.200',
    [string]$Mask = '255.255.255.0',
    [string]$Router = '192.168.50.1',
    [string]$DnsServer = '192.168.50.10',
    [string]$DomainName = 'lab.local',
    [timespan]$LeaseDuration = '1.00:00:00'
)
$ErrorActionPreference = 'Stop'

if (-not (Get-WindowsFeature DHCP).Installed) { Install-WindowsFeature DHCP -IncludeManagementTools | Out-Null }

# authorise in AD, or the server won't hand out addresses in a domain
$fqdn = "$env:COMPUTERNAME.$DomainName"
if (-not (Get-DhcpServerInDC | Where-Object DnsName -eq $fqdn)) {
    Add-DhcpServerInDC -DnsName $fqdn -IPAddress $DnsServer
}
# tells Server Manager the post-install setup is done
Set-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\ServerManager\Roles\12' -Name ConfigurationState -Value 2

$scopeId = '192.168.50.0'
if (-not (Get-DhcpServerv4Scope -ScopeId $scopeId -ErrorAction SilentlyContinue)) {
    Add-DhcpServerv4Scope -Name 'Lab clients' -StartRange $ScopeStart -EndRange $ScopeEnd `
        -SubnetMask $Mask -LeaseDuration $LeaseDuration -State Active
}
Set-DhcpServerv4OptionValue -ScopeId $scopeId -Router $Router -DnsServer $DnsServer -DnsDomain $DomainName

Get-DhcpServerv4Scope | Format-Table ScopeId, Name, StartRange, EndRange, LeaseDuration, State
Write-Host 'Next: 03-Create-OUStructure.ps1'
