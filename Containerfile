FROM debian:bookworm-slim

ARG ALIRE_VERSION=2.1.0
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

WORKDIR /workspace
ENTRYPOINT ["alr"]
CMD ["--help"]
