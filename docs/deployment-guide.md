# Client Deployment Guide

## 1. Scope and preparation

This guide covers a self-hosted UniFi OS Server used to manage compatible UniFi Network devices at a client site.

Before installation, confirm:

- The client has selected a dedicated, supported host that can remain online.
- The intended devices are not already managed by another controller or Cloud Gateway.
- The client has an approved management VLAN/subnet and firewall policy.
- A responsible client administrator owns the UI account and recovery process.
- A maintenance window and backup/rollback plan are agreed.

UniFi OS Server is the management platform. It does not replace the site's router, firewall, DHCP, DNS or switching infrastructure.

## 2. Example logical topology

Adapt VLAN IDs, subnets and firewall policy to the client's existing network. Do not copy example addressing into production without checking for conflicts.

~~~mermaid
flowchart TB
    ISP[Internet / ISP]
    FW[Client Firewall / Router]
    SW[Managed Core Switch]
    MGMT[Management VLAN]
    CTRL[UniFi OS Server Host]
    DEV[UniFi Access Points]
    EDGE[UniFi Switches]
    ADMIN[Administrator Workstation]
    ISP --> FW
    FW --> SW
    SW --> MGMT
    MGMT --> CTRL
    SW --> DEV
    SW --> EDGE
    ADMIN --> FW
    ADMIN -. HTTPS management .-> CTRL
~~~

Design principles:
- Prefer wired Ethernet for the controller host.
- Place the host in a documented management network with a DHCP reservation or approved static IP.
- Permit only required management traffic from administrator networks.
- Permit device-to-controller traffic from device management networks.
- Do not expose the controller's management interface directly to the public Internet.
- Use internal DNS naming where available.

## 3. Host preparation

1. Confirm OS version and CPU architecture.
2. Confirm at least 20 GB free disk space for the helper's pre-flight check.
3. Confirm stable wired network connectivity.
4. Check for an existing UniFi Network Server or other process using TCP 8080 / 11143.
5. If migrating an existing controller, export a backup and document the current version and site ownership.
6. Confirm endpoint protection and host firewall policies will not block the installer or application.

Ubiquiti's published baseline lists 2 GB RAM minimum. Allocate additional memory where practical, especially if the host runs other workloads.

## 4. Install

### Windows

Run PowerShell as Administrator:

~~~powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\install-unifi-windows.ps1
~~~

The script selects the x64 or ARM64 package, downloads it from Ubiquiti, validates the Authenticode signature and launches the installer. If validation fails, stop and investigate rather than bypassing the check.

### macOS

Run as the normal logged-in user:

~~~bash
bash ./scripts/install-unifi-mac.sh
~~~

The script selects the Intel or Apple Silicon DMG and verifies the disk image before opening it. Gatekeeper remains an important publisher check; do not override a warning unless the downloaded application has been independently verified.

## 5. Initial configuration

1. Open the local console at https://<SERVER-IP>:11143.
2. Verify the IP address belongs to the intended client host.
3. Complete the setup wizard.
4. Use the client's approved UI account and MFA policy.
5. Configure remote access only if the client has approved it.
6. Review console name, time zone, update policy and certificate settings.
7. Set or confirm a stable management address.
8. Export an initial backup and store it in the client's approved backup location.

The browser may display a certificate warning when using the default certificate. Confirm the destination before proceeding. For production, configure a trusted certificate where the client's DNS and PKI arrangements support it.

## 6. Device adoption

1. Confirm the UniFi device has a valid IP address, gateway and DNS settings.
2. Confirm the device can reach the controller over the required network paths.
3. Open the UniFi Network application and check whether the device appears for adoption.
4. Adopt one test device first.
5. Verify the device provisions successfully and remains connected.
6. Continue with the remaining access points and switches in an agreed sequence.
7. Validate client Wi-Fi, VLAN assignment, roaming and management reachability.

Standard inform endpoint:

~~~text
http://<SERVER-IP>:8080/inform
~~~

For a device on a different subnet, use Ubiquiti's documented remote-adoption workflow. Inter-VLAN routing and firewall rules must permit the relevant traffic. Layer-2 discovery does not automatically cross VLAN boundaries.

## 7. Validation checklist

- [ ] Console reachable from the approved administrator network.
- [ ] Host IP reservation / static configuration documented.
- [ ] Correct client site and owner account configured.
- [ ] Test access point adopted and provisioned.
- [ ] Test switch adopted and provisioned, if applicable.
- [ ] Wireless SSIDs and VLANs match the approved design.
- [ ] Guest access is isolated as intended.
- [ ] Management access is restricted to approved networks.
- [ ] Backup exported and recovery location recorded.
- [ ] Host restart / application restart behavior tested.
- [ ] Monitoring and maintenance responsibility assigned.
- [ ] Client handover completed.

## 8. Handover record

Record these items in the client's approved documentation system:

| Item | Value to record |
|---|---|
| Client / site | Approved site name |
| Controller host | Hostname and hardware |
| OS / architecture | Exact OS version and CPU architecture |
| UniFi OS Server | Installed version |
| Management address | Reserved IP and internal DNS name |
| Management URL | https://<SERVER-IP>:11143 |
| Inform URL | http://<SERVER-IP>:8080/inform |
| Managed devices | Inventory and device names |
| Network paths | Management VLAN and permitted source networks |
| Backup | Location, date and restore owner |
| Credentials | Reference to approved password vault entry; never record passwords here |
| Support owner | Client contact and support process |

## 9. Operations and lifecycle

- Keep the host online. If the controller becomes unavailable, already provisioned devices generally continue forwarding with their last configuration, but management and new provisioning are unavailable.
- Review UniFi OS Server and UniFi Network application updates on a planned schedule.
- Back up before upgrades and material configuration changes.
- Test restore procedures periodically.
- Review local firewall rules and remote access permissions.
- Monitor disk space, host health and application availability.
- Plan a supported migration if the client later moves to a CloudKey, Cloud Gateway or another controller host.

Ubiquiti currently states that UniFi OS Server cannot run as a Windows Service. Do not design a Windows deployment that depends on service-based startup. For macOS, ensure the host does not sleep and that the application remains available.

## 10. Rollback

Before deployment, agree on the rollback owner and change window. If installation or adoption fails:

1. Stop further device adoption or provisioning.
2. Preserve logs and note the exact error and time.
3. Restore the prior controller only using a compatible backup and supported migration procedure.
4. Do not factory-reset devices as a first troubleshooting step.
5. Confirm the previous management platform is reachable before moving devices back.
6. Record the outcome and update the client documentation.
