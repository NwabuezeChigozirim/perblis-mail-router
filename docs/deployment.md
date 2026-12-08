# Deployment

The project is in early production use after an operator-approved cutover. Review [validation status](validation.md) and its remaining limitations before relying on a new deployment.

Prerequisites are Docker with Compose, TCP port 25 available in both directions, a public IP with suitable reputation, an SMTP hostname with matching A and PTR records, and a valid certificate and key for that hostname. Use a test domain with its own MX record before changing production mail. Check existing firewall, provider and VPS service settings before opening the port.

1. Clone the repository and copy `.env.example` to `.env`. Set `SMTP_HOSTNAME`, `SRS_DOMAIN`, and a space-separated `FORWARD_DOMAINS`. The SRS domain must be separate from every forwarding domain.
2. Copy `config/routes.example` to `config/routes` and replace the example values. Each route is `source destination`. Configure `postmaster` for each domain.
3. Set `TLS_CERT_FILE` and `TLS_KEY_FILE` to a certificate and private key for the SMTP hostname. Store the key in the host secrets home and restrict access to administrators. Set `ROUTER_CONFIG_DIR` to the directory containing the private routes file. Arrange certificate renewal and a Postfix reload.
4. Generate a long random SRS secret in a protected file, set `SRS_SECRET_FILE` to that file, and back it up securely. On a Steward-managed VPS use `steward secret add` and the secrets home. Never place secrets in Git or logs.
5. Run `docker compose config --quiet`, build the image with `docker compose build`, and start the stack with `docker compose up -d` within the host's required resource limits. On a Steward host run builds and test suites through `steward run`. Declare the public port under the host's exposure policy before starting a public listener.
6. Configure DNS following [DNS configuration](dns-configuration.md), then run the checks below against a test domain. In Coolify use a Compose deployment, persist both the queue and SRS state volumes, provide the configuration and secret files on the deployment server, and publish TCP 25 directly. Verify the actual mount paths and port mapping after deployment.

## Required acceptance tests

From an external host test configured and unconfigured RCPT addresses, and verify that an unrelated sender cannot relay to an unrelated destination. Verify that forged SRS addresses are rejected and a genuine SRS bounce returns to its sender. Verify SRS unavailability results in a temporary failure rather than acceptance without rewriting.

Forward messages with plain text, HTML and attachments to Gmail. Inspect headers for original From, DKIM, SPF, SRS return path and TLS. Send a test verification or password-reset message with the account owner's participation. Simulate a destination outage and confirm queueing and retries, restart the container and confirm queued mail persists, and exercise a permanent failure. Review logs and measure resource use. A 250 reply from the router is acceptance into its queue, not proof of final delivery.

Check the real deployment using `docker compose logs`, `docker compose exec postfix postqueue -p`, and Gmail's Show original. Record results for each acceptance criterion before production cutover.

## Coolify

Coolify supports a Compose application sourced from Git, or a user-defined Compose service. Keep the queue and SRS-state volumes persistent and supply the routes, TLS files and SRS secret as protected server-side files. Set the Compose variables for their absolute paths. Publish TCP 25 directly; do not attach the mail protocol to the HTTP proxy. Review the rendered Compose configuration and verify the actual volume mounts and resource limits after deployment. Follow the host's approval, exposure and build policies.

The current production service uses a Compose definition stored in Coolify, with a Git commit as its image build context and a prebuilt local image. It uses `pull_policy: never`; prepare that image on the deployment server before starting or recreating it. A separate local-only Coolify service was tested using a no-cache Git-sourced prebuilt image. Automatic cold builds initiated by Coolify and a Git-managed Compose application have not been verified. A standalone clone and Compose build have also been tested.

Git commit pins identify the source, but the Alpine base tag and package versions can change; record the built image ID and package versions for each deployment, and keep the previous image for rollback.
