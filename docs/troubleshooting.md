# Troubleshooting

## Console does not open

1. Confirm the controller host is powered on and connected to the network.
2. Confirm UniFi OS Server is installed and running.
3. Use the correct URL: https://<SERVER-IP>:11443.
4. Check whether the host is listening on TCP 11443.

Windows:

~~~powershell
Get-NetTCPConnection -LocalPort 11443 -State Listen -ErrorAction SilentlyContinue
Test-NetConnection <SERVER-IP> -Port 11443
~~~

macOS:

~~~bash
nc -vz 127.0.0.1 11443
nc -vz <SERVER-IP> 11443
~~~

If the port is not listening, open the UniFi OS Server application and inspect its status/logs. A successful installer launch does not necessarily mean the application is ready.

## Devices are not discovered

- Confirm the device has power and a valid IP address.
- Confirm the device and controller are on the intended network.
- Check UDP 10001 for local discovery.
- Remember that broadcast discovery does not normally cross routed VLANs.
- For routed networks, follow Ubiquiti's remote-adoption instructions and verify routing/ACLs.
- Check whether the device is still adopted by another controller.

## Device appears but adoption fails

- Verify TCP 8080 connectivity from the device network to the controller.
- Verify UDP 3478 where required.
- Confirm the controller address is stable and reachable.
- Check for duplicate controller IPs or stale DHCP reservations.
- Review the device's current adoption state before resetting it.

## Port 8080 is already in use

The helper stops before installation if TCP 8080 is already listening. Identify the process first.

Windows:

~~~powershell
Get-NetTCPConnection -LocalPort 8080 -State Listen |
  Select-Object LocalAddress, LocalPort, OwningProcess
Get-Process -Id <PID>
~~~

macOS:

~~~bash
lsof -nP -iTCP:8080 -sTCP:LISTEN
~~~

Do not terminate an unknown process. It may be an existing UniFi Network Server that needs to be backed up and migrated.

## Windows installer validation fails

- Do not bypass Authenticode validation.
- Delete the downloaded installer.
- Check the system clock and internet connection.
- Re-download from the official Ubiquiti software page.
- Confirm the signature status and publisher before running the installer.

## macOS DMG verification fails

- Do not open the disk image.
- Delete the downloaded file and download it again from Ubiquiti.
- If Gatekeeper warns about the application, verify the publisher independently before deciding whether to allow it.
- hdiutil verify checks disk image integrity; it is not a substitute for verifying developer identity/notarization.

## Browser certificate warning

The default local certificate may not be trusted by the browser. Confirm the URL and server IP before continuing. For production environments, configure a trusted certificate through supported UniFi OS settings and the client's DNS/PKI process.

## Host sleeps or becomes unavailable

- Use a dedicated host where possible.
- Keep a Mac connected to power and prevent sleep while it is serving the controller.
- Ubiquiti currently states that UniFi OS Server cannot run as a Windows Service. Do not assume service-based startup.
- If continuous availability is a hard requirement, assess an appropriate dedicated hosting option.

## Useful checks

Windows:

~~~powershell
Get-NetTCPConnection -State Listen |
  Where-Object { $_.LocalPort -in 11443,8080,3478,10001 }
Get-NetFirewallRule -DisplayName 'UniFi OS Server - *'
~~~

macOS:

~~~bash
nc -zv 127.0.0.1 11443
nc -zv 127.0.0.1 8080
~~~

## Escalation information

Collect the following before escalating:

- UniFi OS Server and UniFi Network application versions.
- Host OS version, architecture and hostname.
- Controller IP, device IP and VLAN/subnet.
- Exact error message and timestamp.
- Relevant host firewall and upstream ACL results.
- Whether the device is new, previously adopted or being migrated.
- Recent changes to routing, DHCP, DNS or firewall policy.

Never include passwords, API keys, private certificates or customer secrets in an issue or public repository.
