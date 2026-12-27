# python 2.7 and 3: /ok/F /redir/F /nolm/F (no Last-Modified, ignores the condition) /ignore/F (ignores the condition) /cut/F (breaks off in the middle)
import os, sys, time
try:
    from http.server import BaseHTTPRequestHandler, HTTPServer
    from email.utils import parsedate_tz, mktime_tz, formatdate
except ImportError:
    from BaseHTTPServer import BaseHTTPRequestHandler, HTTPServer
    from email.utils import parsedate_tz, mktime_tz, formatdate
root, log = sys.argv[1], sys.argv[2]
def note(*a):
    with open(log, "a") as f: f.write(" ".join(str(x) for x in a) + "\n")
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def end_headers(self): self.send_header('Connection', 'close'); BaseHTTPRequestHandler.end_headers(self)
    def do_HEAD(self): self.do_GET(True)
    def do_GET(self, head=False):
        kind, name = self.path.split("?")[0].strip("/").split("/", 1)
        m = "HEAD" if head else "GET"
        if kind == "redir":
            self.send_response(302); self.send_header("Location", "/ok/%s?sig=abc%%2Fdef&x=1" % name); self.send_header("Content-Length", "0"); self.end_headers(); note(m, 302, 0); return
        p = os.path.join(root, name)
        if not os.path.exists(p): self.send_response(404); self.send_header("Content-Length", "0"); self.end_headers(); note(m, 404, 0); return
        lm = int(os.stat(p).st_mtime); data = open(p, "rb").read(); ims = self.headers.get("If-Modified-Since")
        if ims and kind == "ok" and lm <= mktime_tz(parsedate_tz(ims)):
            self.send_response(304); self.end_headers(); note(m, 304, 0); return
        self.send_response(200); self.send_header("Content-Length", str(len(data)))
        if kind != "nolm": self.send_header("Last-Modified", formatdate(lm, usegmt=True))
        self.end_headers()
        if head: note(m, 200, 0); return
        if kind == "cut": self.wfile.write(data[:len(data) // 2]); self.wfile.flush(); self.close_connection = True; self.connection.close(); note(m, "cut", len(data) // 2); return
        self.wfile.write(data); note(m, 200, len(data))
HTTPServer(("127.0.0.1", 8000), H).serve_forever()
