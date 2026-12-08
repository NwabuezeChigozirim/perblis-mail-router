# Perblis Mail Router

**Development status: unverified prototype. Do not deploy or direct production mail here until the tests below pass.**

Postfix receives messages for configured addresses, expands virtual aliases, and delivers to their destinations. PostSRSd rewrites the SMTP envelope sender and verifies bounce addresses. Postfix's queue and PostSRSd's sender-rewrite database are persisted in Docker volumes. There are no user mailboxes. Existing message content and From headers are not intentionally modified.

This repository is designed for Docker Compose and Coolify, with direct TCP port 25. See [deployment](docs/deployment.md), [DNS](docs/dns-configuration.md), and [operations and migration](docs/operations.md).

The runtime image contains Alpine, Postfix and PostSRSd. Configuration and secrets are separate from the image. Supported addresses and destinations use simple `localpart@domain` syntax, one route per line. Catch-all routes and destinations in locally served domains are rejected to reduce loops.

## Verification status

Compose syntax and shell syntax have been checked and the image has been built. Isolated checks verified that the example routes compile, an unauthorized source domain is rejected, and PostSRSd can rewrite and reverse a synthetic sender address. An isolated SMTP test accepted a configured address, rejected unknown recipients and relay attempts, accepted a valid SRS return address, rejected a forged one, and delivered a synthetic HTML message and attachment to a local sink. A synthetic message survived container recreation and restart, and Postfix retried a deferred message automatically. A synthetic STARTTLS handshake succeeded. A local message reached Gmail, and a message received from an external Google SMTP server was accepted for delivery to Gmail. End-to-end SRS bounce delivery, verification emails and production deployment have not yet been tested. In particular, the interaction between Postfix relay recipient checks and PostSRSd reverse socketmap must be tested before exposure. Gmail may still reject or classify forwarded mail as spam when original authentication fails. SRS does not guarantee DMARC alignment.

PostSRSd uses its native SQLite mode to keep rewritten addresses within SMTP length limits. The database holds temporary sender-address mappings, needs backup along with the SRS secret, and is cleaned of expired mappings when PostSRSd starts. Monitor its disk use.

Google recommends preserving DKIM, rewriting the envelope sender, considering spam filtering and using forwarding headers. This prototype does not add forwarding headers, ARC or spam filtering. Assess those omissions against real delivery results before production use. [Gmail forwarding guidance](https://support.google.com/mail/answer/175365?hl=en) and [PostSRSd documentation](https://github.com/roehling/postsrsd).
