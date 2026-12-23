# `pi`

Disposable [Pi](https://pi.dev/) coding-agent container. It runs against the
directory where `stacks` is invoked, then removes the container when the
session exits.

## Run

From a project directory:

```sh
stacks pi
stacks --profile=foo pi
```

The current directory is mounted read-write at `/workspace`. Files created or
edited by Pi stay in the project directory and retain your host ownership.

The container user `alepez` has passwordless `sudo`.

The first run installs Pi with the official installer into the persisted home
directory. Later runs reuse that install.

The container joins the existing `shai-ap_default` network and reaches the
running `shai-ap-ollama-1` container as `http://ollama:11434`. Pi does not
discover Ollama models by itself, so the first start writes
`~/.pi/agent/models.json` with the models Ollama has pulled at that moment.
Verify or select a model with:

```sh
stacks pi --list-models ollama
stacks pi --model ollama/<model>
```

After pulling new Ollama models, add them to `models.json` or delete the file
so the next start regenerates it.

No port is published and the stack never starts a background service.

## Persistent agent state

The container home is the host directory:

```text
~/.local/share/stacks/pi/<profile>/home/
```

That includes the managed Pi install (`~/.pi/agent/install`, linked from
`~/.local/bin/pi` inside the container), credentials, settings, `models.json`,
sessions, and caches.

For API providers, copy `.env.example` to
`~/.dotfiles-private/stacks/pi.env` and add only the keys you use, or run
`/login` inside Pi. Do not commit that file.

## Update

Rebuild the Ubuntu image when apt packages change:

```sh
stacks pi build --pull --no-cache
```

To update Pi itself, run the official updater inside a disposable container,
or remove `~/.local/share/stacks/pi/<profile>/home/.local/bin/pi` so the next start
reinstalls it.

```sh
stacks pi update
```
