import os, osproc, streams, strutils, json
import ../utils/file_utils

proc dialog(args: seq[string]): tuple[code: int, output: string] =
  let program = findExe("zenity")
  if program.len == 0:
    raise newException(OSError, "A interface gráfica precisa do Zenity. Instale o pacote zenity.")
  let p = startProcess(program, args = args, options = {poStdErrToStdOut})
  result.output = p.outputStream.readAll().strip()
  result.code = p.waitForExit()
  p.close()

proc notify(message: string, error = false) =
  discard dialog(@[if error: "--error" else: "--info", "--title=Papa Mosca", "--text=" & message, "--width=450"])

proc runCli(args: seq[string]) =
  let p = startProcess(getAppFilename(), args = args, options = {poStdErrToStdOut})
  let output = p.outputStream.readAll()
  let code = p.waitForExit()
  p.close()
  notify(output, code != 0)

proc chooseApp(): string =
  let path = getConfigPath()
  if not fileExists(path):
    notify("Nenhum aplicativo cadastrado.")
    return ""
  let data = parseJson(readFile(path))
  var options = @["--list", "--title=Papa Mosca", "--text=Escolha um aplicativo", "--column=Nome", "--width=400", "--height=350"]
  for name, entry in data: options.add(name)
  let selection = dialog(options)
  if selection.code == 0: result = selection.output

proc showGui*() =
  while true:
    let menu = dialog(@["--list", "--title=Papa Mosca", "--text=O que você deseja fazer?", "--column=Ação", "Criar aplicativo", "Abrir aplicativo", "Editar aplicativo", "Remover aplicativo", "--width=420", "--height=300"])
    if menu.code != 0: break
    case menu.output
    of "Criar aplicativo":
      let form = dialog(@["--forms", "--title=Novo aplicativo", "--text=Informe os dados", "--separator=|", "--add-entry=Nome", "--add-entry=URL", "--add-entry=Ícone (opcional)"])
      if form.code == 0:
        let fields = form.output.split('|')
        if fields.len >= 2:
          var args = @["--create", fields[0], fields[1]]
          if fields.len >= 3 and fields[2].len > 0: args.add(@["--icon", fields[2]])
          runCli(args)
    of "Abrir aplicativo":
      let name = chooseApp()
      if name.len > 0:
        let p = startProcess(getAppFilename(), args = @["--run", name], options = {poParentStreams})
        close(p)
    of "Editar aplicativo":
      let name = chooseApp()
      if name.len > 0:
        let data = parseJson(readFile(getConfigPath()))[name]
        let current = "Atual: " & name & " — " & data["url"].getStr() & "\nDeixe um campo vazio para manter o valor."
        let form = dialog(@["--forms", "--title=Editar aplicativo", "--text=" & current, "--separator=|", "--add-entry=Novo nome", "--add-entry=Nova URL", "--add-entry=Largura", "--add-entry=Altura", "--add-entry=Ícone"])
        if form.code == 0:
          let fields = form.output.split('|')
          let switches = ["--name", "--url", "--width", "--height", "--icon"]
          var args = @["--edit", name]
          for i in 0 ..< min(fields.len, switches.len):
            if fields[i].len > 0: args.add(@[switches[i], fields[i]])
          if args.len > 2: runCli(args)
    of "Remover aplicativo":
      let name = chooseApp()
      if name.len > 0 and dialog(@["--question", "--title=Remover aplicativo", "--text=Remover " & name & "? Os dados do perfil serão mantidos."]).code == 0:
        runCli(@["--remove", name])
    else: discard
