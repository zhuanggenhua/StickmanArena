"""Loopback-only preview server, launched by Windows Task Scheduler."""

import json
import logging
from logging.handlers import RotatingFileHandler
import os
from pathlib import Path
import re
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer


ROOT = Path(__file__).resolve().parent
LOG_DIR = Path(os.environ["LOCALAPPDATA"]) / "StickmanArena" / "preview"


def native_files(folder, skill):
    """A manifest published last selects a whole skill, never individual files."""
    try:
        manifest = json.loads((folder/f'{skill}.json').read_text('utf8'))
        if manifest['id'] != skill or not manifest['cases']:
            return set()
        names = {'compare.html', f'{skill}.json'}
        for case in manifest['cases']:
            for key in ('video','reset_image'):
                name = case[key]
                if not re.fullmatch(r'media/[a-zA-Z0-9_-]+\.(?:mp4|png)', name):
                    return set()
                names.add(name)
        if all((folder/name).is_file() for name in names):
            return names
    except (OSError, ValueError, KeyError, TypeError):
        pass
    return set()


class PreviewHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT), **kwargs)

    def translate_path(self, path):
        original = super().translate_path(path)
        relative = Path(original).relative_to(ROOT)
        if relative.parts[:2] != ('outputs','native-godot') or len(relative.parts)<3:
            return original
        skill = relative.parts[2]
        if skill not in ('sword-domain','web-examples') and not re.fullmatch('[0-9]{3}',skill):
            return original  # Existing flat manifests and media stay in the project.
        folder = LOG_DIR/'native-godot'/skill
        names = native_files(folder,skill)
        if not names:
            return original
        name = '/'.join(relative.parts[3:])
        # Never serve unlisted files, directory indexes, or a project file
        # left over from another version of this skill.
        return str(folder/name if name in names else folder/'__unlisted__')

    def send_head(self):
        # This is an editable local preview, including images requested by the
        # embedded browser. Always return the body, never a stale conditional 304.
        for name in ('If-Modified-Since', 'If-None-Match'):
            if name in self.headers:
                del self.headers[name]
        return super().send_head()

    def end_headers(self):
        self.send_header('Cache-Control', 'no-store')
        super().end_headers()

    def do_GET(self):
        if self.path == "/__preview_health__":
            body = json.dumps({
                "service": "StickmanArenaPreview",
                "root": str(ROOT),
                "pid": os.getpid(),
            }).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        else:
            super().do_GET()

    def log_message(self, message, *args):
        # pythonw has no stderr; the default handler cannot log there.
        logging.info("%s %s", self.address_string(), message % args)


class PreviewServer(ThreadingHTTPServer):
    # Allow bursts of frame and effect requests while handlers are starting.
    request_queue_size = 32

    def handle_error(self, request, client_address):
        logging.exception("Request failed from %s", client_address)


def main():
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    handler = RotatingFileHandler(
        LOG_DIR / "server.log", maxBytes=1024 * 1024, backupCount=2,
        encoding="utf-8",
    )
    logging.basicConfig(
        level=logging.INFO, handlers=[handler],
        format="%(asctime)s %(levelname)s %(message)s",
    )
    try:
        with PreviewServer(("127.0.0.1", 8766), PreviewHandler) as server:
            logging.info("Serving %s on 127.0.0.1:8766; pid=%s", ROOT, os.getpid())
            server.serve_forever()
    except Exception:
        logging.exception("Preview server stopped unexpectedly")
        raise


if __name__ == "__main__":
    main()
