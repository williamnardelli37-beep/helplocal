#!/usr/bin/env python3
"""Menu para rodar o HelpLocal: python3 run_app.py"""
import json, os, re, shutil, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parent

def run(*cmd):
    return subprocess.run(cmd, cwd=ROOT).returncode

def configure_firebase():
    print("Cole o bloco firebaseConfig do console e aperte Enter duas vezes:")
    lines = []
    while True:
        line = input()
        if not line.strip() and lines:
            break
        lines.append(line)
    found = dict(re.findall(r"""(\w+)["']?\s*:\s*["']([^"']+)["']""", "\n".join(lines)))
    keys = {"FIREBASE_API_KEY": "apiKey", "FIREBASE_APP_ID": "appId",
            "FIREBASE_SENDER_ID": "messagingSenderId", "FIREBASE_PROJECT_ID": "projectId"}
    missing = [v for v in keys.values() if v not in found]
    if missing:
        return print("Faltou:", ", ".join(missing))
    path = ROOT / "firebase_config.json"
    config = json.loads(path.read_text()) if path.exists() else {}
    config.update({k: found[v] for k, v in keys.items()})
    path.write_text(json.dumps(config, indent=2) + "\n")
    print("firebase_config.json salvo. Rode de novo e escolha 1.")

def android():
    run("flutter", "pub", "get")
    run("flutter", "emulators")
    name = input("Emulador [Pixel_9]: ").strip() or "Pixel_9"
    run("flutter", "emulators", "--launch", name)
    for _ in range(60):
        out = subprocess.run(["flutter", "devices"], capture_output=True, text=True).stdout
        if "emulator-" in out:
            cfg = ["--dart-define-from-file=firebase_config.json"] if (ROOT / "firebase_config.json").exists() else []
            return run("flutter", "run", "-d", "emulator", *cfg,
                       "--dart-define=FUEL_API_URL=http://10.0.2.2:8000")
        time.sleep(3)
    print("O emulador não respondeu. Abra pelo Android Studio e tente de novo.")

if __name__ == "__main__":
    if not shutil.which("flutter"):
        sys.exit("Flutter não encontrado no PATH.")
    op = input("1) Web  2) Android  3) Testes  4) Configurar Google: ").strip()
    api = None
    if op in ("1", "2"):
        api = subprocess.Popen([sys.executable, str(ROOT / "server/server.py")])
        os.environ["FUEL_API_URL"] = "http://127.0.0.1:8000"
    try:
        if op == "1": run("bash", "run_app.sh")
        elif op == "2": android()
        elif op == "3": run("flutter", "test")
        elif op == "4": configure_firebase()
        else: print("Opção inválida.")
    except KeyboardInterrupt:
        pass
    finally:
        if api:
            api.terminate()
