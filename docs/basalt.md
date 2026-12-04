Back to [README](../README.md)

# Basalt

Basalt serves `.basalt` models on NVIDIA GPUs with an OpenAI-compatible API.
Project: [jesdga95/basalt](https://github.com/jesdga95/basalt)

## Requirements

Basalt is installed from the newest release of its project at build time. `update.sh --git` builds it from source instead. The release image downloads that release; nothing is compiled.

| Item | Need |
|---|---|
| GPU | RTX 50 series (Blackwell) |
| Driver | 580 or newer |
| Software | Docker with the [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html) |
| Disk | 21 GB for the 27B model |
| RAM | Enough for the part of the model that does not fit on the GPU |

> [!WARNING]
> Basalt does not run on older GPUs.

## Setup

1. Download a model into `inference/basalt/models/`:

   ```bash
   hf download jesdga/Qwen3.8-27B-Basalt Qwen3.8-27B-QUASAR-NVFP4.basalt --local-dir models
   ```

2. Create the config. Copy `inference/basalt/basalt_config.json.example` to `inference/basalt/basalt_config.json` (`setup.sh` does this). Set the model name. Keep the server port at 8080.

3. Set the API key. It is stored in `inference/basalt/api_key` (`setup.sh` creates it). The server reads this file. The key is not in the config.

4. Build and start:

   ```bash
   docker compose -f inference/basalt/docker-compose.yaml up -d --build
   ```

   The first build downloads the release and installs its Python packages.

5. Check the server. Replace `<key>` with your API key:

   ```bash
   curl http://localhost:8081/v1/models -H "Authorization: Bearer <key>"
   ```

## Config keys

| Key | What it does |
|---|---|
| `model` | Model path inside the container, such as `/models/...` |
| `alias` | Name the API reports for the model |
| `kv` | Storage type for the KV cache. For the 27B model: `fp16` or `int8`. `int8` uses about half the memory |
| `max-context` | Longest context in tokens. Default: 8192. The KV cache grows with it |
| `server.port` | Port inside the container. Keep `8080` |

To change the host port, set `BASALT_PORT` in `inference/basalt/.env`. `setup.sh` writes it from `setup.conf`. Do not edit `docker-compose.yaml`.

## Several models

Basalt can list more than one model. Only one model is loaded at a time.

- A request's `model` picks the model, by its `alias`.
- A request for another model ends the loaded model and starts the new one.
- Clients wait during a swap.
- The first entry loads at start.

```json
{
  "models": [
    {
      "alias": "qwen3.8-27b",
      "model": "/models/Qwen3.8-27B-QUASAR-NVFP4.basalt",
      "kv": "int8",
      "max-context": 32768
    },
    {
      "alias": "inkling-2-mini",
      "model": "/models/Inkling-2-Mini-NVFP4-MX8.basalt",
      "max-context": 32768
    }
  ],
  "server": {
    "port": 8080
  }
}
```

## Version

The image is built from one of two sources, recorded in `inference/basalt/.env` as `BASALT_DOCKERFILE`:

- `Dockerfile` (default) installs a release archive. `BASALT_VERSION` defaults to `latest`, and the build resolves that to the newest GitHub release.
- `Dockerfile.git` clones the repository, checks out `BASALT_GIT_REF`, and compiles it.

To pin a release, set `BASALT_VERSION` in the environment when building, for example `BASALT_VERSION=0.6.2 docker compose build`, or change the default in `inference/basalt/Dockerfile`.

`docker compose build` reuses cached image layers, so it can keep an older release. To pick up a new one, run `update.sh`, which rebuilds without the cache.

## Git builds

`update.sh --git` builds from the repository instead of a release archive:

```bash
./update.sh --git            # main
./update.sh --git v0.6.2     # a tag, branch or full commit
./update.sh                  # keep the recorded source
./update.sh --release        # back to the release archive
```

The build compiles the engine on the CUDA devel image, so it takes longer and needs more disk than the release image. `BASALT_GIT_REF` picks the ref and `BASALT_GIT_REPO` defaults to the project repository.

By default the build compiles every model Basalt ships. `--model` limits it to the ones you need, which makes the build faster and smaller:

```bash
./update.sh --git --model qwen4exp               # one model
./update.sh --git --model qwen4exp,deepseek41    # several models
./update.sh --git --model all                    # every model (default)
./update.sh --model-list                         # print the available models
```

The choice is stored as `BASALT_MODELS` in `.env`, so a later `./update.sh` keeps it. `--model` only applies to git builds.

## Update

```bash
cd inference/basalt
./update.sh
docker compose up -d
```

`update.sh` rebuilds the image from the recorded source. `docker compose up -d` then starts it.

## Links

- [Basalt repository](https://github.com/jesdga95/basalt)
- [Basalt configuration docs](https://github.com/jesdga95/basalt/blob/main/docs/configuration/index.md)
