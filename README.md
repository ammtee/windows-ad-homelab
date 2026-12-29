# Windows AD home lab

A small Windows domain on my laptop, built to practise the Active Directory, DNS, DHCP and Group Policy work that comes up on a service desk. Everything runs in Hyper-V (VirtualBox works too) with free evaluation copies of Windows.

## What the lab looks like

```
Hyper-V internal switch "LabNet" 192.168.50.0/24
│
├── DC01   Windows Server 2022 (eval)   192.168.50.10 static
│          AD DS (lab.local), DNS, DHCP (scope .100 to .200)
│
└── CL01   Windows 11 Enterprise (eval) DHCP, joined to lab.local
           RSAT tools, used to test GPOs and the toolkit scripts
```

Optional: a third VM running pfSense as the 192.168.50.1 gateway, if the lab needs internet. Without it the lab is fully isolated, which is fine for everything below.

## Build steps

| Step | Where | Script / action |
|---|---|---|
| 0 | Host | Enable Hyper-V, create an internal switch "LabNet", download the Server 2022 and Windows 11 evaluation ISOs from the Microsoft Evaluation Center |
| 1 | DC01 | `scripts/01-Install-DomainController.ps1`: static IP, rename, AD DS + DNS, new forest `lab.local` |
| 2 | DC01 | `scripts/02-Configure-DHCP.ps1`: install, authorise in AD, scope with router, DNS and domain options |
| 3 | DC01 | `scripts/03-Create-OUStructure.ps1`: OUs, groups, and redirect new computers to the Computers/Desktops OU |
| 4 | DC01 | Create users with `New-ADUsersFromCsv.ps1` from my [it-support-toolkit](https://github.com/ammtee/it-support-toolkit) |
| 5 | DC01 | `scripts/04-Create-GPOs.ps1`: password and lockout policy, screen lock, USB storage block |
| 6 | CL01 | `scripts/05-Join-Client.ps1`: checks DNS points at the DC, then joins the domain |

Each script can be run again safely. It skips what already exists.

## Exercises

Once it's built, these are the tickets I practise on it. Each one matches a KB article in my [service-desk-kb](https://github.com/ammtee/service-desk-kb).

1. Locked-out user. Sign in on CL01 with the wrong password five times. Find the lockout in Event Viewer on DC01 (Security log, Event ID 4740), then unlock and reset with `Reset-UserPassword.ps1`. (KB-001)
2. New starter and leaver. Onboard three users from CSV, sign in as one, then offboard them with `Disable-LeaverAccount.ps1` and check they can't sign in. (KB-006, KB-007)
3. "My policy didn't apply." Move a user between OUs, run `gpupdate /force` and `gpresult /r` on CL01 and explain which GPOs applied and why.
4. DHCP scope full. Shrink the scope to a few addresses, add clients until one gets 169.254.x.x, find the cause with `Test-NetworkHealth.ps1` and the DHCP console, fix it and write it up with the RCA template. (KB-005)
5. Can't join the domain. Point CL01's DNS at 8.8.8.8 and try to join. Read the error, then fix DNS. It's the most common reason a domain join fails.
6. Inventory. Run `Get-PCInventory.ps1` against DC01 and CL01 over WinRM and export to CSV.

## Things that trip people up (so I wrote them down)

- A domain controller should use itself for DNS, and clients should use the DC, never a public DNS server. AD finds the DC through DNS SRV records.
- The DHCP server must be authorised in AD before it hands out addresses.
- Group Policy applies Local, Site, Domain, then OU, and the last one wins unless something is "Enforced".
- `LastLogonTimestamp` only replicates every 9 to 14 days, so it's for stale-account reports, not "when did they log in today".

## Status

- [x] Build scripts written (every file parses in PowerShell 7)
- [ ] Lab built on my laptop
- [ ] Exercises 1 to 6 done, with screenshots in `screenshots/`
