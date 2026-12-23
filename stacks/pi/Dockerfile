FROM ubuntu:26.04

ENV DEBIAN_FRONTEND=noninteractive

# Pi requires Node.js 22.19 or newer at runtime.
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        fd-find \
        git \
        nodejs \
        npm \
        ripgrep \
        sudo \
        tar \
        xz-utils \
    && ln -s /usr/bin/fdfind /usr/local/bin/fd \
    && rm -rf /var/lib/apt/lists/*

# Ubuntu images already ship uid/gid 1000 as `ubuntu`.
RUN if getent passwd ubuntu >/dev/null; then \
      usermod -l alepez ubuntu \
      && groupmod -n alepez ubuntu \
      && usermod -d /home/alepez -m alepez; \
    else \
      groupadd -g 1000 alepez \
      && useradd -m -u 1000 -g 1000 -d /home/alepez -s /bin/bash alepez; \
    fi \
    && usermod -aG sudo alepez \
    && echo 'alepez ALL=(ALL:ALL) NOPASSWD:ALL' > /etc/sudoers.d/alepez \
    && chmod 0440 /etc/sudoers.d/alepez

COPY entrypoint.sh /usr/local/bin/pi-entrypoint
COPY seed-models.mjs /usr/local/lib/pi-seed-models.mjs
RUN chmod 755 /usr/local/bin/pi-entrypoint

USER alepez
WORKDIR /workspace
ENTRYPOINT ["/usr/local/bin/pi-entrypoint"]
