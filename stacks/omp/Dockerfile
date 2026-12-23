FROM ubuntu:26.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        fd-find \
        git \
        ripgrep \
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
    fi

COPY entrypoint.sh /usr/local/bin/omp-entrypoint
RUN chmod 755 /usr/local/bin/omp-entrypoint

USER alepez
WORKDIR /workspace
ENTRYPOINT ["/usr/local/bin/omp-entrypoint"]
