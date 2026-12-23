#!/usr/bin/env bash
set -euo pipefail
if ! command -v nim >/dev/null 2>&1; then
    echo '❌ Nim não encontrado. É necessário Nim 2.0 ou superior para compilar.' >&2
    exit 1
fi
version=$(nim --version | sed -n '1s/.*Version \([0-9][0-9]*\)\.\([0-9][0-9]*\).*/\1 \2/p')
if [[ ! $version =~ ^[0-9]+\ [0-9]+$ ]]; then
    echo '❌ Não foi possível identificar a versão do Nim.' >&2
    exit 1
fi
read -r major minor <<< "$version"
if (( 10#$major < 2 )); then
    echo "❌ Nim $major.$minor é antigo; instale a versão 2.0 ou superior." >&2
    exit 1
fi
echo "✅ Nim $major.$minor disponível"
