# Operations and migration

The commands below assume the Compose project directory and environment used for deployment. On Coolify, use the actual project and container identifiers and inspect the persisted volume before taking action.

Edit `config/routes` and apply it with `docker compose exec postfix /usr/local/lib/mail-router/apply-routes.sh`. The script validates the new file before replacing the Postfix map. If validation or reload fails, investigate before sending test messages. Test a new route and verify rejection after removing one. Changing the list of forwarding domains requires updating `.env` and recreating the service.

Use `docker compose logs --tail=200 postfix` for SMTP decisions, queue IDs and delivery outcomes, and `docker compose exec postfix postqueue -p` for queued messages. `docker compose exec postfix postqueue -f` requests a retry of eligible queued mail. Use `docker compose restart postfix` for a restart. Logs include envelope addresses and peer IPs, so restrict access and follow a retention policy. The default Compose logging limits each container to three 10 MB files for Postfix and three 5 MB files for PostSRSd.

For upgrades, back up configuration, SRS secrets and queue state. Review component release notes and image changes, build the new image, run the acceptance tests on a test deployment, then recreate the service. Confirm the original queue volume is attached and inspect the queue and logs. Preserve the previous image to support rollback.

For migration, set up and test the new server and its DNS and PTR. Back up the SRS secret and transfer it securely so old rewritten addresses can still be verified. Keep the old host receiving cached-MX traffic while the new MX propagates. Let the old queue drain, or stop Postfix and copy its queue with ownership and permissions preserved before attaching the copy to the new host. Never mount or run the same queue concurrently from two Postfix instances. Confirm both queues are empty before retiring the old host. Keep the old SRS domain, its MX and secret available through the validity window of outstanding rewritten addresses. Test delayed bounces and rollback before decommissioning.

Troubleshoot failed delivery using the queue ID and SMTP response in logs. Check DNS, port 25, PTR, TLS, SRS availability, Gmail spam and authentication results. A deferred message is retried by Postfix; a permanent failure generates a non-delivery report when the original envelope sender allows it. Null reverse-path messages cannot receive a bounce, so log monitoring remains necessary.
