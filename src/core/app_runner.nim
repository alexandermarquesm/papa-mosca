import os, osproc, strformat, strutils
import ../models/app_config
import ../utils/file_utils

proc runApp*(appConfig: AppConfig) =
  let browser = findExe("chromium")
  if browser.len == 0:
    raise newException(OSError, "Chromium não encontrado. Instale o pacote chromium.")
  let profileDir = HOME_DIR / ".config" / "papa-mosca" / "profiles" /
    appConfig.name.toLowerAscii()
  createDir(profileDir)
  let args = @["--app=" & appConfig.url, "--user-data-dir=" & profileDir,
    &"--window-size={appConfig.width},{appConfig.height}",
    "--ozone-platform-hint=auto", "--no-first-run", "--no-default-browser-check"]
  echo "🚀 Abrindo ", appConfig.name, " com Chromium"
  let process = startProcess(browser, args = args, options = {poParentStreams})
  let code = waitForExit(process)
  close(process)
  if code != 0:
    raise newException(OSError, "Chromium encerrou com código " & $code)
