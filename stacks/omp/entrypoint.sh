#!/bin/sh
set -eu

export PATH="${HOME}/.local/bin:${PATH}"

if [ ! -x "${HOME}/.local/bin/omp" ]; then
  echo "omp: installing into ${HOME}/.local/bin" >&2
  curl -fsSL https://omp.sh/install | sh
fi

exec "${HOME}/.local/bin/omp" "$@"
