from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from sqlite3 import connect
import json
import re


class CRM(BaseHTTPRequestHandler):
    db_path = Path("crm-demo.sqlite")

    def reply(self, code, data):
        body = json.dumps(data).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        if self.path != "/leads":
            return self.reply(404, {"error": "not_found"})
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if not 0 < length <= 4096:
                raise ValueError
            data = json.loads(self.rfile.read(length))
            lead_id, status = data["request_id"], data["status"]
            if not isinstance(lead_id, str) or not re.fullmatch(r"[A-Za-z0-9-]{1,50}", lead_id):
                raise ValueError
            if status not in ("new", "confirmed", "visited", "no_show"):
                raise ValueError
        except (ValueError, KeyError, TypeError):
            return self.reply(400, {"error": "invalid_lead"})

        with connect(self.db_path, isolation_level=None) as db:
            db.execute("CREATE TABLE IF NOT EXISTS lead (request_id TEXT PRIMARY KEY, status TEXT NOT NULL)")
            db.execute("BEGIN IMMEDIATE")
            existing = db.execute("SELECT status FROM lead WHERE request_id = ?", (lead_id,)).fetchone()
            if existing is None:
                db.execute("INSERT INTO lead VALUES (?, ?)", (lead_id, status))
                action = "created"
            elif existing[0] == status:
                action = "unchanged"
            else:
                db.execute("UPDATE lead SET status = ? WHERE request_id = ?", (status, lead_id))
                action = "updated"
            db.commit()
        self.reply(201 if action == "created" else 200, {"action": action, "request_id": lead_id, "status": status})


if __name__ == "__main__":
    ThreadingHTTPServer(("127.0.0.1", 8771), CRM).serve_forever()
