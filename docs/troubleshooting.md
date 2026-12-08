# Troubleshooting

Start with `docker compose logs --tail=200 postfix` and `docker compose exec postfix postqueue -p`; use the correct service and container identifiers in Coolify. Logs contain addresses and IPs. Do not copy message bodies, codes, attachments or secrets into tickets.

- **No SMTP connection in the logs:** check the recipient's live MX, its target A record, the public port 25 listener, provider restrictions and all firewall layers. DNS caches and the sender's retry schedule affect timing. Verify the sender used the intended address.
- **Unknown recipient or relay denied:** verify the configured source address and domains and apply the routes file as described in [operations](operations.md). Rejecting unknown recipients and unrelated destinations is expected.
- **Temporary SMTP failure:** check PostSRSd health, DNS and networking. A 4xx response tells the sender to retry; a message accepted into the queue should appear in `postqueue -p` until delivered or bounced.
- **Queued or deferred delivery:** inspect the queue ID and SMTP response in logs. Verify outbound TCP 25, DNS, IPv4 connectivity, TLS and destination availability. Postfix retries automatically; `postqueue -f` requests a retry. Preserve the queue volume across restarts.
- **Gmail accepted the message but it is missing:** check Spam and Gmail's Show original. Inspect the sender's DKIM and DMARC results and the SRS-domain SPF result. A 250 from Gmail is not proof of inbox placement. Forwarding can fail authentication or be classified as spam even when SRS works.
- **Bounce cannot return to sender:** check the SRS domain MX, PostSRSd status, its original secret, and its persistent mapping database. A valid SRS address must return to the server holding its corresponding mapping. Never replace or delete the secret or database as a first fix.
- **Certificate problems:** inspect the certificate served by SMTP STARTTLS, its hostname and expiration; check the renewal job and whether Postfix reloaded the current files. A valid HTTPS certificate alone does not prove SMTP is using the renewed certificate.
- **Container fails after upgrade:** preserve both state volumes. Inspect logs and configuration, restore the previous image and configuration, and verify queue and SMTP behavior. Do not delete volumes to make a restart succeed.
