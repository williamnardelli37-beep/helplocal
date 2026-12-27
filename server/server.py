#!/usr/bin/env python3
"""API local do HelpLocal (só biblioteca padrão + SQLite)."""
import hmac, json, os, re, sqlite3
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

HERE = Path(__file__).resolve().parent
DB = os.environ.get("HELPLOCAL_DB", str(HERE / "helplocal.db"))

def num(mock_id):
    n = int(re.sub(r"\D", "", mock_id))
    return 100 + n if mock_id.startswith("f") else n

def connect(path=DB):
    con = sqlite3.connect(path)
    con.row_factory = sqlite3.Row
    con.executescript((HERE / "schema.sql").read_text(encoding="utf-8"))
    if not con.execute("SELECT 1 FROM fuel_types").fetchone():
        seed(con)
    return con

def seed(con):
    d = json.loads((HERE.parent / "assets/mock/db.json").read_text(encoding="utf-8"))
    with con:
        ids = {}
        for i, f in enumerate(d["fuelTypes"], 1):
            ids[f["id"]] = i
            con.execute("INSERT INTO fuel_types VALUES(?,?,?)", (i, f["id"], f["name"]))
        for m in d["markets"] + d["fuelStations"]:
            con.execute("INSERT INTO markets VALUES(?,?,?,?,?,?,?,?,?)", (
                num(m["id"]), m["type"], m["name"], m.get("tradeName"), m.get("address"),
                m.get("phone"), m["location"]["lat"], m["location"]["lng"], m.get("rating")))
            for slug, price in m.get("fuelPrices", {}).items():
                con.execute("INSERT INTO fuel_prices(market_id,fuel_type_id,price_cents,source) VALUES(?,?,?,'demo')",
                            (num(m["id"]), ids[slug], round(price * 100)))
        for p in d["products"]:
            con.execute("INSERT INTO products VALUES(?,?,?,?,?,?)", (
                num(p["id"]), p["name"], p.get("brand"), p.get("category"), p.get("unit"), p.get("ean")))
        for b in d["banners"]:
            con.execute("INSERT INTO banners VALUES(?,?,?)", (num(b["id"]), b["title"], b.get("tag")))

def types(con):
    return [dict(r) for r in con.execute("SELECT id,slug,name FROM fuel_types ORDER BY id")]

def offers(con, slug):
    rows = con.execute("""SELECT m.*, p.price_cents, p.updated_at, t.id tid, t.slug, t.name tname
      FROM fuel_prices p JOIN markets m ON m.id=p.market_id JOIN fuel_types t ON t.id=p.fuel_type_id
      WHERE t.slug=? AND p.id IN (SELECT MAX(id) FROM fuel_prices GROUP BY market_id, fuel_type_id)
      ORDER BY p.price_cents""", (slug,))
    return [{"price": f"{r['price_cents'] / 100:.2f}", "updated_at": r["updated_at"],
             "fuel_type": {"id": r["tid"], "slug": r["slug"], "name": r["tname"]},
             "market": {"id": r["id"], "name": r["name"], "trade_name": r["trade_name"],
                        "type": r["kind"], "phone": r["phone"], "rating": r["rating"],
                        "address": {"formatted": r["address"]},
                        "location": {"lat": r["lat"], "lng": r["lng"]}}} for r in rows]

def add_price(con, market_id, slug, price):
    t = con.execute("SELECT id FROM fuel_types WHERE slug=?", (slug,)).fetchone()
    m = con.execute("SELECT 1 FROM markets WHERE id=? AND kind='fuelStation'", (market_id,)).fetchone()
    if not t or not m or not 0 < float(price) < 100:
        raise ValueError("dados inválidos")
    with con:
        con.execute("INSERT INTO fuel_prices(market_id,fuel_type_id,price_cents,source,updated_at) VALUES(?,?,?,'manual',?)",
                    (market_id, t["id"], round(float(price) * 100), datetime.now(timezone.utc).isoformat()))

class Handler(BaseHTTPRequestHandler):
    def reply(self, status, body):
        data = json.dumps(body, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        url = urlparse(self.path)
        con = connect()
        try:
            if url.path == "/fuels/types":
                self.reply(200, {"data": types(con)})
            elif url.path == "/fuels":
                self.reply(200, {"data": offers(con, parse_qs(url.query).get("type", [""])[0])})
            else:
                self.reply(404, {"message": "rota não encontrada"})
        finally:
            con.close()

    def do_POST(self):
        token = os.environ.get("ADMIN_TOKEN", "")
        sent = self.headers.get("Authorization", "")
        if self.path != "/fuels/price":
            return self.reply(404, {"message": "rota não encontrada"})
        if not token or not hmac.compare_digest(sent.encode(), f"Bearer {token}".encode()):
            return self.reply(401, {"message": "não autorizado"})
        con = connect()
        try:
            b = json.loads(self.rfile.read(min(int(self.headers.get("Content-Length", 0)), 4096)))
            add_price(con, int(b["market_id"]), b["type"], b["price"])
            self.reply(201, {"ok": True})
        except (ValueError, KeyError, TypeError):
            self.reply(400, {"message": "dados inválidos"})
        finally:
            con.close()

if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8000"))
    print(f"API local em http://127.0.0.1:{port}")
    ThreadingHTTPServer((os.environ.get("HOST", "127.0.0.1"), port), Handler).serve_forever()
