# `pi`

Disposable [Pi](https://pi.dev/) coding-agent container. It runs against the
directory where `stacks` is invoked, then removes the container when the
session exits.

## Run

From a project directory:

```sh
stacks pi
stacks --profile=foo pi
stacks pi --profile=foo
stacks pi -- --help
```

The current directory is mounted read-write at `/workspace`. Files created or
edited by Pi stay in the project directory and retain your host ownership.

The container user `alepez` has passwordless `sudo`.

The first run installs Pi with the official installer into the persisted home
directory. Later runs reuse that install.

No port is published and the stack never starts a background service.

## Persistent agent state

The container home is the host directory:

```text
~/.local/share/stacks/pi/<profile>/home/
```

That includes the managed Pi install (`~/.pi/agent/install`, linked from
`~/.local/bin/pi` inside the container), credentials, settings, sessions, and
caches.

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
