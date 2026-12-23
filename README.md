# Papa Mosca 🕷️

O Papa Mosca abre sites em janelas próprias do Chromium e cria atalhos no menu de aplicativos do Linux. Ele oferece gerenciamento por terminal e uma interface gráfica simples.

Cada aplicativo usa um perfil Chromium separado, com seus próprios cookies, sessões e extensões. Os dados do Zen ou de outro navegador não são importados automaticamente. O Papa Mosca usa o modo `--app`: abrir um site dessa forma não garante instalação de PWA nem funcionamento offline.

## Requisitos

- Linux com suporte a arquivos `.desktop`.
- **Chromium**, disponível no comando `chromium`: necessário para executar os aplicativos. Foi escolhido para manter a solução enxuta; o consumo real depende do site e do sistema.
- Nim 2.0 ou superior para compilar.
- Quickshell (Qt/QML) para a interface gráfica; a linha de comando funciona sem ele.

No Arch Linux:

```bash
sudo pacman -Syu nim chromium quickshell
./install.sh
```

O instalador apresenta o estado das dependências e interrompe a instalação com instruções caso alguma esteja ausente. Ele instala o executável em `~/.local/bin` e não altera automaticamente os arquivos de configuração do shell. Para compilar sem instalar, execute `make build`.

Para instalar apenas a interface de terminal, sem o Quickshell:

```bash
./install.sh --cli-only
```

Nesse modo, o atalho gráfico do gerenciador não é instalado. Para habilitá-lo mais tarde, instale o Quickshell e execute `./install.sh` novamente. O Chromium continua obrigatório para abrir os aplicativos.

## Interface gráfica

Abra **Papa Mosca** no menu ou execute:

```bash
papa-mosca --gui
```

A interface usa Qt/QML e Quickshell, como o iNiR. Ela permite buscar, criar, abrir, editar e remover aplicativos; na remoção, é possível escolher se os dados do perfil devem ser preservados.

## Terminal

```bash
papa-mosca --create YouTube https://www.youtube.com/
papa-mosca --create MeuApp https://example.com --icon /caminho/icone.png
papa-mosca --list
papa-mosca --run YouTube
papa-mosca --edit YouTube --name Video --url https://www.youtube.com/ --width 1000 --height 700
papa-mosca --remove Video
```

Nomes aceitam letras ASCII, números, espaços, hífens e sublinhados. A remoção normal preserva o perfil. Para remover **também os dados do perfil**, incluindo sessões e logins:

```bash
papa-mosca --remove Video --delete-data
```

A criação e edição aceitam `--width`, `--height` e `--icon`; na edição também é possível usar `--name` e `--url`. O ícone pode ser um caminho absoluto ou nome de ícone do tema. Sem ícone personalizado, o aplicativo tenta ícones informados pelo site, inclusive no manifesto, e depois o serviço de favicons do Google. Isso envia o domínio consultado ao Google. Se falhar, usa um ícone padrão.

## Arquivos

- Configuração e perfis: `~/.config/papa-mosca/`
- Atalhos: `~/.local/share/applications/`
- Ícones baixados: `~/.local/share/papa-mosca/icons/`

Use `make uninstall` para remover o executável e o atalho do gerenciador, preservando configurações, perfis e atalhos dos aplicativos. Os atalhos preservados voltarão a funcionar após a reinstalação. `make purge` remove também configurações, perfis e atalhos dos aplicativos, incluindo sessões e logins. Ícones instalados anteriormente no tema do sistema podem permanecer.

## Desenvolvimento

```bash
make build
python3 -m unittest discover -s tests -v
```

Um dos testes de ícones usa um servidor local e precisa de permissão para abrir sockets. O teste é ignorado se o ambiente bloquear sockets.

## Limitações e próximos passos

O suporte a instalação de PWAs com manifesto e a navegadores baseados em Firefox requer pesquisa e implementação adicionais. Em particular, trocar o runtime do PWAsForFirefox pelo Zen apresentou problemas com perfis em um teste; isso não é uma integração suportada pelo Papa Mosca. Os atalhos dependem da integração do ambiente gráfico e podem se comportar de modo diferente em cada desktop.

Licença: MIT. Consulte [LICENSE](LICENSE).
