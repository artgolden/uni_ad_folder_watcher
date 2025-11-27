FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        krb5-user \
        cifs-utils \
        keyutils \
        bash \
        ca-certificates \
        iputils-ping \
        procps \
    && rm -rf /var/lib/apt/lists/*

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
COPY move_files.sh /usr/local/bin/move_files.sh
COPY krb5.conf /etc/krb5.conf
RUN chmod +x /usr/local/bin/entrypoint.sh /usr/local/bin/move_files.sh

# Default envs (override at runtime)
ENV SAMBA_SERVER=""
ENV SAMBA_SHARE=""
ENV SAMBA_MOUNT=/mnt/samba
ENV LOCAL_TARGET=/data
ENV SAMBA_SUBDIR=incoming
ENV LOCAL_SUBDIR=incoming
ENV KRB5_PRINCIPAL=""
ENV KRB5_KEYTAB=/secrets/krb5.keytab
ENV KRB5_CONFIG=/etc/krb5.conf
ENV LOOP_INTERVAL=60

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
