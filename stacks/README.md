# Stacks

Personal everyday services live here as independent Docker Compose projects.
Project stacks (app repos, devcontainers) stay in those repositories.

## Layout

```text
~/.dotfiles/stacks/
  README.md
  <name>/
    compose.yaml
    .env.example
    README.md

~/.local/share/stacks/
  <name>/
    ... persistent bind-mount data ...

~/.dotfiles-private/stacks/
  <name>.env
```

- Commit stack definitions (`compose.yaml`, `.env.example`, `README.md`).
- Keep mutable data in `~/.local/share/stacks/<name>/`. Create named bind-mount
  directories as your user; `stacks` also creates host paths it finds in
  `compose.yaml` under that directory.
- Keep passwords, tokens, and site-specific values in `~/.dotfiles-private/stacks/<name>.env`.
- Do not commit `.env` files or private env files.

Copy `template/` when adding a service. Give each stack an explicit Compose
project name (`name: <name>`) matching the directory. Names must start with a
letter or number.

Keep an application and its database or cache in the same stack when they share
a lifecycle. Use `restart: unless-stopped` only for services that should stay up
after login or reboot.

## Everyday commands

Link `~/.local/bin/stacks` from `tracked`, then:

```sh
stacks                         # list stacks
stacks <name>                  # docker compose run --rm <name>
stacks <name> <args...>        # same, with arguments forwarded to the service
stacks <name> up -d
stacks <name> ps
stacks <name> logs -f
stacks <name> pull
stacks <name> down
```

`stacks <name>` runs the Compose service whose name matches the stack, then
removes the container on exit. Extra arguments that are not Compose commands
are forwarded to that service. Long-running services still use `up -d`.

The wrapper:

1. Resolves `~/.dotfiles/stacks/<name>/`.
2. Creates `~/.local/share/stacks/<name>/` if needed.
3. Loads `~/.dotfiles-private/stacks/<name>.env` when that file exists.
4. Invokes `docker compose` with project name `<name>`.
5. Defaults to `run --rm <name>` unless the next argument is a Compose command.

## Bootstrap on a new machine

```sh
mkdir -p ~/.local/share/stacks ~/.dotfiles-private/stacks
ln -s ~/.dotfiles/home/.local/bin/stacks ~/.local/bin/stacks
```

Copy each needed `.env.example` to the private env path and fill in real values.

## Updates

```sh
stacks <name> pull
stacks <name> up -d
stacks <name> logs -f
```

Inspect logs and the running containers before pruning unused images.

## Backup

Back up:

- `~/.local/share/stacks/`
- `~/.dotfiles-private/stacks/`

The Compose files in this repository are enough to recreate containers; they
do not contain the data or secrets.
