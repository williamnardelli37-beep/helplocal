#!/usr/bin/env python3
"""
run_app.py — launcher de linha de comando para o app HelpLocal (Flutter).

Um menu simples que esconde os comandos do Flutter: abrir emulador
Android, ligar um celular físico (USB ou Wi-Fi), rodar no navegador/
desktop, com ou sem backend (API_BASE_URL).

Requisitos: Python 3 e o Flutter SDK já instalados e no PATH (o script
não instala nada, só chama o `flutter` por você).

Uso:
    python3 run_app.py

Coloque este arquivo na raiz do projeto Flutter (a pasta que tem o
`pubspec.yaml`), ou rode de qualquer lugar passando o caminho:
    python3 run_app.py --dir /caminho/para/o/projeto
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys


def run(cmd: list[str], capture: bool = False) -> subprocess.CompletedProcess:
    print(f"\n$ {' '.join(cmd)}")
    if capture:
        return subprocess.run(cmd, capture_output=True, text=True)
    return subprocess.run(cmd)


def check_flutter() -> None:
    if shutil.which("flutter") is None:
        print("Não encontrei o comando 'flutter' no PATH.")
        print(
            "Instale o Flutter SDK e confirme que 'flutter doctor' funciona "
            "no terminal antes de usar este launcher."
        )
        sys.exit(1)


def check_project_dir() -> None:
    if not os.path.isfile("pubspec.yaml"):
        print(
            "Não encontrei um 'pubspec.yaml' na pasta atual.\n"
            "Rode este script de dentro da pasta do projeto Flutter "
            "(a que tem pubspec.yaml), ou use --dir /caminho/do/projeto."
        )
        sys.exit(1)


def list_devices() -> list[dict]:
    result = run(["flutter", "devices", "--machine"], capture=True)
    try:
        devices = json.loads(result.stdout)
    except json.JSONDecodeError:
        print(result.stdout or result.stderr)
        return []
    if not devices:
        print("Nenhum dispositivo conectado/aberto no momento.")
    for i, d in enumerate(devices, 1):
        print(
            f"  [{i}] {d.get('name')} — id: {d.get('id')} "
            f"({d.get('targetPlatform') or d.get('platform')})"
        )
    return devices


def list_emulators() -> None:
    result = run(["flutter", "emulators"], capture=True)
    print(result.stdout or result.stderr)


def launch_emulator() -> None:
    list_emulators()
    emu_id = input("\nDigite o Id do emulador para abrir (ex.: Pixel_9): ").strip()
    if emu_id:
        run(["flutter", "emulators", "--launch", emu_id])
        print(
            "\nO emulador está abrindo em segundo plano — pode demorar um "
            "pouco na primeira vez. Depois volte ao menu e use a opção "
            "'Rodar o app'."
        )


def show_physical_device_help() -> None:
    print(
        """
Celular Android por USB:
  1. Ative 'Opções do desenvolvedor' no celular (toque 7x em 'Número da
     versão do build', em Configurações > Sobre o telefone).
  2. Ative 'Depuração USB'.
  3. Ligue o celular ao Mac com um cabo e aceite a autorização que
     aparece na tela do celular.
  4. Ele já aparece em 'flutter devices' / opção 1 deste menu.

Celular Android por Wi-Fi (sem cabo depois do primeiro passo):
  1. Com o celular ligado por USB uma vez, rode no terminal:
       adb tcpip 5555
  2. Veja o IP do celular em Configurações > Sobre o telefone > Status.
  3. Rode:
       adb connect <IP_DO_CELULAR>:5555
  4. Pode desligar o cabo — o celular continua aparecendo em
     'flutter devices' enquanto estiver na mesma rede Wi-Fi.

iPhone físico:
  1. Ligue por cabo e abra o Xcode uma vez (Window > Devices and
     Simulators) para confiar no aparelho.
  2. Precisa de uma conta Apple Developer configurada no Xcode para
     assinar o app (gratuita já basta para testar no seu aparelho).
  3. Depois disso ele aparece sozinho em 'flutter devices'.
"""
    )


def run_app(device_id: str | None, api_base_url: str | None) -> None:
    cmd = ["flutter", "run"]
    if device_id:
        cmd += ["-d", device_id]
    if api_base_url:
        cmd += [f"--dart-define=API_BASE_URL={api_base_url}"]
    run(cmd)


def prompt_device_id() -> str | None:
    devices = list_devices()
    if not devices:
        return None
    choice = input(
        "\nNúmero da lista acima (Enter = deixa o Flutter perguntar): "
    ).strip()
    if not choice:
        return None
    try:
        index = int(choice) - 1
        return devices[index]["id"]
    except (ValueError, IndexError):
        print("Opção inválida, deixando o Flutter perguntar.")
        return None


MENU = """
==================== HelpLocal — launcher ====================
 1) Ver dispositivos conectados agora
 2) Ver/abrir emulador Android
 3) Como ligar celular físico (Android Wi-Fi / iPhone)
 4) Rodar o app — modo demo, sem backend (recomendado)
 5) Rodar o app com um backend (API_BASE_URL)
 6) flutter doctor -v (diagnóstico do ambiente)
 0) Sair
================================================================
"""


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--dir", help="pasta do projeto Flutter, se não for a pasta atual"
    )
    args = parser.parse_args()

    if args.dir:
        os.chdir(args.dir)

    check_flutter()
    check_project_dir()

    while True:
        print(MENU)
        choice = input("Escolha uma opção: ").strip()

        if choice == "1":
            list_devices()
        elif choice == "2":
            launch_emulator()
        elif choice == "3":
            show_physical_device_help()
        elif choice == "4":
            device_id = prompt_device_id()
            run_app(device_id=device_id, api_base_url=None)
        elif choice == "5":
            device_id = prompt_device_id()
            url = input(
                "URL da API (ex.: http://10.0.2.2/api/v2 para o emulador "
                "Android acessar o localhost do seu Mac): "
            ).strip()
            run_app(device_id=device_id, api_base_url=url or None)
        elif choice == "6":
            run(["flutter", "doctor", "-v"])
        elif choice == "0":
            print("Até mais!")
            break
        else:
            print("Opção inválida.")


if __name__ == "__main__":
    main()
