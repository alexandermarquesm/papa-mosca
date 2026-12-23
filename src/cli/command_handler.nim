import os, strutils, json, uri, sequtils
import ../models/app_config
import ../core/config
import ../core/app_runner
import ../core/desktop_integration
import ../utils/file_utils
import ./help_displayer
import ./gui


proc listApps*() =
  let configFile = getConfigPath()
  if fileExists(configFile):
    let data = readFile(configFile)
    let jsonData = parseJson(data)
    echo "📱 Apps disponíveis:"
    for appName, appConfig in jsonData:
      let url = appConfig["url"].getStr()
      echo "  🎯 " & appName & " - " & url
    echo ""
    echo "💡 Use: papa-mosca \"NOME_DO_APP\" para executar"
  else:
    echo "📭 Nenhum app configurado"

proc removeApp*(appName: string, deleteData = false) =
  let configFile = getConfigPath()
  if fileExists(configFile):
    var configData = parseJson(readFile(configFile))
    if configData.hasKey(appName):
      if deleteData and (appName.len == 0 or appName.anyIt(not (it.isAlphaNumeric or it in {' ', '-', '_'}))):
        raise newException(ValueError, "Nome inválido para remover perfil.")
      configData.delete(appName)
      writeFile(configFile, pretty(configData))

      removeDesktopFile(appName)
      if deleteData:
        if appName.len == 0 or appName.anyIt(not (it.isAlphaNumeric or it in {' ', '-', '_'})):
          raise newException(ValueError, "Nome inválido para remover perfil.")
        let profileDir = HOME_DIR / ".config" / "papa-mosca" / "profiles" / appName.toLowerAscii()
        if dirExists(profileDir): removeDir(profileDir)
      echo "✅ App '" & appName & "' removido"
    else:
      echo "❌ App '" & appName & "' não encontrado"
  else:
    echo "❌ Nenhum app configurado"

proc createApp*(appName: string, url: string, width: int = 1200, height: int = 800,
               icon: string = DEFAULT_ICON) =
  if appName.len == 0 or appName.len > 100 or
      appName.anyIt(not (it.isAlphaNumeric or it in {' ', '-', '_'})):
    raise newException(ValueError, "Nome inválido: use letras ASCII, números, espaços, hífen ou sublinhado.")
  if appName.toLowerAscii() == "manager":
    raise newException(ValueError, "Nome reservado para o gerenciador: " & appName)
  if icon.contains({'\r', '\n'}) or (icon.contains('/') and not fileExists(icon)):
    raise newException(ValueError, "Ícone inválido ou arquivo inexistente.")
  let parsed = parseUri(url)
  if parsed.scheme.toLowerAscii() notin ["http", "https"] or parsed.hostname.len == 0 or
      url.contains({'\r', '\n', ' ', '\t'}):
    raise newException(ValueError, "URL inválida: informe um endereço HTTP ou HTTPS completo.")
  if width < 200 or height < 200 or width > 10000 or height > 10000:
    raise newException(ValueError, "Dimensões devem estar entre 200 e 10000 pixels.")
  let configFile = getConfigPath()
  if fileExists(configFile):
    let existing = parseJson(readFile(configFile))
    for name, entry in existing:
      if name.toLowerAscii().replace(" ", "-") == appName.toLowerAscii().replace(" ", "-"):
        raise newException(ValueError, "Já existe um aplicativo com este nome ou identificador: " & name)
  echo "🎯 Criando app: " & appName
  echo "🌐 URL: " & url

  createDirectories()

  let config = AppConfig(
    name: appName,
    url: url,
    width: width,
    height: height,
    icon: icon,
    debug: false,
  )

  # Só registrar a configuração após criar o lançador.
  createDesktopFile(appName, config, appName)
  saveConfig(appName, config)

  echo "🎉 App '" & appName & "' criado com sucesso!"
  echo "📁 Desktop file: ~/.local/share/applications/papa-mosca-" &
      appName.toLowerAscii().replace(" ", "-") & ".desktop"
  echo "🖼️  Ícone salvo em: " & ICONS_DIR
  echo ""
  echo "💡 Agora você pode usar:"
  echo "   papa-mosca \"" & appName & "\""
  echo "   ou pelo menu de aplicações"

proc editApp(args: seq[string]) =
  if args.len < 4:
    raise newException(ValueError, "Uso: --edit NOME [--name NOME] [--url URL] [--width N] [--height N] [--icon ICONE]")
  let oldName = args[1]
  var app = loadConfig(oldName)
  if app.url.len == 0: raise newException(ValueError, "Aplicativo não encontrado: " & oldName)
  var newName = oldName
  var i = 2
  while i < args.len:
    if i + 1 >= args.len: raise newException(ValueError, "Falta valor para " & args[i])
    case args[i]
    of "--name": newName = args[i + 1]
    of "--url": app.url = args[i + 1]
    of "-w", "--width": app.width = parseInt(args[i + 1])
    of "-h", "--height": app.height = parseInt(args[i + 1])
    of "-i", "--icon": app.icon = args[i + 1]
    else: raise newException(ValueError, "Opção desconhecida: " & args[i])
    i += 2
  if oldName.anyIt(not (it.isAlphaNumeric or it in {' ', '-', '_'})):
    raise newException(ValueError, "Nome anterior inválido para edição segura.")
  if newName.len == 0 or newName.len > 100 or newName.anyIt(not (it.isAlphaNumeric or it in {' ', '-', '_'})):
    raise newException(ValueError, "Nome inválido.")
  if newName.toLowerAscii() == "manager":
    raise newException(ValueError, "Nome reservado para o gerenciador.")
  if app.icon.contains({'\r', '\n'}) or (app.icon.contains('/') and not fileExists(app.icon)):
    raise newException(ValueError, "Ícone inválido ou arquivo inexistente.")
  let parsed = parseUri(app.url)
  if parsed.scheme.toLowerAscii() notin ["http", "https"] or parsed.hostname.len == 0 or app.url.contains({'\r', '\n', ' ', '\t'}):
    raise newException(ValueError, "URL inválida.")
  if app.width < 200 or app.height < 200 or app.width > 10000 or app.height > 10000:
    raise newException(ValueError, "Dimensões devem estar entre 200 e 10000 pixels.")
  let configFile = getConfigPath()
  var data = parseJson(readFile(configFile))
  for name, entry in data:
    if name != oldName and name.toLowerAscii().replace(" ", "-") == newName.toLowerAscii().replace(" ", "-"):
      raise newException(ValueError, "Já existe um aplicativo com este identificador: " & name)
  let profiles = HOME_DIR / ".config" / "papa-mosca" / "profiles"
  let oldProfile = profiles / oldName.toLowerAscii()
  let newProfile = profiles / newName.toLowerAscii()
  if oldProfile != newProfile and dirExists(newProfile):
    raise newException(ValueError, "O perfil de destino já existe; renomeação cancelada.")
  app.name = newName
  if oldName != newName: removeDesktopFile(oldName)
  createDesktopFile(newName, app, newName)
  if oldProfile != newProfile and dirExists(oldProfile): moveDir(oldProfile, newProfile)
  data.delete(oldName)
  data[newName] = %*{"url": app.url, "width": app.width, "height": app.height, "icon": app.icon, "debug": app.debug}
  writeFile(configFile, pretty(data))
  echo "✅ Aplicativo atualizado: " & newName

proc handleCommand*(args: seq[string]) =
  if args.len == 0:
    showHelp()
    return

  case args[0]:
  of "--list-json":
    if fileExists(getConfigPath()):
      echo $parseJson(readFile(getConfigPath()))
    else:
      echo "{}"
  of "--gui":
    showGui()
  of "--help", "-h":
    showHelp()
  of "--version", "-v":
    showVersion()
  of "--list", "-l":
    listApps()
  of "--remove", "-rm":
    if args.len >= 2:
      if args.len > 3 or (args.len == 3 and args[2] != "--delete-data"):
        raise newException(ValueError, "Uso: --remove NOME [--delete-data]")
      removeApp(args[1], args.len == 3)
    else:
      echo "❌ Especifique o nome do app para remover"
      echo "💡 Use --list para ver apps disponíveis"
  of "--run", "-r":
    if args.len >= 2:
      let appName = args[1]
      let savedConfig = loadConfig(appName)
      if savedConfig.url != "":
        echo "🚀 Executando app: " & appName
        runApp(savedConfig)
      else:
        echo "❌ App '" & appName & "' não encontrado"
        echo "💡 Apps disponíveis:"
        listApps()
    else:
      echo "❌ Especifique o nome do app para executar"
      echo "💡 Use --list para ver apps disponíveis"
  of "--edit":
    editApp(args)
  of "--create", "--add":
    if args.len >= 3:
      let appName = args[1]
      let url = args[2]
      var width = 1200
      var height = 800
      var icon = DEFAULT_ICON

      # Processar opções adicionais (removemos o -t/--title)
      var i = 3
      while i < args.len:
        case args[i]:
        of "-w", "--width":
          inc(i)
          if i < args.len:
            width = parseInt(args[i])
        of "-h", "--height":
          inc(i)
          if i < args.len:
            height = parseInt(args[i])
        of "-i", "--icon":
          inc(i)
          if i < args.len:
            icon = args[i]
        else:
          echo "⚠️  Opção desconhecida: " & args[i]
        inc(i)

      createApp(appName, url, width, height, icon)

    else:
      echo "❌ Uso: papa-mosca --create <nome> <url>"
      echo "💡 Exemplo: papa-mosca --create WhatsApp https://web.whatsapp.com"
  else:
    let appName = args[0]
    let savedConfig = loadConfig(appName)
    if savedConfig.url != "":
      echo "🚀 Executando app: " & appName
      runApp(savedConfig)
      return

    echo "❌ App '" & appName & "' não encontrado."
    echo "💡 Para criar um novo app:"
    echo "   papa-mosca --create \"" & appName & "\" https://exemplo.com"
    echo ""
    echo "📱 Apps disponíveis:"
    listApps()
