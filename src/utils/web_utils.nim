import httpclient, net, os, strutils
import ../models/app_config
import ./file_utils

# Funções para manipulação de URLs e web
proc extractDomain*(url: string): string =
  ## Extrai o domínio de uma URL
  try:
    var domain = url.replace("https://", "").replace("http://", "")
    domain = domain.split('/')[0]
    domain = domain.split(':')[0] # Remove porta
    return domain
  except:
    return "web"

proc downloadFavicon*(url: string): string =
  ## Baixa o favicon usando APIs que retornam ícones limpos
  let domain = extractDomain(url)
  let iconName = "papa-mosca-" & domain & ".png"
  let iconPath = ICONS_DIR / iconName

  echo "🎨 Buscando ícone limpo para: " & domain

  let client = newHttpClient(headers = newHttpHeaders({"User-Agent": "Mozilla/5.0 (X11; Linux x86_64)"}))
  client.timeout = 10000

  # APIs que retornam ícones limpos em PNG real de alta qualidade
  let apis = [
    # 1. Google Favicons (retorna PNG real até 256x256)
    ("Google-256", "https://www.google.com/s2/favicons?domain=" & domain & "&sz=256"),
    ("Google-128", "https://www.google.com/s2/favicons?domain=" & domain & "&sz=128"),

    # 2. Favicon Kit - Ícones em alta resolução
    ("Favicon-Kit-256", "https://api.faviconkit.com/" & domain & "/256"),
    ("Favicon-Kit-128", "https://api.faviconkit.com/" & domain & "/128"),
    ("Favicon-Kit-64", "https://api.faviconkit.com/" & domain & "/64"),
  ]

  for (apiName, apiUrl) in apis:
    try:
      echo "🔄 Tentando " & apiName & "..."
      let iconData = client.getContent(apiUrl)

      # Validar cabeçalho PNG (\x89PNG) e tamanho
      if iconData.len > 500 and iconData.len > 8 and iconData[0..3] == "\x89PNG":
        writeFile(iconPath, iconData)
        echo "✅ " & apiName & " - Ícone PNG de qualidade (" & $iconData.len & " bytes)"
        return iconPath
      elif iconData.len > 100:
        echo "⚠️  " & apiName & " - Ícone não é PNG válido ou muito pequeno, continuando busca..."
      else:
        echo "❌ " & apiName & " - Ícone inválido"

    except Exception as e:
      echo "❌ " & apiName & " - Erro: " & e.msg

  # Fallback final
  echo "⚠️  Nenhum ícone bom encontrado, usando padrão do sistema"
  return DEFAULT_ICON

proc getSiteDescription*(url: string): string =
  ## Retorna uma descrição simples baseada na URL
  let domain = extractDomain(url)
  return "Web App: " & domain
