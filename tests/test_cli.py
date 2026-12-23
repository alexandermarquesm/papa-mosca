import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
import threading
from http.server import BaseHTTPRequestHandler, HTTPServer

BINARY = Path(__file__).resolve().parents[1] / 'build/papa-mosca'

class CliTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = Path(self.tmp.name)
        self.bin = self.home / 'bin'
        self.bin.mkdir()
        chromium = self.bin / 'chromium'
        chromium.write_text('#!/bin/sh\nprintf "%s\\n" "$@" > "$HOME/args"\n')
        chromium.chmod(0o755)
        self.env = dict(os.environ, HOME=str(self.home), PATH=str(self.bin) + ':' + os.environ['PATH'])

    def tearDown(self):
        self.tmp.cleanup()

    def call(self, *args):
        return subprocess.run([str(BINARY), *args], env=self.env, text=True, capture_output=True)

    def test_create_launch_and_remove(self):
        result = self.call('--create', 'Example', 'https://example.org/path?x=1&y=2', '--icon', 'web-browser')
        self.assertEqual(result.returncode, 0, result.stderr)
        desktop = self.home / '.local/share/applications/papa-mosca-example.desktop'
        self.assertIn('Icon=web-browser', desktop.read_text())
        result = self.call('--run', 'Example')
        self.assertEqual(result.returncode, 0, result.stderr)
        args = (self.home / 'args').read_text().splitlines()
        self.assertIn('--app=https://example.org/path?x=1&y=2', args)
        self.assertFalse(any('disable-extensions' in arg for arg in args))
        self.assertEqual(self.call('--remove', 'Example').returncode, 0)
        self.assertFalse(desktop.exists())
        self.assertTrue((self.home / '.config/papa-mosca/profiles/example').exists())

    def test_edit_and_delete_profile(self):
        self.assertEqual(self.call('--create', 'Example', 'https://example.org', '--icon', 'web-browser').returncode, 0)
        self.assertEqual(self.call('--run', 'Example').returncode, 0)
        result = self.call('--edit', 'Example', '--name', 'New Name', '--url', 'https://example.com', '--width', '900')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.home / '.config/papa-mosca/profiles/new name').exists())
        self.assertFalse((self.home / '.local/share/applications/papa-mosca-example.desktop').exists())
        self.assertTrue((self.home / '.local/share/applications/papa-mosca-new-name.desktop').exists())
        self.assertEqual(self.call('--remove', 'New Name', '--delete-data').returncode, 0)
        self.assertFalse((self.home / '.config/papa-mosca/profiles/new name').exists())

    def test_gui_launches_quickshell_with_embedded_qml(self):
        quickshell = self.bin / 'quickshell'
        quickshell.write_text('#!/bin/sh\nprintf "%s\n" "$@" > "$HOME/gui-args"\nprintf "%s" "$PAPA_MOSCA_BIN" > "$HOME/gui-bin"\nprintf "%s" "$PAPA_MOSCA_LOGO" > "$HOME/gui-logo"\n')
        quickshell.chmod(0o755)
        result = self.call('--gui')
        self.assertEqual(result.returncode, 0, result.stderr)
        args = (self.home / 'gui-args').read_text().splitlines()
        self.assertEqual(args[0], '--path')
        self.assertIn('ShellRoot', Path(args[1]).read_text())
        self.assertEqual((self.home / 'gui-bin').read_text(), str(BINARY))
        self.assertEqual(Path((self.home / 'gui-logo').read_text()).read_bytes(), (BINARY.parents[1] / 'assets/papa-mosca.png').read_bytes())

    def test_list_json(self):
        self.assertEqual(json.loads(self.call('--list-json').stdout), {})
        self.assertEqual(self.call('--create', 'Example', 'https://example.org', '--icon', 'test').returncode, 0)
        self.assertEqual(json.loads(self.call('--list-json').stdout)['Example']['url'], 'https://example.org')

    def test_icon_from_manifest(self):
        png = bytes.fromhex('89504e470d0a1a0a') + b'icon data'
        class Handler(BaseHTTPRequestHandler):
            def log_message(self, *args): pass
            def do_GET(self):
                content = {'/': b'<link rel="manifest" href="/manifest.json">', '/manifest.json': b'{"icons":[{"src":"/icon.png"}]}', '/icon.png': png}.get(self.path, b'')
                self.send_response(200)
                self.end_headers()
                self.wfile.write(content)
        try:
            server = HTTPServer(('127.0.0.1', 0), Handler)
        except PermissionError:
            self.skipTest('O ambiente não permite abrir sockets locais')
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            result = self.call('--create', 'Manifest', f'http://127.0.0.1:{server.server_port}/')
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual((self.home / '.local/share/papa-mosca/icons/papa-mosca-127.0.0.1.png').read_bytes(), png)
        finally:
            server.shutdown()
            server.server_close()
            thread.join()

    def test_invalid_input_and_collision(self):
        self.assertNotEqual(self.call('--create', '../bad', 'https://example.org').returncode, 0)
        self.assertNotEqual(self.call('--create', 'Manager', 'https://example.org').returncode, 0)
        self.assertNotEqual(self.call('--create', 'Bad', 'https://example.org', '--icon', '/does/not/exist').returncode, 0)
        self.assertNotEqual(self.call('--create', 'Bad', 'file:///etc/passwd').returncode, 0)
        self.assertEqual(self.call('--create', 'My App', 'https://example.org', '--icon', 'test').returncode, 0)
        self.assertNotEqual(self.call('--create', 'my-app', 'https://example.org', '--icon', 'test').returncode, 0)

if __name__ == '__main__':
    unittest.main()
