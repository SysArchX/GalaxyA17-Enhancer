#!/bin/sh
# GalaxyA17-Enhancer v2.0 - start_webui.sh
# Inicia um micro-servidor HTTP local (127.0.0.1:8080) para usar a WebUI
# quando o KernelSU WebUI não está instalado (fallback Termux).
# Endpoints:
#   GET  /           -> serve webroot/index.html
#   POST /__ksu_exec -> JSON {"cmd": "..."} executa o comando via shell
# Uso: sh start_webui.sh [porta] [diretorio_webroot]

PORT="${1:-8080}"
WEBROOT="${2:-$(cd "$(dirname "$0")" && pwd)/webroot}"

# Garante execução como root (necessário para resetprop, mount --bind e ctl.restart zygote)
if [ "$(id -u)" != "0" ]; then
    exec su -c "sh '$0' '$PORT' '$WEBROOT'" "$(id -un)"
fi

if ! command -v python3 >/dev/null 2>&1; then
    echo "[A17Enhancer] python3 não encontrado. Instale python3 para o start_webui.sh." >&2
    exit 1
fi

python3 - "$PORT" "$WEBROOT" <<'PY'
import http.server, json, subprocess, sys, os, urllib.parse

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
WEBROOT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "webroot")

class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        pass

    def _serve_file(self, path):
        # resolve path within WEBROOT
        rel = urllib.parse.urlparse(path).path.lstrip('/')
        if rel.startswith('..'):
            self.send_error(400)
            return
        fpath = os.path.join(WEBROOT, rel)
        if not os.path.isfile(fpath):
            self.send_error(404)
            return
        with open(fpath, 'rb') as f:
            data = f.read()
        self.send_response(200)
        self.send_header('Content-Type', 'text/html; charset=utf-8')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        path = urllib.parse.urlparse(self.path).path
        if path in ('/', '/index.html'):
            self._serve_file(path)
        else:
            self.send_error(404)

    def do_POST(self):
        length = int(self.headers.get('Content-Length', 0) or 0)
        body = self.rfile.read(length).decode('utf-8') if length > 0 else ''
        try:
            req = json.loads(body)
        except Exception:
            self.send_error(400, 'JSON inválido')
            return
        cmd = req.get('cmd')
        if not cmd or not isinstance(cmd, str):
            self.send_error(400, 'cmd obrigatório')
            return
        try:
            proc = subprocess.run(['/bin/sh', '-c', cmd], capture_output=True, text=True, timeout=10)
            out = (proc.stdout or '') + (proc.stderr or '')
            self.send_response(200)
            self.send_header('Content-Type', 'text/plain; charset=utf-8')
            self.send_header('Content-Length', str(len(out)))
            self.end_headers()
            self.wfile.write(out.encode('utf-8'))
        except Exception as e:
            self.send_error(500, str(e))

socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(("127.0.0.1", PORT), Handler) as httpd:
    print(f"[A17Enhancer] Servidor WebUI em http://127.0.0.1:{PORT}/ (webroot: {WEBROOT})", flush=True)
    httpd.serve_forever()
PY
