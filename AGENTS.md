# Agent context

This repository is a small SMTP forwarder using Postfix and PostSRSd. It is in early production use; check docs/validation.md for passing and outstanding acceptance tests before changes. Preserve message content, queue state, SRS state and SRS secrets. Do not turn it into a mailbox service.

Never commit real routes, certificates, keys or secret values. Follow the deployment host's Steward policy and resource limits. Inspect existing infrastructure and exposure declarations before publishing TCP 25. Never change production MX records without explicit operator approval. Validate relay restrictions, unknown recipients, SRS bounce handling and queue persistence after relevant changes, and report any untested behavior.
