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
