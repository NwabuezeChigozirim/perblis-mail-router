#!/bin/sh
set -eu

valid_domain() {
    case "$1" in
        ''|.*|*.|*..*|*[!A-Za-z0-9.-]*) return 1 ;;
    esac
    case "$1" in *.*) return 0 ;; *) return 1 ;; esac
}

valid_domain "${SRS_DOMAIN:-}" || { echo 'Invalid SRS_DOMAIN' >&2; exit 1; }

if [ "${ROLE:-}" = postsrsd ]; then
    test -s /run/secrets/srs_secret || { echo 'Missing SRS secret' >&2; exit 1; }
    chown nobody:nobody /var/lib/postsrsd
    chmod 700 /var/lib/postsrsd
    cat > /etc/postsrsd.conf <<CONFIG
srs-domain = "$SRS_DOMAIN"
domains = { "$SRS_DOMAIN" }
socketmap = inet:0.0.0.0:10003
original-envelope = database
envelope-database = "sqlite:./senders.db"
secrets-file = "/run/secrets/srs_secret"
unprivileged-user = "nobody"
chroot-dir = "/var/lib/postsrsd"
syslog = off
CONFIG
    exec postsrsd -C /etc/postsrsd.conf
fi

[ "${ROLE:-}" = postfix ] || { echo 'Invalid ROLE' >&2; exit 1; }
valid_domain "${SMTP_HOSTNAME:-}" || { echo 'Invalid SMTP_HOSTNAME' >&2; exit 1; }
for domain in ${FORWARD_DOMAINS:-}; do
    valid_domain "$domain" || { echo 'Invalid FORWARD_DOMAINS' >&2; exit 1; }
    [ "$domain" != "$SRS_DOMAIN" ] || { echo 'SRS domain must be separate' >&2; exit 1; }
done
[ -n "${FORWARD_DOMAINS:-}" ] || { echo 'Missing FORWARD_DOMAINS' >&2; exit 1; }
test -s /run/mail-router-tls/fullchain.pem
test -s /run/mail-router-tls/privkey.pem

cat > /etc/postfix/main.cf <<CONFIG
compatibility_level = 3.6
myhostname = $SMTP_HOSTNAME
myorigin = \$myhostname
mydestination =
inet_interfaces = all
inet_protocols = all
mynetworks = 127.0.0.0/8 [::1]/128
virtual_alias_domains = $FORWARD_DOMAINS
virtual_alias_maps = lmdb:/etc/postfix/routes
relay_domains = $SRS_DOMAIN
relay_recipient_maps = socketmap:inet:postsrsd:10003:reverse
smtpd_relay_restrictions = reject_unauth_destination
smtpd_reject_unlisted_recipient = yes
sender_canonical_maps = socketmap:inet:postsrsd:10003:forward
sender_canonical_classes = envelope_sender
recipient_canonical_maps = socketmap:inet:postsrsd:10003:reverse
recipient_canonical_classes = envelope_recipient
smtpd_tls_security_level = may
smtpd_tls_cert_file = /run/mail-router-tls/fullchain.pem
smtpd_tls_key_file = /run/mail-router-tls/privkey.pem
smtp_tls_security_level = may
smtp_tls_CAfile = /etc/ssl/certs/ca-certificates.crt
message_size_limit = 26214400
smtpd_client_connection_count_limit = 20
smtpd_client_connection_rate_limit = 60
smtpd_recipient_limit = 100
maximal_queue_lifetime = 5d
bounce_queue_lifetime = 5d
maillog_file = /dev/stdout
CONFIG
if ! grep -q '^postlog[[:space:]]' /etc/postfix/master.cf; then
    echo 'postlog unix-dgram n - n - 1 postlogd' >> /etc/postfix/master.cf
fi
/usr/local/lib/mail-router/apply-routes.sh
newaliases
postfix check
exec postfix start-fg
