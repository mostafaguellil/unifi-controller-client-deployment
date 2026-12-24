# UniFi OS Server – Client Deployment

**Author:** Mostafa GUELLIL  
**Project:** N2SID Solutions – Client Network Deployment  
**Target release:** UniFi OS Server 6.0.24  
**Platforms:** Windows 10+ (x64 / ARM64), macOS 13.1+ (Intel / Apple Silicon)

A repeatable toolkit for deploying a self-hosted UniFi OS Server in small-business and client network environments.

> **Web console:** This deployment uses TCP **11443** for the UniFi OS Server web interface and TCP **8080** for device inform. Confirm the listening port on the installed release before applying firewall rules.

## Included

- Windows PowerShell installer helper with architecture detection and Authenticode validation.
- macOS installer helper with architecture detection and DMG integrity verification.
- Client deployment, network placement, adoption and handover guidance.
- Firewall port reference and troubleshooting checklist.
- Generic logical deployment diagram.

## Repository layout

~~~text
.
├── scripts/
│   ├── install-unifi-windows.ps1
│   └── install-unifi-mac.sh
├── docs/
│   ├── deployment-guide.md
│   ├── firewall-and-ports.md
│   └── troubleshooting.md
└── README.md
~~~

## Requirements

| Component | Baseline |
|---|---|
| Windows | Windows 10 or later; Windows Server 2022 is listed by Ubiquiti |
| macOS | macOS 13.1 or later |
| CPU | x86-64 or ARM64 |
| RAM | 2 GB minimum; 4 GB+ recommended for a small client site |
| Storage | Ubiquiti lists 10 GB free; scripts check for 20 GB |
| Network | Wired Ethernet recommended; reserve the host IP in DHCP |
| Privileges | Administrator on Windows; standard user on macOS |

Check current requirements before production use: [Ubiquiti – Self-Hosting UniFi](https://help.ui.com/hc/en-us/articles/34210126298775-Self-Hosting-UniFi).

## Quick start

### Windows

Open PowerShell as Administrator from the repository directory:

~~~powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\install-unifi-windows.ps1
~~~

The helper downloads the pinned release, validates its Authenticode signature, launches the installer and creates inbound firewall rules on Domain/Private profiles.

### macOS

Run from Terminal as the logged-in user. Do not use sudo:

~~~bash
bash ./scripts/install-unifi-mac.sh
~~~

The helper selects the Intel or Apple Silicon disk image, verifies its integrity, opens the installer and checks the local web port.

## Deployment result

The screenshot below records the lab deployment running on an Ubuntu ARM64 virtual machine. It shows UniFi OS Server 6.0.24 and Network application 10.6.109 online, with no access points adopted yet.

![UniFi OS Server dashboard on Ubuntu ARM64](docs/images/unifi-os-server-dashboard.webp)

**Lab host:** Ubuntu ARM64  
**UniFi OS Server:** 6.0.24  
**Network application:** 10.6.109  
**Dashboard address shown:** 172.16.179.148:11443 (private lab address)

## After installation

1. Open https://<SERVER-IP>:11443 from an approved client network.
2. Confirm the destination IP belongs to the intended server before accepting the initial certificate warning.
3. Complete the setup wizard and configure the client's approved UI account/MFA.
4. Reserve the server address in DHCP or configure a documented static address.
5. Adopt a test device, validate provisioning, then continue with the remaining devices.
6. Export a backup and document the site owner, management address, software version and recovery process.

Device inform URL:

~~~text
http://<SERVER-IP>:8080/inform
~~~

For devices on another VLAN/subnet, use Ubiquiti's documented remote-adoption procedure and permit the required routed traffic. A controller URL alone does not bypass network segmentation.

## Operational notes

- Ubiquiti currently states that UniFi OS Server cannot run as a Windows Service. Plan for the host and application to remain available.
- Keep a macOS host awake and connected to power if it is acting as a permanent controller.
- Back up an existing UniFi Network Server before migration and close the legacy server before installing UniFi OS Server.
- Do not use this host to manage devices already managed by another UniFi Network application or a Cloud Gateway.
- UniFi OS Server does not replace the site's router, firewall, DHCP, DNS or switching infrastructure. It does not host Protect, Access, Talk or Connect.
- The scripts configure host firewall rules only. They do not configure VLAN routing, upstream ACLs, DHCP, DNS or switch ports.
- Test on a lab machine and review every change against the client's security policy before production use.

## Documentation

- [Client deployment guide](docs/deployment-guide.md)
- [Firewall and ports](docs/firewall-and-ports.md)
- [Troubleshooting](docs/troubleshooting.md)

## Official references

- [Ubiquiti – Self-Hosting UniFi](https://help.ui.com/hc/en-us/articles/34210126298775-Self-Hosting-UniFi)
- [Ubiquiti – UniFi OS Server downloads](https://ui.com/download/software/unifi-os-server)

## Disclaimer

Independent deployment helper maintained for demonstration and client implementation purposes. UniFi and Ubiquiti are trademarks of Ubiquiti Inc. This repository is not affiliated with or endorsed by Ubiquiti. Installer URLs and requirements can change; verify the official release before production use.
