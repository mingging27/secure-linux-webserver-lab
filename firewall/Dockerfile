FROM debian:bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends iptables iproute2 openssh-server sudo \
 && rm -rf /var/lib/apt/lists/* \
 && mkdir -p /run/sshd \
 && useradd -m -s /bin/bash admin \
 && echo 'admin ALL=(root) /usr/sbin/iptables' > /etc/sudoers.d/admin-iptables \
 && chmod 440 /etc/sudoers.d/admin-iptables

COPY sshd_hardening.conf /etc/ssh/sshd_config.d/10-hardening.conf
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 80 22
ENTRYPOINT ["/entrypoint.sh"]
