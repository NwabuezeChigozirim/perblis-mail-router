# Perblis Mail Router

**Development status: early production deployment. Some acceptance checks and operational risks remain; see [validation status](docs/validation.md).**

Postfix receives messages for configured addresses, expands virtual aliases, and delivers to their destinations. PostSRSd rewrites the SMTP envelope sender and verifies bounce addresses. Postfix's queue and PostSRSd's sender-rewrite database are persisted in Docker volumes. There are no user mailboxes. Existing message content and From headers are not intentionally modified.

This repository is designed for Docker Compose and Coolify, with direct TCP port 25. See [deployment](docs/deployment.md), [DNS](docs/dns-configuration.md), and [operations and migration](docs/operations.md), and [troubleshooting](docs/troubleshooting.md).

The runtime image contains Alpine, Postfix and PostSRSd. Configuration and secrets are separate from the image. Supported addresses and destinations use simple `localpart@domain` syntax, one route per line. Catch-all routes and destinations in locally served domains are rejected to reduce loops.

## Verification status

Compose syntax and shell syntax have been checked and the image has been built. Isolated SMTP tests accepted configured recipients, rejected unknown recipients and relay attempts, rejected forged SRS addresses, and delivered HTML and attachments to a local sink. A queued synthetic message survived container recreation and restart, and Postfix retried deferred delivery. Long sender addresses were rewritten and reversed successfully after restart and recreation.

A temporary Coolify deployment received a message from an external email account and forwarded it to Gmail; the operator confirmed the attachment arrived. Gmail also accepted a direct test addressed to the configured production identity. On 2026-12-08, the operator approved an early MX switch after the previous mailbox expired; a message was received through the new production MX, and the operator confirmed it arrived in Gmail. The test service presents a trusted SMTP certificate. See [validation status](docs/validation.md) for what remains unverified. Gmail may still reject or classify forwarded mail as spam when original authentication fails. SRS does not guarantee DMARC alignment.

PostSRSd uses its native SQLite mode to keep rewritten addresses within SMTP length limits. The database holds temporary sender-address mappings, needs backup along with the SRS secret, and is cleaned of expired mappings when PostSRSd starts. Monitor its disk use.

Google recommends preserving DKIM, rewriting the envelope sender, considering spam filtering and using forwarding headers. This prototype does not add forwarding headers, ARC or spam filtering. Assess those omissions against real delivery results before production use. [Gmail forwarding guidance](https://support.google.com/mail/answer/175365?hl=en) and [PostSRSd documentation](https://github.com/roehling/postsrsd).
