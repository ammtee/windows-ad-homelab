<#
.SYNOPSIS
    Run on the Windows 11 client VM: checks DNS points at the DC, then joins lab.local.
#>
param(
    [string]$DomainName = 'lab.local',
    [string]$DcAddress = '192.168.50.10',
    [string]$OUPath
)
$ErrorActionPreference = 'Stop'

$dns = (Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object ServerAddresses).ServerAddresses
if ($dns -notcontains $DcAddress) {
    Write-Warning "DNS servers are '$($dns -join ', ')'. The client must use the DC ($DcAddress) for DNS or the join fails with 'domain could not be contacted'. Check the DHCP scope options."
    return
}

Resolve-DnsName "_ldap._tcp.dc._msdcs.$DomainName" -Type SRV | Select-Object -First 1 | Format-Table NameTarget, Port
$params = @{ DomainName = $DomainName; Credential = (Get-Credential -Message "Domain admin for $DomainName"); Restart = $true }
if ($OUPath) { $params.OUPath = $OUPath }
Add-Computer @params
