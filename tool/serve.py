#!/usr/bin/env python3
"""Serve the release web bundle locally with caching disabled.

Flutter's web entrypoint is a compiled `main.dart.js`; a browser that keeps the
old file after a rebuild shows a stale app. `Cache-Control: no-store` makes every
reload fetch the build that is actually on disk.

Usage: python3 tool/serve.py [--port 8080] [--directory build/web]
"""

from __future__ import annotations

import argparse
import functools
import http.server
import os
import sys


class NoCacheHandler(http.server.SimpleHTTPRequestHandler):
    """Adds no-store to every response, including errors."""

    def end_headers(self) -> None:
        self.send_header("Cache-Control", "no-store, max-age=0")
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        super().end_headers()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=8080)
    parser.add_argument("--directory", default="build/web")
    args = parser.parse_args()

    directory = os.path.abspath(args.directory)
    if not os.path.isfile(os.path.join(directory, "index.html")):
        print(f"no build in {directory}; run: make build-web", file=sys.stderr)
        return 1

    handler = functools.partial(NoCacheHandler, directory=directory)
    with http.server.ThreadingHTTPServer(("0.0.0.0", args.port), handler) as server:
        print(f"http://localhost:{args.port} -> {directory}")
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
