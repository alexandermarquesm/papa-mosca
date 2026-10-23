import os, strformat, strutils
import ../models/app_config
import ../utils/file_utils

proc runApp*(appConfig: AppConfig) =
  echo "🚀 Executando app: " & appConfig.name
  echo "🌐 URL: " & appConfig.url

  let profileDir = HOME_DIR / ".config" / "papa-mosca" / "profiles" /
      appConfig.name.toLowerAscii()
  createDir(profileDir)

  # Chromium configurado em modo app nativo Wayland/X11
  let cmd = &"chromium --app={appConfig.url} " &
    &"--user-data-dir='{profileDir}' " &
    &"--window-size={appConfig.width},{appConfig.height} " &
    # 🎨 COMPATIBILIDADE WAYLAND / DISPLAY
    "--ozone-platform-hint=auto " &
    "--enable-features=WaylandWindowDecorations " &
    # 🚀 OTIMIZAÇÕES DE PERFORMANCE E MODO APP
    "--no-first-run " &
    "--disable-extensions " &
    "--disable-plugins " &
    "--disable-background-timer-throttling " &
    "--disable-backgrounding-occluded-windows " &
    "--disable-renderer-backgrounding " &
    "--disable-features=TranslateUI,AudioServiceOutOfProcess,MediaRouter " &
    "--no-default-browser-check " &
    "--disable-component-update " &
    "--disable-sync " &
    "--disable-default-apps " &
    "--noerrdialogs " &
    "--disable-infobars " &
    "--disable-breakpad " &
    "--disable-back-forward-cache " &
    "--disable-ipc-flooding-protection " &
    "--disable-hang-monitor " &
    "--disable-prompt-on-repost " &
    "--disable-search-engine-choice-screen " &
    "--password-store=basic " &
    "--use-mock-keychain " &
    "--autoplay-policy=no-user-gesture-required " &
    "--process-per-site " &
    # 🔇 SILENCE LOGS
    "--log-level=0 " &
    "--disable-logging " &
    "--silent-launch " &
    "--disable-crash-reporter "

  echo "🦉 Iniciando Chromium"
  echo "💾 Perfil: " & profileDir
  echo "⚡ Suporte nativo ao display ativado"

  let exitCode = execShellCmd(cmd)

  if exitCode == 0:
    echo "✅ " & appConfig.name & " finalizado"
  else:
    echo "❌ Chromium falhou - tentando modo simples..."
    let fallbackCmd = &"chromium --app={appConfig.url} " &
      &"--user-data-dir='{profileDir}' " &
      &"--window-size={appConfig.width},{appConfig.height} " &
      "--ozone-platform-hint=auto " &
      "--no-first-run --disable-logging --log-level=0"
    discard execShellCmd(fallbackCmd)
