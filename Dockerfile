FROM alpine:3.23

RUN apk add --no-cache postfix postsrsd ca-certificates \
    && mkdir -p /var/lib/postsrsd /etc/mail-router

COPY scripts/ /usr/local/lib/mail-router/
RUN chmod 755 /usr/local/lib/mail-router/*.sh

ENTRYPOINT ["/usr/local/lib/mail-router/start.sh"]
