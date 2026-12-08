# DNS and network

Use distinct names for the SMTP host, SRS envelope domain and forwarded domains. Replace documentation addresses with actual values.

- Create `mail.example.net` A pointing to the VPS IPv4 address and publish `v=spf1 ip4:YOUR_VPS_IPV4 -all` as its SPF record for the SMTP HELO identity. Add AAAA and an `ip6` SPF mechanism only when IPv6 connectivity, reverse DNS and policy have been validated.
- Point the forwarded domain's MX to `mail.example.net` with an appropriate preference. An MX target must resolve to an address record.
- Create an MX for `srs.example.net` pointing to the SMTP host so remote non-delivery reports can reach the router. Publish `v=spf1 ip4:YOUR_VPS_IPV4 -all` as the SRS domain's single SPF record. Add an `ip6` mechanism only after IPv6 is properly configured and tested.
- Set the VPS IPv4 PTR to `mail.example.net` through the VPS provider and confirm the hostname's A record points back to the same address. Repeat for IPv6 if used.
- Open inbound and outbound TCP 25 through every relevant firewall and provider policy. Configure SMTP TLS with a valid certificate for the SMTP hostname.

The original sending domain's DKIM signatures should remain intact. SRS changes the SMTP envelope sender and does not by itself align the original From domain for DMARC. Inspect Gmail's authentication results. DNS for other services and existing SPF mechanisms must be preserved during migration. Do not add a second SPF TXT record at the same name.

Before the operator-approved early cutover on 2026-12-08, perblis.com MX pointed to `mx1.spacemail.com` and `mx2.spacemail.com`, both with preference 0, and its SPF included `spf.spacemail.com`. Disconnecting the expired service removed its product-managed DNS records, including the apex SPF record. The operator confirmed that the domain does not currently send direct mail, so the apex SPF record was set to `v=spf1 -all` on 2026-12-08. Before enabling any direct sending service, update that single SPF record to authorize all legitimate senders and configure its DKIM and DMARC alignment. The router uses its separate SRS domain SPF. Re-query the current DNS state before changes. Production MX changes require explicit approval.
