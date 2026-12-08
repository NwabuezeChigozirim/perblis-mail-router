# Validation status

This is a record of development tests, not a guarantee of future delivery. Repeat the checks in the deployment guide for each installation and before a production cutover.

## Observed

- A fresh clone from the public repository built successfully using Docker Compose. A separate no-cache build from the published Git commit succeeded on 2026-12-08 with Alpine 3.23, Postfix 3.10.15 and PostSRSd 2.0.11, and a Coolify Compose service using that prebuilt Git-sourced image passed local SMTP recipient and relay checks. A cold build initiated directly by Coolify was not tested. A separate loopback-only deployment accepted a configured recipient and rejected an unknown recipient and an unrelated relay destination. The temporary Coolify service published SMTP directly on IPv4 TCP 25 with CPU and memory limits.
- A message from an external email account reached Gmail through the test-domain MX; the operator confirmed its attachment arrived. Gmail reported SPF, DKIM, DMARC and ARC pass for that message, confirming the original Gmail DKIM signature survived forwarding in this case. Gmail also reported `dara=fail`; the message was nevertheless delivered, and the impact on future delivery is unknown. The operator confirmed the direct test addressed to the intended production identity arrived in Gmail; its headers showed SPF pass and DMARC pass, with TLS 1.3. That synthetic message had no DKIM signature, so it does not verify preservation of an external sender’s DKIM. On 2026-12-08 the operator approved an early production MX switch after the previous provider expired. After cutover, a message from an external Gmail account reached the router via the production MX and the destination Gmail server accepted it. The operator confirmed the message appeared in the destination Gmail inbox. The operator also confirmed receipt of a real Grok verification code and a password-reset message after the cutover.
- Isolated SMTP checks rejected an unknown recipient, a relay attempt and a forged SRS address. A valid SRS address reversed successfully, including a long sender address after restarts and container recreation. This does not establish end-to-end bounce delivery over the public Internet.
- An isolated test with PostSRSd stopped returned an SMTP 451 temporary rejection. A synthetic permanent delivery failure generated a bounce, and a synthetic incoming SRS bounce was delivered to the original sender through a local sink. These were isolated tests, not public Internet bounce delivery.
- An isolated HTML message and attachment reached a local sink. A synthetic queued message survived recreation and restart, and a deferred delivery was retried.
- Queue and SRS-state archives were created from stopped synthetic volumes, restored into new volumes and started in an isolated router; a configured recipient was accepted. This did not test migration of a live production queue.
- The test SMTP hostname presented a publicly trusted certificate. A host-specific timer checks for certificate updates. A simulated renewal updated a fixture and triggered one reload; an actual certificate renewal and its propagation have not yet been observed.
- On 2026-12-08, the test IP was not listed in Spamhaus ZEN, SpamCop or Barracuda DNS blocklists; their positive control queries succeeded. This does not establish overall sender reputation.
- The test deployment was using roughly 11 MiB of memory in total when idle. Actual resource use varies with traffic and queue size.

## Still required

- Continue testing authentication, sender identity and message content for varied senders. Both a verification email and a password-reset email arrived after cutover.
- A synthetic unsigned null-envelope bounce was accepted and reversed correctly but Gmail rejected its final delivery for missing sender authentication. An SPF record was added for the SMTP HELO hostname; whether this resolves Gmail rejection remains unverified. Test external bounce delivery again and evaluate additional signing if necessary. Real permanent failures remain unverified.
- Continue monitoring DNS and reverse DNS propagation and sender reputation; on 2026-12-08 two public resolvers returned the matching mail hostname and VPS address. IPv6 delivery is not verified; the test service publishes IPv4 only.
- Verify a future certificate renewal end to end and make the live deployment reproducible from the repository. The live Coolify service uses a prebuilt Git-sourced image pinned to a source commit; cold builds started by Coolify and a Git-managed Compose application remain unverified. The current service retains test-named paths and its existing SRS domain.
- Verify delivery after the early production cutover. The expired previous provider rejected recipients and may not be a viable rollback. Re-query current DNS before any further changes.

Google recommends preserving DKIM, handling SPF appropriately and considering forwarding authentication and abuse controls. SRS alone cannot guarantee successful forwarding or DMARC alignment. This implementation does not add ARC or spam filtering; monitor actual delivery and revisit these choices if results warrant it.

## Acceptance criteria

| Requirement | Status and evidence |
| --- | --- |
| Standalone Docker Compose deployment | Passed for a clean checkout and isolated runtime; a no-cache Git build succeeded. |
| Coolify compatibility | Passed for a Compose service using a prebuilt Git-sourced image; an automatic cold build and Git-managed application remain unverified. |
| Configured address forwards to Gmail | Passed for the production address after cutover, including a test after the service update. |
| Multiple addresses may share a destination | Passed through the separate test and production routes to one Gmail account. |
| Routes change without rebuilding | Passed in an isolated runtime: a route was added, accepted, removed and rejected after reload. |
| Verification and password-reset mail arrives | Passed for one Grok verification and one password-reset message; the operator confirmed both. |
| HTML and attachments survive | Passed in a live test with the operator confirming the attachment. |
| Original sender remains identifiable | Passed for a Gmail sender; preserved DKIM also passed for that message. |
| Temporary delivery failures queue and retry | Passed in isolated tests. |
| Queued mail survives restart | Passed with synthetic queued messages and container recreation. |
| Unauthorized relay is rejected | Passed with isolated and live SMTP recipient checks. |
| Unconfigured recipients are rejected | Passed with isolated and live SMTP recipient checks. |
| No user mailbox required | Passed by architecture and operation; no IMAP or POP3 mailbox is deployed. |
| No additional paid dependency under normal conditions | The software and certificates used are free; a VPS and domain are still required and may incur costs. |
| Deployment and migration documented and reproducible | Documentation and standalone deployment are provided; a complete migration to another VPS and real certificate renewal remain unverified; isolated synthetic volume backup and restore passed. |
| No credentials committed | Private deployment configuration and secrets are excluded from Git; this is not a substitute for periodic secret scanning. |
| Scope stays limited to the requested service | Postfix and PostSRSd provide forwarding and the native queue. The operator approved PostSRSd's native SQLite mapping file for long return addresses. |

After the Git-image service update, the existing volumes were retained, SMTP certificate validation and recipient restrictions passed, and the operator confirmed a new external test reached Gmail. The old queue was empty before and after the change.
