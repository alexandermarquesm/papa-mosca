#!/bin/bash
# Papa-Mosca - Instalador Rápido para Usuários Finais

set -e

echo "🎯 Papa-Mosca - Instalador Rápido"
echo "=================================="

# Verificação de localização
if [[ ! -f "Makefile" ]]; then
    echo "❌ Erro: Makefile não encontrado."
    echo "💡 O que você precisa fazer:"
    echo "   Execute este script a partir da raiz do repositório Papa-Mosca:"
    echo "   cd ~/projects/papa-mosca && ./install.sh"
    exit 1
fi

echo "🚀 Iniciando verificação e instalação..."
echo ""

# Delegar para o Makefile com tratamento de erros claro e amigável
if make install; then
    echo ""
    echo "🎉 Instalação concluída com sucesso!"
    echo "💡 Para começar a usar o Papa-Mosca:"
    echo "   papa-mosca --help"
else
    echo ""
    echo "=========================================================="
    echo "❌ A instalação não pôde ser concluída."
    echo "=========================================================="
    echo "🔍 Resumo do que o Papa-Mosca precisa para funcionar:"
    echo "   1. Compilador Nim (>= 2.0.0) -> para compilar o código-fonte"
    echo "   2. Navegador Chromium        -> para rodar os web apps em janelas nativas"
    echo ""
    echo "💡 O que você precisa fazer:"
    if command -v pacman >/dev/null 2>&1; then
        echo "   No seu sistema (Arch Linux), instale com:"
        echo "   sudo pacman -S nim chromium"
    elif command -v apt-get >/dev/null 2>&1; then
        echo "   No Ubuntu/Debian, instale com:"
        echo "   sudo apt update && sudo apt install nim chromium-browser"
    elif command -v dnf >/dev/null 2>&1; then
        echo "   No Fedora, instale com:"
        echo "   sudo dnf install nim chromium"
    else
        echo "   Instale o compilador Nim (https://nim-lang.org) e o Chromium pelo gerenciador da sua distribuição."
    fi
    echo ""
    echo "Depois de instalar, execute novamente:"
    echo "   ./install.sh"
    echo "=========================================================="
    exit 1
fi