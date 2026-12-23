#!/usr/bin/env bash
set -euo pipefail
purge=false
case "${1:-}" in
    '') ;;
    --purge) purge=true ;;
    *) echo "❌ Opção desconhecida: $1" >&2; exit 2 ;;
esac
if (( $# > 1 )); then echo '❌ Argumentos demais.' >&2; exit 2; fi
bin="$HOME/.local/bin/papa-mosca"
apps="$HOME/.local/share/applications"
printf '\n  ✦ PAPA MOSCA\n  Removendo a instalação\n\n'
rm -f -- "$bin" "$apps/papa-mosca-manager.desktop" "$HOME/.local/share/icons/hicolor/512x512/apps/papa-mosca.png"
if $purge; then
    rm -rf -- "$HOME/.config/papa-mosca" "$HOME/.local/share/papa-mosca" "$HOME/.cache/papa-mosca"
    rm -f -- "$apps"/papa-mosca-*.desktop
    echo '✅ Configurações, perfis e atalhos do Papa Mosca removidos.'
else
    echo '✅ Executável e atalho do gerenciador removidos.'
    echo 'ℹ️  Perfis, configurações e atalhos dos aplicativos foram preservados.'
    echo 'ℹ️  Os atalhos dos aplicativos voltarão a funcionar após a reinstalação.'
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1 && [[ -d "$HOME/.local/share/icons/hicolor" ]]; then
    gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true
fi
if command -v update-desktop-database >/dev/null 2>&1 && [[ -d "$apps" ]]; then
    update-desktop-database "$apps" || echo '⚠️  Não foi possível atualizar o banco de atalhos.' >&2
fi
