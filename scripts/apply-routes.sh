#!/bin/sh
set -eu
# Run inside the postfix container after changing the mounted route file.
awk -v domains="${FORWARD_DOMAINS:?}" -v srs="${SRS_DOMAIN:?}" '
BEGIN {
    n = split(tolower(domains), list, /[ ,]+/)
    for (i = 1; i <= n; i++) allowed[list[i]] = 1
    allowed[tolower(srs)] = 1
}
/^[[:space:]]*(#|$)/ { next }
{
    if (NF != 2 || $1 !~ /^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+$/ || $2 !~ /^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+$/) {
        print "Invalid route at line " NR > "/dev/stderr"; exit 1
    }
    split(tolower($1), source, "@")
    split(tolower($2), target, "@")
    if (!(source[2] in allowed) || source[2] == tolower(srs) || target[2] in allowed) {
        print "Unauthorized source or possible forwarding loop at line " NR > "/dev/stderr"; exit 1
    }
    if (seen[tolower($1)]++) { print "Duplicate source at line " NR > "/dev/stderr"; exit 1 }
    print $1, $2
    count++
}
END { if (!count) { print "At least one route is required" > "/dev/stderr"; exit 1 } }
' /etc/mail-router/routes > /etc/postfix/routes.new
postmap lmdb:/etc/postfix/routes.new
mv /etc/postfix/routes.new /etc/postfix/routes
mv /etc/postfix/routes.new.lmdb /etc/postfix/routes.lmdb
if [ -f /var/spool/postfix/pid/master.pid ]; then postfix reload; fi
