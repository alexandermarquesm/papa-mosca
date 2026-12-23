import os, osproc

const
  guiSource = staticRead("../../ui/shell.qml")
  logoSource = staticRead("../../assets/papa-mosca.png")

proc showGui*() =
  let quickshell = findExe("quickshell")
  if quickshell.len == 0:
    raise newException(OSError, "A interface gráfica precisa do Quickshell. Instale-o e tente novamente.")
  let cacheDir = getCacheDir() / "papa-mosca" / "ui"
  createDir(cacheDir)
  let path = cacheDir / "shell.qml"
  if not fileExists(path) or readFile(path) != guiSource:
    writeFile(path, guiSource)
  let logoPath = cacheDir / "papa-mosca.png"
  if not fileExists(logoPath) or readFile(logoPath) != logoSource:
    writeFile(logoPath, logoSource)
  putEnv("PAPA_MOSCA_LOGO", logoPath)
  putEnv("PAPA_MOSCA_BIN", getAppFilename())
  let p = startProcess(quickshell, args = @["--path", path], options = {poParentStreams})
  let code = p.waitForExit()
  p.close()
  if code != 0: raise newException(OSError, "Não foi possível abrir a interface gráfica (código " & $code & ").")
