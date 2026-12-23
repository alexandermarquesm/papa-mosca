import httpclient, net, os, strutils, uri, json, re
import ../models/app_config
import ./file_utils

proc extractDomain*(url: string): string =
  try: return parseUri(url).hostname
  except ValueError: return "web"

proc savePng(client: HttpClient, url, path: string): bool =
  try:
    let data = client.getContent(url)
    if data.len >= 8 and data[0..7] == "\x89PNG\r\n\x1a\n" and data.len <= 5_000_000:
      writeFile(path, data)
      return true
  except CatchableError: discard

proc linkValue(tag, attribute: string): string =
  var matches: array[1, string]
  if tag.find(re("(?i)\\b" & attribute & "\\s*=\\s*[\"']([^\"']+)[\"']"), matches) >= 0:
    return matches[0]

proc downloadFavicon*(url: string): string =
  let domain = extractDomain(url)
  let iconPath = ICONS_DIR / ("papa-mosca-" & domain & ".png")
  let client = newHttpClient(headers = newHttpHeaders({"User-Agent": "Papa-Mosca/1.0"}))
  client.timeout = 5000
  defer: client.close()
  try:
    let html = client.getContent(url)
    var candidates: seq[string]
    for tag in html.findAll(re("(?i)<link\\b[^>]*>")):
      let rel = linkValue(tag, "rel").toLowerAscii()
      let href = linkValue(tag, "href")
      if href.len == 0: continue
      let resolved = $(combine(parseUri(url), parseUri(href)))
      if "manifest" in rel:
        try:
          let manifest = parseJson(client.getContent(resolved))
          if manifest.hasKey("icons"):
            for icon in manifest["icons"].items:
              if icon.hasKey("src"):
                candidates.add($(combine(parseUri(resolved), parseUri(icon["src"].getStr()))))
        except CatchableError: discard
      elif "icon" in rel:
        candidates.add(resolved)
    for candidate in candidates:
      if savePng(client, candidate, iconPath): return iconPath
  except CatchableError: discard
  let google = "https://www.google.com/s2/favicons?domain=" & encodeUrl(domain) & "&sz=256"
  if savePng(client, google, iconPath): return iconPath
  echo "⚠️ Não foi possível obter um ícone; usando o ícone padrão."
  DEFAULT_ICON

proc getSiteDescription*(url: string): string =
  "Web App: " & extractDomain(url)
