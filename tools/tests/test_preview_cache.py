"""Editable preview assets must reload with a body even after browser caching."""
import http.client
from contextlib import ExitStack
import importlib.util
from pathlib import Path
import socket
import tempfile
import threading
import unittest
from unittest.mock import patch

SOURCE = Path(__file__).resolve().parents[1] / 'animation/preview_server.py'
spec = importlib.util.spec_from_file_location('preview_server', SOURCE)
preview = importlib.util.module_from_spec(spec)
spec.loader.exec_module(preview)


class PreviewCache(unittest.TestCase):
    def test_whole_skill_switches_only_after_complete_manifest(self):
        with tempfile.TemporaryDirectory(prefix='preview-versions-') as directory:
            root = Path(directory)/'project'
            cache = Path(directory)/'cache'
            legacy = root/'outputs/native-godot'
            current = cache/'native-godot/011'
            (legacy/'011/media').mkdir(parents=True)
            (current/'media').mkdir(parents=True)
            (legacy/'010.json').write_bytes(b'old-flat')
            (legacy/'011/compare.html').write_bytes(b'project')
            (legacy/'011/media/previous.mp4').write_bytes(b'outdated')
            (current/'compare.html').write_bytes(b'new')
            (current/'media/current.mp4').write_bytes(b'video')
            (current/'011.json').write_bytes(
                b'{"id":"011","cases":[{"video":"media/current.mp4","reset_image":"media/current.png"}]}')
            with patch.object(preview,'ROOT',root), patch.object(preview,'LOG_DIR',cache):
                with preview.PreviewServer(('127.0.0.1',0),preview.PreviewHandler) as server:
                    worker = threading.Thread(target=server.serve_forever,daemon=True)
                    worker.start()
                    def fetch(path):
                        connection = http.client.HTTPConnection(*server.server_address)
                        try:
                            connection.request('GET','/outputs/native-godot/'+path)
                            response = connection.getresponse()
                            return response.status, response.read()
                        finally:
                            connection.close()
                    try:
                        self.assertEqual(fetch('011/compare.html'),(200,b'project'))
                        self.assertEqual(fetch('011/media/current.mp4')[0],404)
                        (current/'media/current.png').write_bytes(b'reset')
                        self.assertEqual(fetch('011/compare.html?id=011'),(200,b'new'))
                        self.assertEqual(fetch('011/media/current.mp4'),(200,b'video'))
                        self.assertEqual(fetch('011/media/previous.mp4')[0],404)
                        self.assertEqual(fetch('011/media/')[0],404)
                        self.assertEqual(fetch('010.json'),(200,b'old-flat'))
                        domain=cache/'native-godot/sword-domain'
                        (domain/'media').mkdir(parents=True)
                        (domain/'compare.html').write_bytes(b'study')
                        (domain/'sword-domain.json').write_bytes(
                            b'{"id":"sword-domain","cases":[{"video":"media/demo.mp4","reset_image":"media/demo.png"}]}')
                        (domain/'media/demo.mp4').write_bytes(b'film')
                        self.assertEqual(fetch('sword-domain/compare.html')[0],404)
                        (domain/'media/demo.png').write_bytes(b'end')
                        self.assertEqual(fetch('sword-domain/compare.html'),(200,b'study'))
                        self.assertEqual(fetch('sword-domain/media/demo.mp4'),(200,b'film'))
                        self.assertEqual(fetch('sword-domain/media/previous.mp4')[0],404)
                    finally:
                        server.shutdown()
                        worker.join()

    def test_queue_accepts_two_bursts_before_handler_runs(self):
        # Six browser connections each for the player and another preview tab.
        with preview.PreviewServer(('127.0.0.1', 0), preview.PreviewHandler) as server:
            with ExitStack() as sockets:
                for _ in range(12):
                    sockets.enter_context(socket.create_connection(server.server_address, timeout=1))

    def test_conditional_request_receives_current_body(self):
        with tempfile.TemporaryDirectory(prefix='preview-cache-') as directory:
            root = Path(directory)
            asset = root / 'ranged.json'
            asset.write_bytes(b'{"version":1}')
            with patch.object(preview, 'ROOT', root):
                server = preview.PreviewServer(('127.0.0.1', 0), preview.PreviewHandler)
                worker = threading.Thread(target=server.serve_forever, daemon=True)
                worker.start()
                try:
                    connection = http.client.HTTPConnection(*server.server_address)
                    connection.request('GET', '/ranged.json')
                    first = connection.getresponse()
                    self.assertEqual(first.status, 200)
                    self.assertEqual(first.getheader('Cache-Control'), 'no-store')
                    first.read()
                    connection.close()
                    asset.write_bytes(b'{"version":2}')
                    connection = http.client.HTTPConnection(*server.server_address)
                    connection.request('GET', '/ranged.json', headers={
                        'If-Modified-Since': 'Wed, 31 Dec 2036 23:59:59 GMT',
                        'If-None-Match': 'old-preview',
                    })
                    latest = connection.getresponse()
                    self.assertEqual(latest.status, 200)
                    self.assertEqual(latest.getheader('Cache-Control'), 'no-store')
                    self.assertEqual(latest.read(), b'{"version":2}')
                    connection.close()
                finally:
                    server.shutdown()
                    server.server_close()
                    worker.join()


if __name__ == '__main__':
    unittest.main()
