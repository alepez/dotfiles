#!/bin/sh
set -eu

export PATH="${HOME}/.local/bin:${PATH}"

if [ ! -x "${HOME}/.local/bin/pi" ]; then
  echo "pi: installing into ${HOME}/.pi/agent" >&2
  mkdir -p "${HOME}/.local/bin"
  # Without a controlling terminal the installer skips its prompts.
  curl -fsSL https://pi.dev/install.sh | setsid -w sh
fi

models="${HOME}/.pi/agent/models.json"
if [ ! -e "$models" ]; then
  node /usr/local/lib/pi-seed-models.mjs "$models" \
    || echo "pi: could not seed Ollama models into ${models}" >&2
fi

exec "${HOME}/.local/bin/pi" "$@"
