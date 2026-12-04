# Basalt release archive on the CUDA 13 runtime (the archive is built with CUDA 13.0.2).
ARG CUDA_TAG=13.0.2
FROM nvidia/cuda:${CUDA_TAG}-runtime-ubuntu24.04

# "latest" resolves the newest GitHub release at build time. Pin a release with
# --build-arg BASALT_VERSION=0.6.2 when a reproducible image is needed.
ARG BASALT_VERSION=latest

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl python3 python3-venv \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt
RUN set -eu; \
    version="$BASALT_VERSION"; \
    if [ "$version" = "latest" ]; then \
      version="$(curl -fsSL -o /dev/null -w '%{redirect_url}' https://github.com/jesdga95/basalt/releases/latest)"; \
      version="${version##*/tag/v}"; \
    fi; \
    case "$version" in \
      ''|*/*) echo "Could not resolve the latest Basalt release" >&2; exit 1 ;; \
    esac; \
    echo "Installing Basalt $version"; \
    curl -fsSL "https://github.com/jesdga95/basalt/releases/download/v${version}/basalt-v${version}-linux-x64.tar.gz" \
      | tar -xz \
    && mv "basalt-v${version}-linux-x64" basalt

# The archive's bin/basalt uses the venv at <archive>/.venv, so it must sit at this exact path.
RUN python3 -m venv /opt/basalt/.venv \
    && /opt/basalt/.venv/bin/pip install --no-cache-dir -r /opt/basalt/requirements.txt

ENV HOME=/data \
    PYTHONUNBUFFERED=1 \
    PATH=/opt/basalt/bin:$PATH

EXPOSE 8080
ENTRYPOINT ["basalt", "serve", "--config", "/data/basalt_config.json", "--host", "0.0.0.0"]
