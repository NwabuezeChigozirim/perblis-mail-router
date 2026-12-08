# Operations and migration

These commands assume you are in the repository directory with the deployment's `.env`. On Coolify, use the actual project and container identifiers and inspect the persisted volumes before taking action. Message logs contain envelope addresses, IP addresses and delivery status, but not message bodies; restrict access to them. The default logging limits each container to three 10 MB files for Postfix and three 5 MB files for PostSRSd.

## Routes and delivery

Edit the private routes file specified by `ROUTER_CONFIG_DIR` and apply it without rebuilding:

```sh
docker compose exec postfix /usr/local/lib/mail-router/apply-routes.sh
```

The script validates the new file before replacing the Postfix map. Test a new route and verify rejection after removing one. Changing `FORWARD_DOMAINS` requires updating `.env` and recreating the service. Back up the current routes file before editing. A destination must not be in any locally served or SRS domain.

```sh
docker compose logs --tail=200 postfix
docker compose exec postfix postqueue -p
docker compose exec postfix postqueue -f
```

The last command requests a retry of eligible queued mail. Use `docker compose restart postfix` when a restart is necessary. A deferred message is retried by Postfix; a permanent failure generates a non-delivery report when the original envelope sender allows it. Null reverse-path messages cannot receive a bounce, so review logs for permanent failures. An SMTP 250 from Gmail means Gmail accepted the message, not that it is in the inbox.

## Upgrade

Before upgrading, record the current image identifiers, back up configuration, SRS secrets and both state volumes, and inspect the queue. Read component release notes, build the new image, and run the acceptance tests on a test deployment. Recreate the service with the existing volumes attached, then inspect the queue and logs and send an external test. Keep the previous image and configuration available for rollback. Never use `docker compose down -v`: it deletes persistent volumes.

## Migration to another VPS

1. Provision the new VPS, install Docker and Compose, and check its inbound and outbound TCP 25, firewall, public IP, hostname and PTR. Clone this repository and configure it as described in [deployment](deployment.md).
2. Give the new instance a **different SRS domain**, its own MX and SPF records, a trusted TLS certificate, and a securely transferred copy of the SRS secret. Configure the same receiving routes. Test against a separate test domain before changing the production MX. The new SRS database starts separately; each server must handle bounces for the SRS addresses it created.
3. Prepare the DNS change and record the old MX records and TTL for rollback. After explicit approval, switch the production MX. Keep both servers and both SRS domains online while senders and resolvers transition. Check delivery and both queues; wait for the old server's final inbound traffic and drain its queue.
4. Keep the old host and old SRS domain available for delayed bounces for the full validity of its SRS return addresses. Back up its SRS state and secret securely. If moving queued mail instead of draining it, stop Postfix on the old host before copying the queue; preserve file ownership and permissions, attach the restored volume to one Postfix instance only, and verify delivery. Never run two instances against the same queue.
5. Retire the old server only after the queues are drained and outstanding bounce addresses have expired. Confirm the new server's logs, queue, TLS renewal and delivery from an external sender.

### Backing up state volumes

Perform this during a planned maintenance window: stopping both containers temporarily prevents the router from accepting mail, and senders must retry. Do not copy a live SQLite database using filesystem tools. Back up the queue and SRS state together with the SRS secret and private route configuration; store the resulting files securely because queued mail and sender mappings are sensitive. Record the actual volume names before stopping, since Coolify may use different names from standalone Compose.

For standalone Compose, first print the volume names and substitute them for `QUEUE_VOLUME` and `SRS_VOLUME` below. Replace `BACKUP_DIR` with an absolute, access-controlled directory outside the repository. On a Steward-managed host, follow its secrets and resource policies; do not put secret keys or SRS secrets outside the designated secrets home.

```sh
docker inspect "$(docker compose ps -q postfix)" --format '{{range .Mounts}}{{if eq .Destination "/var/spool/postfix"}}{{.Name}}{{end}}{{end}}'
docker inspect "$(docker compose ps -q postsrsd)" --format '{{range .Mounts}}{{if eq .Destination "/var/lib/postsrsd"}}{{.Name}}{{end}}{{end}}'
docker compose stop postfix postsrsd
docker run --rm --network none --cpus 0.25 --memory 128m --pids-limit 50 \
  -v QUEUE_VOLUME:/source:ro -v BACKUP_DIR:/backup alpine:3.23 \
  tar -C /source -cpf /backup/queue.tar .
docker run --rm --network none --cpus 0.25 --memory 128m --pids-limit 50 \
  -v SRS_VOLUME:/source:ro -v BACKUP_DIR:/backup alpine:3.23 \
  tar -C /source -cpf /backup/srs-state.tar .
docker compose start postsrsd postfix
```

Postfix may leave Unix socket files in the queue volume even after it stops. `tar` can report that it ignored these sockets; Postfix recreates them on startup. If a backup command fails for another reason, start the services again and investigate; do not proceed with an incomplete backup. Verify the archive contents and protect the archives before transferring or storing them. Test restoration into **new, empty** volumes on a separate deployment, preserving numeric ownership. `tar -xpf` run as root in a bounded helper container can restore an archive into the target volume. Verify the restored service and never overwrite a live queue or SRS database. Docker volume and archive access may contain message data.

PostSRSd removes expired sender mappings at startup. Monitor its state volume size during long-running operation.
