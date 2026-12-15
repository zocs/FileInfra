#!/usr/bin/env python3
"""Exercise a native desktop core for a specified duration on private loopback."""
import argparse
import base64
import ctypes
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import time
import urllib.error
import urllib.request


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('library', type=Path)
    parser.add_argument('--seconds', type=float, default=14520)
    parser.add_argument('--interval', type=float, default=30)
    parser.add_argument('--report', type=Path, required=True)
    args = parser.parse_args()
    if args.seconds <= 0 or args.interval <= 0:
        parser.error('duration and interval must be positive')
    args.report.parent.mkdir(parents=True, exist_ok=True)
    library = ctypes.CDLL(str(args.library.resolve()))
    library.dufs_start.argtypes = [ctypes.c_int, ctypes.POINTER(ctypes.c_char_p)]
    library.dufs_start.restype = ctypes.c_int
    library.dufs_stop.argtypes = []
    library.dufs_stop.restype = None
    library.dufs_is_running.argtypes = []
    library.dufs_is_running.restype = ctypes.c_int
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    authorization = 'Basic ' + base64.b64encode(b'verify:local-endurance').decode()
    started = time.monotonic()
    report = {'pid': os.getpid(), 'status': 'running', 'requested_seconds': args.seconds,
              'cycles': 0, 'elapsed_seconds': 0, 'samples': [], 'failures': [],
              'started_utc': datetime.now(timezone.utc).isoformat(),
              'library_sha256': hashlib.sha256(args.library.read_bytes()).hexdigest()}

    def save():
        report['elapsed_seconds'] = round(time.monotonic() - started, 2)
        temporary = args.report.with_suffix('.tmp')
        temporary.write_text(json.dumps(report, indent=2) + chr(10))
        temporary.replace(args.report)

    with tempfile.TemporaryDirectory(prefix='fileinfra-endurance-') as temporary:
        root = Path(temporary)
        data = bytes(range(256)) * 1024
        (root / 'payload.bin').write_bytes(data)
        with socket.socket() as probe:
            probe.bind(('127.0.0.1', 0))
            port = probe.getsockname()[1]
        origin = f'http://127.0.0.1:{port}'
        encoded = [v.encode() for v in ['dufs', str(root), '-b', '127.0.0.1', '-p', str(port),
                   '-A', '--auth', 'verify:local-endurance@/:rw']]
        argv = (ctypes.c_char_p * len(encoded))(*encoded)
        report['port'] = port
        save()
        try:
            while True:
                before = time.monotonic()
                if library.dufs_start(len(encoded), argv) != 0:
                    raise RuntimeError('native start failed')
                try:
                    def request(path, method='GET', body=None, authenticated=True):
                        headers = {'Authorization': authorization} if authenticated else {}
                        req = urllib.request.Request(origin + path, data=body, method=method, headers=headers)
                        with opener.open(req, timeout=5) as response:
                            return response.read()
                    if request('/payload.bin') != data:
                        raise RuntimeError('download contents changed')
                    try:
                        request('/payload.bin', authenticated=False)
                        raise RuntimeError('unauthenticated download accepted')
                    except urllib.error.HTTPError as error:
                        if error.code != 401:
                            raise
                    request('/upload.bin', 'PUT', data)
                    if request('/upload.bin') != data:
                        raise RuntimeError('uploaded contents changed')
                    request('/upload.bin', 'DELETE')
                finally:
                    library.dufs_stop()
                if library.dufs_is_running() != 0:
                    raise RuntimeError('native core still reports running')
                released = False
                for _ in range(100):
                    with socket.socket() as probe:
                        if probe.connect_ex(('127.0.0.1', port)) != 0:
                            released = True
                            break
                    time.sleep(0.01)
                if not released:
                    raise RuntimeError('listener remained after stop')
                report['cycles'] += 1
                if report['cycles'] == 1 or report['cycles'] % 10 == 0:
                    rss = int(subprocess.check_output(['ps', '-o', 'rss=', '-p', str(os.getpid())], text=True).strip())
                    fds = subprocess.run(['lsof', '-p', str(os.getpid()), '-Ff'], capture_output=True, text=True)
                    if fds.returncode:
                        raise RuntimeError('could not sample open file descriptors: ' + fds.stderr.strip())
                    count = sum(line.startswith('f') and line[1:].isdigit() for line in fds.stdout.splitlines())
                    report['samples'].append({'cycle': report['cycles'], 'rss_kib': rss, 'open_fds': count})
                save()
                if time.monotonic() - started >= args.seconds:
                    break
                time.sleep(max(0, min(args.interval - (time.monotonic() - before),
                                     args.seconds - (time.monotonic() - started))))
            report['status'] = 'passed'
        except BaseException as error:
            report['status'] = 'failed'
            report['failures'].append(f'{type(error).__name__}: {error}')
            raise
        finally:
            library.dufs_stop()
            save()
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()
