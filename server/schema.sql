-- Mapa completo dos dados. SQLite hoje; base para PostgreSQL depois.
PRAGMA foreign_keys = ON;
CREATE TABLE IF NOT EXISTS users(id INTEGER PRIMARY KEY, firebase_uid TEXT UNIQUE, name TEXT NOT NULL, email TEXT UNIQUE NOT NULL, phone TEXT, cpf TEXT, city TEXT, state TEXT, lat REAL, lng REAL);
CREATE TABLE IF NOT EXISTS markets(id INTEGER PRIMARY KEY, kind TEXT NOT NULL, name TEXT NOT NULL, trade_name TEXT, address TEXT, phone TEXT, lat REAL, lng REAL, rating REAL);
CREATE TABLE IF NOT EXISTS fuel_types(id INTEGER PRIMARY KEY, slug TEXT UNIQUE NOT NULL, name TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS fuel_prices(id INTEGER PRIMARY KEY, market_id INTEGER NOT NULL REFERENCES markets(id), fuel_type_id INTEGER NOT NULL REFERENCES fuel_types(id), price_cents INTEGER NOT NULL CHECK(price_cents>0), source TEXT NOT NULL, updated_at TEXT);
CREATE TABLE IF NOT EXISTS products(id INTEGER PRIMARY KEY, name TEXT NOT NULL, brand TEXT, category TEXT, unit TEXT, ean TEXT);
CREATE TABLE IF NOT EXISTS product_prices(id INTEGER PRIMARY KEY, product_id INTEGER REFERENCES products(id), market_id INTEGER REFERENCES markets(id), price_cents INTEGER, updated_at TEXT);
CREATE TABLE IF NOT EXISTS cart_items(user_id INTEGER REFERENCES users(id), product_id INTEGER REFERENCES products(id), quantity INTEGER NOT NULL, PRIMARY KEY(user_id, product_id));
CREATE TABLE IF NOT EXISTS banners(id INTEGER PRIMARY KEY, title TEXT, tag TEXT);
CREATE TABLE IF NOT EXISTS notifications(id INTEGER PRIMARY KEY, user_id INTEGER REFERENCES users(id), type TEXT, title TEXT, created_at TEXT, read_at TEXT);
CREATE TABLE IF NOT EXISTS search_history(id INTEGER PRIMARY KEY, user_id INTEGER REFERENCES users(id), query TEXT, created_at TEXT);
CREATE TABLE IF NOT EXISTS devices(token TEXT PRIMARY KEY, user_id INTEGER REFERENCES users(id), platform TEXT);
