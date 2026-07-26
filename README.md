# Alire Podman container

Alire GNAT binaries are built for glibc, so they do not run on musl-based distros like Alpine Linux.
This container runs `alr` inside Debian/glibc via Podman, usable from any distro with Podman.

## Build image

```sh
podman build -t localhost/alirepod:latest -f Containerfile .
```

## Create persistent Alire volumes

Alire stores downloaded indexes, releases, builds, and toolchains under root's home inside the container.
Use Podman volumes so GNAT/GPRbuild downloads survive container removal.

```sh
podman volume create alire-config
podman volume create alire-share
```

## Check Alire

```sh
podman run --rm \
  -v alire-config:/root/.config/alire \
  -v alire-share:/root/.local/share/alire \
  localhost/alirepod:latest version
```

## Run in current project

```sh
podman run --rm -it \
  -v "$PWD":/workspace:Z \
  -v alire-config:/root/.config/alire \
  -v alire-share:/root/.local/share/alire \
  -w /workspace \
  localhost/alirepod:latest version
```

## Run Alire commands

```sh
podman run --rm -it \
  -v "$PWD":/workspace:Z \
  -v alire-config:/root/.config/alire \
  -v alire-share:/root/.local/share/alire \
  -w /workspace \
  localhost/alirepod:latest build
```

Replace `build` with any `alr` command.

## Run Ada Language Server

The image also includes `ada_language_server` in `PATH`.
Run it through `alr exec` so ALS sees the selected GNAT/GPRbuild toolchain and project environment:

```sh
podman run --rm -i \
  -v "$PWD":/workspace:Z \
  -v alire-config:/root/.config/alire \
  -v alire-share:/root/.local/share/alire \
  -w /workspace \
  localhost/alirepod:latest -n --no-tty exec -- ada_language_server
```

Pass ALS flags after `ada_language_server`:

```sh
podman run --rm -i \
  -v "$PWD":/workspace:Z \
  -v alire-config:/root/.config/alire \
  -v alire-share:/root/.local/share/alire \
  -w /workspace \
  localhost/alirepod:latest -n --no-tty exec -- ada_language_server --trace-file=/tmp/als.log
```

## Host wrapper

Install `~/.local/bin/alr` so container feels like local `alr`:

```sh
mkdir -p ~/.local/bin
cat > ~/.local/bin/alr <<'EOF'
#!/bin/sh
set -eu

image="localhost/alirepod:latest"
config_volume="alire-config"
share_volume="alire-share"
workspace="${PWD:-/workspace}"

tty_flag=""
if [ -t 1 ]; then
  tty_flag="-t"
fi

podman volume inspect "$config_volume" >/dev/null 2>&1 || podman volume create "$config_volume" >/dev/null
podman volume inspect "$share_volume" >/dev/null 2>&1 || podman volume create "$share_volume" >/dev/null

exec podman run --rm -i $tty_flag \
  -v "$workspace:/workspace:Z" \
  -v "$config_volume:/root/.config/alire" \
  -v "$share_volume:/root/.local/share/alire" \
  -w /workspace \
  "$image" "$@"
EOF
chmod +x ~/.local/bin/alr
```

Then use:

```sh
alr version
alr build
alr run
```

## ALS host wrapper

Install `~/.local/bin/als` so editors can launch ALS like a local language server:

```sh
mkdir -p ~/.local/bin
cat > ~/.local/bin/als <<'EOF'
#!/bin/sh
set -eu

image="${ALIREPOD_IMAGE:-localhost/alirepod:latest}"
config_volume="${ALIREPOD_CONFIG_VOLUME:-alire-config}"
share_volume="${ALIREPOD_SHARE_VOLUME:-alire-share}"
workspace="${ALIREPOD_WORKSPACE:-${PWD:-/workspace}}"

podman volume inspect "$config_volume" >/dev/null 2>&1 || podman volume create "$config_volume" >/dev/null
podman volume inspect "$share_volume" >/dev/null 2>&1 || podman volume create "$share_volume" >/dev/null

exec podman run --rm -i \
  -v "$workspace:/workspace:Z" \
  -v "$config_volume:/root/.config/alire" \
  -v "$share_volume:/root/.local/share/alire" \
  -w /workspace \
  "$image" -n --no-tty exec -- ada_language_server "$@"
EOF
chmod +x ~/.local/bin/als
```

Then use:

```sh
als
als --trace-file=/tmp/als.log
```

Editor command: `als`. Extra editor-provided arguments pass through to `ada_language_server`.
