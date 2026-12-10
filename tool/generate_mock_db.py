#!/usr/bin/env python3
"""Gera test/fixtures/db.json — a base fictícia de Caxias do Sul.

Serve (a) os repositórios Mock* usados só em `flutter test` e (b) o seed
do backend (`make sync-seed` copia este ficheiro para o repo da API).

Determinístico (seed fixa): correr de novo produz sempre o mesmo ficheiro.
Editar aqui (produtos, mercados, factores de preço) e correr:

    python3 tool/generate_mock_db.py
"""
import json
import random
from pathlib import Path

rng = random.Random(20260717)

OUT = Path(__file__).resolve().parent.parent / "test" / "fixtures" / "db.json"

# ── Utilizadores ─────────────────────────────────────────────────────────
USERS = [
    {
        "id": "u001",
        "name": "Alisson Agostinetto",
        # CPF válido (dígitos verificadores correctos) — o dos mockups da
        # v1 terminava em -65 e era inválido.
        "cpf": "03516947063",
        "email": "alisson@helplocal.com.br",
        "whatsapp": "54999110001",
        "gender": "Masculino",
        "birthDate": "1994-03-12",
        "password": "123456",
        "address": {
            "street": "Rua Travessão Leopoldina",
            "number": "400",
            "district": "Centro",
            "city": "Caxias do Sul",
            "state": "RS",
            "cep": "95020-450",
            "lat": -29.1634,
            "lng": -51.1797,
        },
    },
    {
        "id": "u002",
        "name": "Arsenio Muanda",
        "cpf": "52998224725",
        "email": "arsenio@helplocal.com.br",
        "whatsapp": "54999110002",
        "gender": "Masculino",
        "birthDate": "1990-07-01",
        "password": "123456",
        "address": {
            "street": "Rua Sinimbu",
            "number": "1500",
            "district": "Centro",
            "city": "Caxias do Sul",
            "state": "RS",
            "cep": "95020-001",
            "lat": -29.1678,
            "lng": -51.1794,
        },
    },
]

# ── Supermercados (Caxias do Sul) ────────────────────────────────────────
# factor: multiplicador base de preços (barato → caro)
MARKETS = [
    ("m001", "Companhia Zaffari & Bourbon", "Zaffari", 0.97, -29.1601, -51.1685,
     "Rua Os Dezoito do Forte, 2440 - São Pelegrino", "(54) 3220-9000", 4.7, 322),
    ("m002", "Stock Center Comercial Zaffari LTDA", "Stok Center", 0.98, -29.1385, -51.2004,
     "RSC-453, km 3,5 - Desvio Rizzo", "(54) 3227-1200", 4.4, 187),
    ("m003", "Supermercados Irmãos Andreazza LTDA", "Andreazza", 1.00, -29.1512, -51.1530,
     "Rua Bento Gonçalves, 2200 - Cruzeiro", "(54) 3218-3500", 4.3, 240),
    ("m004", "Rede Multi Mercados Safra", "Multi Mercados", 1.01, -29.1830, -51.1990,
     "Av. Rubem Bento Alves, 3000 - Cinquentenário", "(54) 3025-4400", 4.1, 96),
    ("m005", "Hipermercados Carrefour", "Carrefour", 1.02, -29.1592, -51.1901,
     "Rod. BR-116, 14500 - Nossa Sra. de Fátima", "(54) 3209-6000", 4.0, 415),
    ("m006", "Sams Club Walmart Brasil LTDA", "Sam's Club", 1.05, -29.1655, -51.1758,
     "Rua Plácido de Castro, 900 - Exposição", "(54) 3289-1100", 4.2, 133),
    ("m007", "Supermercados Crisan LTDA", "Super Crisan", 1.08, -29.1758, -51.1652,
     "Rua Ludovico Cavinato, 1600 - Santa Catarina", "(54) 3213-7700", 3.9, 78),
]

# ── Postos de combustível ────────────────────────────────────────────────
STATIONS = [
    ("f001", "Posto Shell Brasil LTDA", "Shell", 0.955, -29.2060, -51.1500,
     "Rod. RSC-453, km 98 - Ana Rech", "(54) 3283-0001", 4.5, 154),
    ("f002", "Rede de Postos Ipiranga", "Ipiranga", 0.978, -29.1150, -51.2210,
     "Av. Bom Pastor, 1800 - Desvio Rizzo", "(54) 3283-0002", 4.3, 98),
    ("f003", "Rede de Postos Gambino Filial 27", "Postos Gambino", 1.009, -29.1495, -51.1620,
     "Rua Moreira César, 2650 - Pio X", "(54) 3283-0003", 4.2, 112),
    ("f004", "Sim Rede de Postos LTDA", "Sim", 1.063, -29.1447, -51.1971,
     "Rod. BR-116, km 145,4 - São Ciro", "(54) 3283-0004", 4.5, 132),
    ("f005", "Postos Petrobras Imigrante", "Petrobras", 1.081, -29.1701, -51.1852,
     "Av. Reinaldo Cioato, 300 - Imigrante", "(54) 3283-0005", 4.0, 87),
    ("f006", "Rede de Posto Rodeio", "Postos Rodeio", 1.101, -29.1725, -51.1712,
     "Rua Atílio Andreazza, 3500 - Sagrada Família", "(54) 3283-0006", 3.8, 64),
    ("f007", "Rede de Postos Modelo", "Modelo", 1.117, -29.1210, -51.1350,
     "Rod. RS-122, km 66 - Forqueta", "(54) 3283-0007", 3.9, 71),
]

FUEL_BASE = {
    "gasolina_comum": 5.54,
    "gasolina_aditivada": 5.79,
    "diesel": 5.92,
    "gnv": 4.35,
    "etanol": 3.89,
}

# ── Produtos (nome, marca, categoria, unidade, EAN, preço base) ─────────
PRODUCTS = [
    ("p001", "Arroz parboilizado Tio João 5kg", "Tio João", "Mercearia", "5kg", "7893500020158", 27.90),
    ("p002", "Arroz branco tipo 1 Camil 5kg", "Camil", "Mercearia", "5kg", "7896006711131", 25.50),
    ("p003", "Feijão preto tipo 1 Caldão 1kg", "Caldão", "Mercearia", "1kg", "7896292300019", 7.20),
    ("p004", "Feijão preto tipo 1 Safra 1kg", "Safra", "Mercearia", "1kg", "7896292300026", 6.90),
    ("p005", "Feijão preto tipo 1 Camil 1kg", "Camil", "Mercearia", "1kg", "7896006744441", 8.10),
    ("p006", "Feijão preto tipo 1 GL 1kg", "GL", "Mercearia", "1kg", "7896292300033", 6.50),
    ("p007", "Feijão preto tipo 1 RD Alimentos 1kg", "RD Alimentos", "Mercearia", "1kg", "7896292300040", 6.30),
    ("p008", "Feijão preto tipo 1 Azulão 1kg", "Azulão", "Mercearia", "1kg", "7896292300057", 6.80),
    ("p009", "Feijão preto tipo 1 Kicaldo 1kg", "Kicaldo", "Mercearia", "1kg", "7896116900011", 7.50),
    ("p010", "Farinha de milho grossa Sinhá 1kg", "Sinhá", "Mercearia", "1kg", "7896003701210", 5.20),
    ("p011", "Óleo de soja Soya 900ml", "Soya", "Mercearia", "900ml", "7891107101621", 7.90),
    ("p012", "Café solúvel Nescafé Tradição 100g", "Nescafé", "Mercearia", "100g", "7891000100103", 12.50),
    ("p013", "Açúcar cristal União 5kg", "União", "Mercearia", "5kg", "7891910000197", 18.90),
    ("p014", "Macarrão espaguete Galo 500g", "Galo", "Mercearia", "500g", "7891080100017", 4.20),
    ("p015", "Macarrão instantâneo Cup Noodles 68g", "Nissin", "Mercearia", "68g", "7891079000104", 4.50),
    ("p016", "Leite integral Italac 1L", "Italac", "Frios e Laticínios", "1L", "7898080640611", 4.90),
    ("p017", "Queijo mussarela fatiado Tirol 150g", "Tirol", "Frios e Laticínios", "150g", "7896256600018", 8.90),
    ("p018", "Margarina Qualy com sal 500g", "Qualy", "Frios e Laticínios", "500g", "7891515901066", 8.50),
    ("p019", "Bandeja de ovos dúzia Stragliotto", "Stragliotto", "Hortifruti", "12un", "7898952160016", 10.90),
    ("p020", "Refrigerante Coca-Cola 2L", "Coca-Cola", "Bebidas", "2L", "7894900011517", 9.90),
    ("p021", "Suco de uva integral Aurora 1,5L", "Aurora", "Bebidas", "1.5L", "7891141039013", 16.90),
    ("p022", "Cerveja Polar export lata 473ml", "Polar", "Bebidas", "473ml", "7891149104307", 4.80),
    ("p023", "Papel higiénico Neve folha dupla 12un", "Neve", "Higiene", "12un", "7891172422708", 15.90),
    ("p024", "Sabonete Dove original 90g", "Dove", "Higiene", "90g", "7891150055609", 3.90),
    ("p025", "Detergente Ypê neutro 500ml", "Ypê", "Limpeza", "500ml", "7896098900085", 2.80),
    ("p026", "Sabão em pó Omo lavagem perfeita 1,6kg", "Omo", "Limpeza", "1.6kg", "7891150066687", 12.90),
    ("p027", "Banana caturra kg", "Hortifruti", "Hortifruti", "kg", "2000000000017", 5.90),
    ("p028", "Tomate longa vida kg", "Hortifruti", "Hortifruti", "kg", "2000000000024", 8.90),
    ("p029", "Pão francês kg", "Padaria", "Padaria", "kg", "2000000000031", 8.90),
    ("p030", "Frango inteiro congelado kg", "Aurora", "Açougue", "kg", "2000000000048", 12.90),
]


def jitter(base: float, factor: float) -> float:
    """Preço = base × factor do mercado × ruído ±6%."""
    return round(base * factor * rng.uniform(0.94, 1.06), 2)


def market_entry(mid, name, trade, factor, lat, lng, addr, phone, rating, count, kind):
    entry = {
        "id": mid,
        "name": name,
        "tradeName": trade,
        "type": kind,
        "address": f"{addr}, Caxias do Sul - RS",
        "phone": phone,
        "location": {"lat": lat, "lng": lng},
        "hours": {
            "weekdays": "08:00-22:00" if kind == "market" else "06:00-00:00",
            "sunday": "08:30-20:00" if kind == "market" else "07:00-21:00",
        },
        "rating": rating,
        "ratingCount": count,
        "pricesUpdatedMinutesAgo": rng.choice([35, 60, 120, 180, 300, 720, 1440]),
    }
    if kind == "market":
        entry["productPrices"] = {
            pid: jitter(base, factor) for pid, *_, base in PRODUCTS
        }
    else:
        entry["fuelPrices"] = {
            fuel: round(base * factor, 2) for fuel, base in FUEL_BASE.items()
        }
    return entry


db = {
    "meta": {
        "generator": "tool/generate_mock_db.py",
        "seed": 20260717,
        "city": "Caxias do Sul - RS",
        "note": "Dados fictícios para desenvolvimento. Marcas usadas apenas como referência visual do mockup v1.",
    },
    "users": USERS,
    "markets": [market_entry(*m, "market") for m in MARKETS],
    "fuelStations": [market_entry(*s, "fuelStation") for s in STATIONS],
    "fuelTypes": [
        {"id": "gasolina_comum", "name": "Gasolina comum"},
        {"id": "gasolina_aditivada", "name": "Gasolina aditivada"},
        {"id": "diesel", "name": "Diesel"},
        {"id": "gnv", "name": "GNV"},
        {"id": "etanol", "name": "Etanol"},
    ],
    "products": [
        {
            "id": pid,
            "name": name,
            "brand": brand,
            "category": cat,
            "unit": unit,
            "ean": ean,
        }
        for pid, name, brand, cat, unit, ean, _ in PRODUCTS
    ],
    "banners": [
        {"id": "b001", "title": "Economize na cesta básica", "tag": "ofertas"},
        {"id": "b002", "title": "Compare combustíveis perto de você", "tag": "combustivel"},
        {"id": "b003", "title": "Gere sua checklist de compras", "tag": "checklist"},
        {"id": "b004", "title": "Novos mercados na HelpLocal", "tag": "novidades"},
        {"id": "b005", "title": "Indique amigos e ganhe 30 dias", "tag": "recompensas"},
    ],
    "notifications": [
        {"id": "n001", "type": "news", "title": "Novos estabelecimentos estão fazendo parte da HelpLocal", "minutesAgo": 60},
        {"id": "n002", "type": "reward", "title": "Parabéns pela economia! Você já completou 10 comparações", "minutesAgo": 120},
        {"id": "n003", "type": "tip", "title": "Indique nosso app para seus amigos e familiares", "minutesAgo": 180},
        {"id": "n004", "type": "reward", "title": "Disponibilizamos mais 30 dias grátis para você", "minutesAgo": 300},
        {"id": "n005", "type": "alert", "title": "Atualize seus dados cadastrais e mantenha a segurança da conta", "minutesAgo": 1440},
    ],
    "searchHistory": [
        "Arroz Tio João 5kg",
        "Feijão Azulão 1kg tipo 1",
        "Bandeja de ovos dúzia Stragliotto",
        "Macarrão instantâneo Cup Noodles 68gr",
    ],
}

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(json.dumps(db, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

n_prices = sum(len(m["productPrices"]) for m in db["markets"]) + sum(
    len(s["fuelPrices"]) for s in db["fuelStations"]
)
print(f"OK → {OUT.relative_to(OUT.parent.parent.parent)}")
print(
    f"{len(db['users'])} users · {len(db['markets'])} mercados · "
    f"{len(db['fuelStations'])} postos · {len(db['products'])} produtos · "
    f"{n_prices} preços"
)
