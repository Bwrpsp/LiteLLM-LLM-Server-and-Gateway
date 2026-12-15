# syntax=docker/dockerfile:1
ARG CUDA_TAG=13.0.2

FROM nvidia/cuda:${CUDA_TAG}-runtime-ubuntu24.04 AS builder

ARG BASALT_VERSION=latest

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl python3 python3-venv

WORKDIR /opt
# Resolve the newest release when BASALT_VERSION is "latest".
RUN set -eu; \
    version="$BASALT_VERSION"; \
    if [ "$version" = "latest" ]; then \
      version="$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/jesdga95/basalt/releases/latest)"; \
      version="${version##*/tag/v}"; \
    fi; \
    case "$version" in \
      ''|*/*) echo "Could not resolve the latest Basalt release" >&2; exit 1 ;; \
    esac; \
    echo "Installing Basalt $version"; \
    curl -fsSL "https://github.com/jesdga95/basalt/releases/download/v${version}/basalt-v${version}-linux-x64.tar.gz" \
      | tar -xz \
    && mv "basalt-v${version}-linux-x64" basalt

# bin/basalt loads the venv from this exact path.
RUN --mount=type=cache,target=/root/.cache/pip \
    python3 -m venv /opt/basalt/.venv \
    && /opt/basalt/.venv/bin/pip install -r /opt/basalt/requirements.txt

FROM nvidia/cuda:${CUDA_TAG}-runtime-ubuntu24.04

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates python3

WORKDIR /opt/basalt
COPY --from=builder /opt/basalt /opt/basalt

ENV HOME=/data \
    PYTHONUNBUFFERED=1 \
    PATH=/opt/basalt/bin:$PATH

EXPOSE 8080
ENTRYPOINT ["basalt", "serve", "--config", "/data/basalt_config.json", "--host", "0.0.0.0"]
