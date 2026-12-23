# `template`

Copy this directory when adding a personal stack:

```sh
cp -a ~/.dotfiles/stacks/template ~/.dotfiles/stacks/<name>
```

Then rename the Compose project and data paths from `template` to `<name>`,
replace the example service, and copy `.env.example` to
`~/.dotfiles-private/stacks/<name>.env`.

## Data

Persistent files belong in:

```text
~/.local/share/stacks/template/data/
```

This example writes nothing important. Real stacks should document every
bind-mount path that needs backup.

## Lifecycle

This template is a short-lived example (`restart: "no"`). Start it only to
verify the layout:

```sh
stacks template up -d
stacks template ps
stacks template down

`stacks template` runs the matching service once and removes the container on
exit.
```
