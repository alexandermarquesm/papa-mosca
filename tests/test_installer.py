import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]

class InstallerTests(unittest.TestCase):
    def test_nim_version_check(self):
        with tempfile.TemporaryDirectory() as temp:
            nim = Path(temp) / 'nim'
            env = dict(os.environ, PATH=temp + ':/usr/bin:/bin')
            for version, expected in [('1.6.20', 1), ('2.0.0', 0), ('10.0.1', 0), ('unknown', 1)]:
                nim.write_text('#!/bin/sh\necho "Nim Compiler Version ' + version + ' [Linux: amd64]"\n')
                nim.chmod(0o755)
                result = subprocess.run(['bash', str(ROOT / 'scripts/check-nim.sh')], env=env, capture_output=True, text=True)
                self.assertEqual(result.returncode, expected, result.stdout + result.stderr)

if __name__ == '__main__': unittest.main()
