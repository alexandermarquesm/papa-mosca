import os
import cli/command_handler
import utils/file_utils

from cli/help_displayer import showHelp

proc main() =
  createDirectories()

  if paramCount() == 0:
    showHelp()
    return

  let args = commandLineParams()
  try:
    handleCommand(args)
  except CatchableError as e:
    stderr.writeLine("❌ " & e.msg)
    quit(1)

when isMainModule:
  main()
