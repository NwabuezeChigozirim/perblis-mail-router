# Validation status

This is a record of development tests, not a guarantee of future delivery. Repeat the checks in the deployment guide for each installation and before a production cutover.

## Observed

- A fresh clone from the public repository built successfully using Docker Compose (with cached image layers). A separate loopback-only deployment accepted a configured recipient and rejected an unknown recipient and an unrelated relay destination. The temporary Coolify service published SMTP directly on IPv4 TCP 25 with CPU and memory limits.
- A message from an external email account reached Gmail through the test-domain MX; the operator confirmed its attachment arrived. Gmail reported SPF, DKIM, DMARC and ARC pass for that message, confirming the original Gmail DKIM signature survived forwarding in this case. Gmail also reported `dara=fail`; the message was nevertheless delivered, and the impact on future delivery is unknown. The operator confirmed the direct test addressed to the intended production identity arrived in Gmail; its headers showed SPF pass and DMARC pass, with TLS 1.3. That synthetic message had no DKIM signature, so it does not verify preservation of an external sender’s DKIM. On 2026-12-08 the operator approved an early production MX switch after the previous provider expired. After cutover, a message from an external Gmail account reached the router via the production MX and the destination Gmail server accepted it. The operator confirmed the message appeared in the destination Gmail inbox. The operator also confirmed receipt of a real Grok verification code after the cutover.
- Isolated SMTP checks rejected an unknown recipient, a relay attempt and a forged SRS address. A valid SRS address reversed successfully, including a long sender address after restarts and container recreation. This does not establish end-to-end bounce delivery over the public Internet.
- An isolated test with PostSRSd stopped returned an SMTP 451 temporary rejection. A synthetic permanent delivery failure generated a bounce, and a synthetic incoming SRS bounce was delivered to the original sender through a local sink. These were isolated tests, not public Internet bounce delivery.
- An isolated HTML message and attachment reached a local sink. A synthetic queued message survived recreation and restart, and a deferred delivery was retried.
- The test SMTP hostname presented a publicly trusted certificate. A host-specific timer checks for certificate updates. A simulated renewal updated a fixture and triggered one reload; an actual certificate renewal and its propagation have not yet been observed.
- On 2026-12-08, the test IP was not listed in Spamhaus ZEN, SpamCop or Barracuda DNS blocklists; their positive control queries succeeded. This does not establish overall sender reputation.
- The test deployment was using roughly 11 MiB of memory in total when idle. Actual resource use varies with traffic and queue size.

## Still required

- Test a real password-reset message and confirm authentication, sender identity and message content for varied senders. A Grok verification email arrived after cutover.
- Test SRS bounce delivery end to end across the public Internet and confirm the behavior of permanent failures with real external systems.
- Continue monitoring DNS and reverse DNS propagation and sender reputation; on 2026-12-08 two public resolvers returned the matching mail hostname and VPS address. IPv6 delivery is not verified; the test service publishes IPv4 only.
- Verify a future certificate renewal end to end and make the live deployment reproducible from the repository. The current Coolify test deployment uses locally built images and temporary settings; it is not the final production deployment.
- Verify delivery after the early production cutover. The expired previous provider rejected recipients and may not be a viable rollback. Re-query current DNS before any further changes.

Google recommends preserving DKIM, handling SPF appropriately and considering forwarding authentication and abuse controls. SRS alone cannot guarantee successful forwarding or DMARC alignment. This implementation does not add ARC or spam filtering; monitor actual delivery and revisit these choices if results warrant it.
