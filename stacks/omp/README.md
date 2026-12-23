# `omp`

Disposable [Oh My Pi](https://omp.sh/) coding-agent container. It runs against
the directory where `stacks` is invoked, then removes the container when the
session exits.

## Run

From a project directory:

```sh
stacks omp
stacks --profile=foo omp
```

The current directory is mounted read-write at `/workspace`. Files created or
edited by Oh My Pi stay in the project directory and retain your host ownership.

The first run installs `omp` with the official installer into the persisted
home directory. Later runs reuse that binary.

The container joins the existing `shai-ap_default` network and reaches the
running `shai-ap-ollama-1` container as `http://ollama:11434`. Verify discovery
or select a model with:

```sh
stacks omp models ollama
stacks omp --model ollama/<model>
```

No port is published and the stack never starts a background service.

## Persistent agent state

The container home is the host directory:

```text
~/.local/share/stacks/omp/<profile>/home/
```

That includes the installed `omp` binary (`~/.local/bin/omp` inside the
container), credentials, settings, sessions, and caches.

For API providers, copy `.env.example` to
`~/.dotfiles-private/stacks/omp.env` and add only the keys you use. Do not
commit that file.

## Update

Rebuild the Ubuntu image when apt packages change:

```sh
stacks omp build --pull --no-cache
```

To update `omp` itself, run the official updater inside a disposable container,
or remove `~/.local/share/stacks/omp/<profile>/home/.local/bin/omp` so the next start
reinstalls it.

```sh
stacks omp update
```
