# Firewall and Network Port Reference

Use this as a planning checklist, not as a blanket instruction to open every port. Confirm exact requirements against Ubiquiti's current documentation and the features enabled at the client site.

## Core ports

| Port | Protocol | Purpose | Typical direction |
|---|---|---|---|
| 11143 | TCP | UniFi OS Server local web interface | Administrator network → controller |
| 8080 | TCP | Device inform / Network application communication | UniFi devices → controller |
| 3478 | UDP | STUN | UniFi devices ↔ controller |
| 10001 | UDP | Layer-2 device discovery | Local device network ↔ controller |

The UniFi OS Server web console uses TCP **11143**. TCP 8080 is used for device inform. Do not substitute legacy Network Server UI ports without checking the product/version.

## Optional feature ports

| Port | Protocol | Feature | Deployment note |
|---|---|---|---|
| 6789 | TCP | UniFi mobile speed test | Allow only if used |
| 8444 | TCP | Captive portal | Required for applicable guest portal flows |
| 8880–8882 | TCP | Guest portal / redirect-related functions | Confirm exact feature and version |
| 5514 | UDP | Remote syslog | Allow only when the client uses the relevant syslog function |

The Windows helper creates optional host rules for these feature ports on Domain and Private profiles. Remove or disable rules for features the client does not use. The helper does not create upstream router or inter-VLAN firewall rules.

## Network policy guidance

| Source | Destination | Service | Policy |
|---|---|---|---|
| Approved admin subnet | Controller host | TCP 11143 | Allow |
| UniFi device management subnet(s) | Controller host | TCP 8080 | Allow |
| UniFi device management subnet(s) | Controller host | UDP 3478 | Allow where required |
| Local device VLAN(s) | Controller host / discovery scope | UDP 10001 | Allow where required for local discovery |
| Other client networks | Controller host | Any | Deny unless explicitly required |
| Internet / untrusted networks | Controller host | TCP 11143 | Deny direct inbound exposure |

These are policy intents, not a complete vendor port matrix. Depending on enabled functions, adoption mode, device types and software version, additional ports or return paths may be required. Review the official documentation before production deployment.

## VLAN and discovery notes

- UDP broadcast discovery is generally limited to the local Layer-2 segment and does not automatically traverse routed VLANs.
- For devices on other subnets, configure routing and ACLs for the supported remote-adoption method.
- Ensure the controller host has a stable address. DHCP reservation is generally easier to maintain than an undocumented static address.
- Do not place the controller in a guest network.
- Avoid broad any-to-any rules between user, guest, server and device management VLANs.

## Host firewall behavior

The Windows helper creates inbound rules scoped to the Domain and Private profiles. It does not enable rules on the Public profile.

Review the generated rules:

~~~powershell
Get-NetFirewallRule -DisplayName 'UniFi OS Server - *' |
  Format-Table DisplayName, Enabled, Profile, Direction, Action
~~~

Inspect the associated port filters:

~~~powershell
Get-NetFirewallRule -DisplayName 'UniFi OS Server - *' |
  Get-NetFirewallPortFilter |
  Format-Table Protocol, LocalPort, RemotePort
~~~

Remove the helper-created rules:

~~~powershell
Get-NetFirewallRule -DisplayName 'UniFi OS Server - *' |
  Remove-NetFirewallRule
~~~

## Official reference

- [Ubiquiti – Self-Hosting UniFi](https://help.ui.com/hc/en-us/articles/34210126298775-Self-Hosting-UniFi)
- [Ubiquiti – UniFi OS Server downloads](https://ui.com/download/software/unifi-os-server)
