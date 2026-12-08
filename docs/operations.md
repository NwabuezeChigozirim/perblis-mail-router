# Operations and migration

The commands below assume the Compose project directory and environment used for deployment. On Coolify, use the actual project and container identifiers and inspect the persisted volume before taking action.

Edit `config/routes` and apply it with `docker compose exec postfix /usr/local/lib/mail-router/apply-routes.sh`. The script validates the new file before replacing the Postfix map. If validation or reload fails, investigate before sending test messages. Test a new route and verify rejection after removing one. Changing the list of forwarding domains requires updating `.env` and recreating the service.

Use `docker compose logs --tail=200 postfix` for SMTP decisions, queue IDs and delivery outcomes, and `docker compose exec postfix postqueue -p` for queued messages. `docker compose exec postfix postqueue -f` requests a retry of eligible queued mail. Use `docker compose restart postfix` for a restart. Logs include envelope addresses and peer IPs, so restrict access and follow a retention policy. The default Compose logging limits each container to three 10 MB files for Postfix and three 5 MB files for PostSRSd.

For upgrades, back up configuration, SRS secrets, the PostSRSd state volume and queue state. PostSRSd removes expired sender mappings at startup. Monitor its state volume size during long-running operation. Review component release notes and image changes, build the new image, run the acceptance tests on a test deployment, then recreate the service. Confirm the original queue volume is attached and inspect the queue and logs. Preserve the previous image to support rollback.

For migration, set up and test the new server with a distinct SRS domain and its own MX and SPF records. Back up the SRS secret and transfer it securely. Keep the old host and old SRS domain online while cached MX records and SRS return addresses remain in use. Each server must handle bounces for the SRS addresses it creates, because the sender mappings are stored locally. Keep both SRS domains configured until old return addresses expire.

Drain the old queue after its final inbound traffic. Alternatively, stop Postfix and copy the queue with ownership and permissions preserved before attaching the copy to the new host. Do not run two Postfix instances against one queue. Back up the old PostSRSd state volume after the old server has stopped accepting new mail and retain it with the SRS secret. Confirm the queues are empty and delayed bounce handling works before retiring the old server.

Troubleshoot failed delivery using the queue ID and SMTP response in logs. Check DNS, port 25, PTR, TLS, SRS availability, Gmail spam and authentication results. A deferred message is retried by Postfix; a permanent failure generates a non-delivery report when the original envelope sender allows it. Null reverse-path messages cannot receive a bounce, so log monitoring remains necessary.
