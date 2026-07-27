FROM debian:bookworm-slim

ARG ALIRE_VERSION=2.1.0
ARG ALS_VERSION=2026.3.202607051
ARG ALS_URL=https://github.com/AdaCore/ada_language_server/releases/download/${ALS_VERSION}/als-${ALS_VERSION}-linux-x64.tar.gz
ARG TARGETARCH

ENV DEBIAN_FRONTEND=noninteractive \
    PATH=/opt/alire/bin:${PATH}

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates \
      curl \
      git \
      make \
      unzip \
      xz-utils \
      tar \
      gpg \
      libc6 \
      libc6-dev \
      libgcc-s1 \
      libstdc++6 \
 && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    case "${TARGETARCH:-}" in \
      amd64|"") alire_arch="x86_64" ;; \
      arm64) alire_arch="aarch64" ;; \
      *) echo "Unsupported TARGETARCH: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    url="https://github.com/alire-project/alire/releases/download/v${ALIRE_VERSION}/alr-${ALIRE_VERSION}-bin-${alire_arch}-linux.zip"; \
    curl -fsSL "$url" -o /tmp/alire.zip; \
    mkdir -p /opt/alire; \
    unzip -q /tmp/alire.zip -d /tmp/alire; \
    find /tmp/alire -type f -name alr -exec install -Dm755 {} /opt/alire/bin/alr \;; \
    rm -rf /tmp/alire /tmp/alire.zip; \
    alr version

RUN set -eux; \
    curl -fsSL "$ALS_URL" -o /tmp/als.tar.gz; \
    mkdir -p /opt/als/bin /tmp/als; \
    tar -xzf /tmp/als.tar.gz -C /tmp/als; \
    find /tmp/als -type f -name ada_language_server -exec install -Dm755 {} /opt/als/bin/ada_language_server \;; \
    rm -rf /tmp/als /tmp/als.tar.gz; \
    /opt/als/bin/ada_language_server --version || true

ENV PATH=/opt/als/bin:${PATH}

WORKDIR /workspace
ENTRYPOINT ["alr"]
CMD ["--help"]
