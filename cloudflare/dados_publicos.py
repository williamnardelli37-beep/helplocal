"""Troca os dados pessoais das contas de demonstração por fictícios."""
import json
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    data = json.load(f)
for n, user in enumerate(data["users"], 1):
    user.update(name=f"Pessoa Exemplo {n}", email=f"exemplo{n}@example.com",
                cpf="00000000000", whatsapp=f"5400000000{n}", password=f"sem-acesso-{n}",
                birthDate="2000-01-01")
    user["address"].update(street="Rua Exemplo", number="0", cep="95000-000")
with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)
