FROM debian:13-slim

LABEL org.opencontainers.image.source="https://github.com/StepanElk/elbrus-8c-sdk" \
      org.opencontainers.image.version="v1.1.4-glibc235" \
      org.opencontainers.image.description="Elbrus-8C cross-SDK, LCC 1.29.16, target glibc 2.35"

ENV PATH="/opt/elbrus-sdk/bin:${PATH}" \
    HOME="/tmp" \
    CMAKE_GENERATOR="Ninja"

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bash binutils build-essential ca-certificates cmake curl git libtinfo6 ninja-build pkg-config python3 xz-utils \
 && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    asset=elbrus-8c-sdk-glibc235-release-mode-linux-x86_64.tar.gz; \
    curl -fL --retry 3 -o /tmp/elbrus-sdk.tar.gz \
      "https://github.com/StepanElk/elbrus-8c-sdk/releases/download/v1.1.4-glibc235/${asset}"; \
    printf '%s  %s\n' 8440e880ff170823eecfbd9c6adc3bea10602ed1d121ff3b7c48c06133dd38a3 /tmp/elbrus-sdk.tar.gz | sha256sum -c -; \
    mkdir -p /opt/elbrus-sdk; \
    tar -xzf /tmp/elbrus-sdk.tar.gz -C /opt/elbrus-sdk --strip-components=1 --no-same-owner; \
    rm /tmp/elbrus-sdk.tar.gz; \
    bash /opt/elbrus-sdk/install.sh

WORKDIR /work
ENTRYPOINT ["/opt/elbrus-sdk/bin/elbrus-build"]
CMD ["release", "/work"]
