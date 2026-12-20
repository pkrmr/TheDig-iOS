#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Utilitario dos perfis de launcher dedicado (profiles/<slug>/profile.ini).

O mesmo profile.ini e copiado para game_profile.ini dentro dos zips de tema
e lido em runtime pelo GameLauncherDialog. Aqui ficam os campos usados pelos
scripts de build/deploy (bundle iOS, icone, fundo, dados locais) e a geracao
dos arquivos iniciais do dispositivo (Preferences e entitlements.plist).

Uso:
  profilelib.py <dir-perfil> validate
  profilelib.py <dir-perfil> get <chave> [padrao]
  profilelib.py <dir-perfil> preferences
  profilelib.py <dir-perfil> entitlements
"""

from __future__ import print_function

import os
import re
import struct
import sys

DEFAULTS = {
    "guioptions": "",
    "required_files": "",
    "language": "Português (Brasil)",
    "game_title": "",
    "background": "background.png",
    "splash": "",
    "icon": "icon.png",
    "app_bundle": "ScummVM.app",
    "bundle_id": "org.scummvm.scummvm",
    "bundle_name": "",
    "local_game_data": "",
}

REQUIRED = ("domain", "gameid", "description", "game_path", "bundle_name", "bundle_id", "app_bundle")


def parse_ini(path):
    values = {}
    with open(path, "r", encoding="utf-8-sig") as f:
        for raw in f:
            line = raw.strip()
            if not line or line.startswith("#") or line.startswith(";"):
                continue
            if "=" not in line:
                continue
            key, value = line.split("=", 1)
            key = key.strip()
            value = value.strip()
            if key:
                values[key] = value
    return values


def load_profile(profile_dir):
    path = os.path.join(profile_dir, "profile.ini")
    if not os.path.isfile(path):
        raise SystemExit("erro: perfil sem profile.ini: %s" % path)
    values = parse_ini(path)
    for key, value in DEFAULTS.items():
        values.setdefault(key, value)
    return values


def png_dimensions(path):
    with open(path, "rb") as f:
        head = f.read(24)
    if len(head) < 24 or head[:8] != b"\x89PNG\r\n\x1a\n" or head[12:16] != b"IHDR":
        return None
    return struct.unpack(">II", head[16:24])


def validate(profile_dir):
    p = load_profile(profile_dir)
    errors = []
    for key in REQUIRED:
        if not p.get(key, "").strip():
            errors.append("chave obrigatoria vazia/ausente: %s" % key)
    if p.get("domain") and not re.match(r"^[a-z0-9_.-]+$", p["domain"]):
        errors.append("domain invalido (use minusculas, digitos, _ . -): %s" % p["domain"])
    if p.get("game_path") and not p["game_path"].startswith("/"):
        errors.append("game_path deve ser absoluto: %s" % p["game_path"])
    if p.get("bundle_id") and not re.match(r"^[A-Za-z0-9.-]+$", p["bundle_id"]):
        errors.append("bundle_id invalido: %s" % p["bundle_id"])
    app_bundle = p.get("app_bundle", "")
    if app_bundle and (not app_bundle.endswith(".app") or "/" in app_bundle or app_bundle == ".app"):
        errors.append("app_bundle deve ser um nome simples terminado em .app: %s" % app_bundle)

    background = os.path.join(profile_dir, p.get("background", "background.png"))
    if not os.path.isfile(background):
        errors.append("fundo ausente: %s" % background)
    else:
        dims = png_dimensions(background)
        if dims is None:
            errors.append("fundo nao e PNG valido: %s" % background)
        elif dims != (1024, 768):
            errors.append("fundo deve ser 1024x768 (encontrado %dx%d): %s" % (dims[0], dims[1], background))

    splash = p.get("splash", "")
    if splash:
        splash_path = os.path.join(profile_dir, splash)
        if not os.path.isfile(splash_path):
            errors.append("splash ausente: %s" % splash_path)
        elif png_dimensions(splash_path) is None:
            errors.append("splash nao e PNG valido: %s" % splash_path)

    icon = p.get("icon", "")
    if icon:
        icon_path = os.path.join(profile_dir, icon)
        if os.path.isfile(icon_path) and png_dimensions(icon_path) is None:
            errors.append("icone nao e PNG valido: %s" % icon_path)

    if errors:
        for err in errors:
            print("perfil invalido: %s" % err, file=sys.stderr)
        raise SystemExit(1)
    return p


def preferences_text(p):
    lines = ["[%s]" % p["domain"]]
    lines.append("gameid=%s" % p["gameid"])
    lines.append("description=%s" % p["description"])
    lines.append("path=%s" % p["game_path"])
    if p.get("guioptions"):
        lines.append("guioptions=%s" % p["guioptions"])
    lines.append("subtitles=true")
    lines.append("music_volume=192")
    lines.append("sfx_volume=192")
    lines.append("speech_volume=192")
    lines.append("speech_mute=false")
    lines.append("return_to_menu=true")
    return "\n".join(lines) + "\n"


def entitlements_text(p):
    return """<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
\t<key>application-identifier</key>
\t<string>%s</string>
\t<key>get-task-allow</key>
\t<false/>
</dict>
</plist>
""" % p["bundle_id"]


def main(argv):
    if len(argv) < 3:
        print(__doc__, file=sys.stderr)
        return 1
    profile_dir = argv[1]
    cmd = argv[2]

    if cmd == "validate":
        validate(profile_dir)
        return 0
    if cmd == "get":
        key = argv[3] if len(argv) > 3 else ""
        default = argv[4] if len(argv) > 4 else ""
        p = load_profile(profile_dir)
        value = p.get(key, default)
        sys.stdout.write(value)
        return 0
    if cmd == "preferences":
        validate(profile_dir)
        sys.stdout.write(preferences_text(load_profile(profile_dir)))
        return 0
    if cmd == "entitlements":
        validate(profile_dir)
        sys.stdout.write(entitlements_text(load_profile(profile_dir)))
        return 0

    print("comando desconhecido: %s" % cmd, file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
