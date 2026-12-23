#!/usr/bin/env bash
set -euo pipefail
project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$project_dir"
cli_only=false
case "${1:-}" in
    '') ;;
    --cli-only) cli_only=true ;;
    --help) printf '%s\n' 'Uso: ./install.sh [--cli-only]' '  --cli-only  Instalar somente a interface de terminal.'; exit 0 ;;
    *) echo "❌ Opção desconhecida: $1" >&2; exit 2 ;;
esac
if (( $# > 1 )); then echo '❌ Argumentos demais.' >&2; exit 2; fi
printf '\n  ✦ PAPA MOSCA\n  Instalação para o usuário atual\n\n'
missing=()
printf '  Dependências\n'
if ! bash scripts/check-nim.sh; then missing+=(Nim); fi
if command -v chromium >/dev/null 2>&1; then echo '✅ Chromium — executa os aplicativos web'; else echo '❌ Chromium — necessário para executar aplicativos'; missing+=(Chromium); fi
if $cli_only; then
    echo 'ℹ️  Quickshell — dispensado no modo somente terminal'
elif command -v quickshell >/dev/null 2>&1; then
    echo '✅ Quickshell — interface gráfica'
else
    echo '❌ Quickshell — necessário para a interface gráfica'
    missing+=(Quickshell)
fi
if (( ${#missing[@]} )); then
    printf '\n❌ Dependências ausentes ou incompatíveis: %s\n' "${missing[*]}" >&2
    if command -v pacman >/dev/null 2>&1; then
        echo 'Arch: sudo pacman -Syu --needed nim chromium quickshell' >&2
    elif command -v dnf >/dev/null 2>&1; then
        echo 'Fedora: instale nim, chromium e quickshell pelo dnf.' >&2
    else
        echo 'Instale Nim >= 2.0, Chromium e Quickshell conforme sua distribuição.' >&2
    fi
    echo 'Para instalar sem interface gráfica, use ./install.sh --cli-only.' >&2
    echo 'Quickshell: https://quickshell.org/docs/v0.3.2/guide/install-setup/' >&2
    exit 1
fi
if ! command -v make >/dev/null 2>&1; then echo '❌ make não encontrado. Instale make para compilar.' >&2; exit 1; fi
printf '\n  Compilando\n'
if ! make build; then echo '❌ A compilação falhou; nenhum arquivo instalado foi substituído.' >&2; exit 1; fi
bin_dir="$HOME/.local/bin"
applications_dir="$HOME/.local/share/applications"
bin_target="$bin_dir/papa-mosca"
desktop_target="$applications_dir/papa-mosca-manager.desktop"
icon_target="$HOME/.local/share/icons/hicolor/512x512/apps/papa-mosca.png"
if [[ "$bin_target" == *$'\n'* || "$bin_target" == *$'\r'* ]]; then
    echo '❌ O caminho de instalação contém caracteres não suportados.' >&2; exit 1
fi
mkdir -p "$bin_dir" "$applications_dir" "$(dirname "$icon_target")" "$HOME/.config/papa-mosca/profiles"
work=$(mktemp -d "$HOME/.local/papa-mosca-install.XXXXXXXX")
had_bin=false; had_desktop=false; had_icon=false; finished=false
[[ -e "$bin_target" ]] && { cp -p -- "$bin_target" "$work/bin.old"; had_bin=true; }
[[ -e "$desktop_target" ]] && { cp -p -- "$desktop_target" "$work/desktop.old"; had_desktop=true; }
[[ -e "$icon_target" ]] && { cp -p -- "$icon_target" "$work/icon.old"; had_icon=true; }
rollback() {
    local code=$?
    if ! $finished; then
        echo '❌ Instalação interrompida; restaurando os arquivos anteriores.' >&2
        if $had_bin; then cp -p -- "$work/bin.old" "$bin_target" || echo '❌ Falha ao restaurar o executável.' >&2; else rm -f -- "$bin_target"; fi
        if $had_desktop; then cp -p -- "$work/desktop.old" "$desktop_target" || echo '❌ Falha ao restaurar o atalho.' >&2; else rm -f -- "$desktop_target"; fi
        if $had_icon; then cp -p -- "$work/icon.old" "$icon_target" || echo '❌ Falha ao restaurar o ícone.' >&2; else rm -f -- "$icon_target"; fi
    fi
    rm -rf -- "$work"
    exit "$code"
}
trap rollback EXIT
install -m 755 build/papa-mosca "$work/papa-mosca"
install -m 644 assets/papa-mosca.png "$work/papa-mosca.png"
if ! $cli_only; then
    escaped=${bin_target//\\/\\\\}; escaped=${escaped//\"/\\\"}; escaped=${escaped//\$/\\\$}; escaped=${escaped//\`/\\\`}; escaped=${escaped//%/%%}
    icon_value=${icon_target//\\/\\\\}
    printf '%s\n' '[Desktop Entry]' 'Type=Application' 'Name=Papa Mosca' 'Comment=Gerenciar aplicativos web' "Exec=\"$escaped\" --gui" "Icon=$icon_value" 'Terminal=false' 'Categories=Utility;' > "$work/manager.desktop"
fi
mv -f -- "$work/papa-mosca" "$bin_target"
mv -f -- "$work/papa-mosca.png" "$icon_target"
if $cli_only; then rm -f -- "$desktop_target"; else mv -f -- "$work/manager.desktop" "$desktop_target"; fi
finished=true
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$applications_dir" >/dev/null 2>&1 || true
fi
printf '\n✅ Papa Mosca instalado em %s\n' "$bin_target"
if $cli_only; then echo 'ℹ️  Modo somente terminal: nenhum atalho do gerenciador foi instalado.'; else echo '✦ Abra Papa Mosca pelo menu de aplicativos.'; fi
case ":$PATH:" in
    *":$bin_dir:"*) ;;
    *) printf 'ℹ️  %s não está no PATH. Para usar no terminal, adicione-o ao seu shell.\n' "$bin_dir" ;;
esac
