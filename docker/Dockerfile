# Optional image with LDAP and network troubleshooting tools.
# Build: docker build -t nextcloud-swarm:34-apache docker/
# Set NEXTCLOUD_IMAGE=nextcloud-swarm:34-apache in .env

ARG NEXTCLOUD_BASE=nextcloud:34-apache
FROM ${NEXTCLOUD_BASE}

USER root

RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    bind9-dnsutils \
    iproute2 \
    iputils-ping \
    ldap-utils \
    netcat-openbsd \
    nmap \
    telnet \
    traceroute \
 && rm -rf /var/lib/apt/lists/* \
 && mkdir -p /etc/ldap/certs \
 && chown root:www-data /usr/local/etc/php/conf.d \
 && chmod 775 /usr/local/etc/php/conf.d

USER root
