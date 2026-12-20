#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gera as imagens de launch (splash) do bundle iOS a partir de uma imagem.

O iOS usa LaunchImage-*.png enquanto o app carrega. O ScummVM 2.1.0 traz
imagens com o logo do ScummVM; este utilitario as substitui pela arte do
jogo definida no perfil (campo `splash` do profile.ini), mantendo os nomes
e tamanhos esperados pelo Info.plist.

Uso: make-launch-images.py <imagem-origem> <pasta-do-bundle>
"""

from __future__ import print_function

import os
import sys

from PIL import Image, ImageOps

# Mesmos nomes/tamanhos copiados pelo alvo ios7bundle em ports.mk.
LAUNCH_IMAGES = (
    ("LaunchImage-700-568h@2x.png", (640, 1136)),
    ("LaunchImage-700-Landscape@2x~ipad.png", (2048, 1536)),
    ("LaunchImage-700-Landscape~ipad.png", (1024, 768)),
    ("LaunchImage-700-Portrait@2x~ipad.png", (1536, 2048)),
    ("LaunchImage-700-Portrait~ipad.png", (768, 1024)),
    ("LaunchImage-800-Portrait-736h@3x.png", (1242, 2208)),
    ("LaunchImage-800-Landscape-736h@3x.png", (2208, 1242)),
    ("LaunchImage-800-667h@2x.png", (750, 1334)),
)


def main(argv):
    if len(argv) != 3:
        print(__doc__, file=sys.stderr)
        return 1

    source, bundle_dir = argv[1], argv[2]
    if not os.path.isfile(source):
        print("erro: imagem de splash ausente: %s" % source, file=sys.stderr)
        return 1
    if not os.path.isdir(bundle_dir):
        print("erro: bundle ausente: %s" % bundle_dir, file=sys.stderr)
        return 1

    image = Image.open(source).convert("RGB")
    for name, size in LAUNCH_IMAGES:
        # Preenche a tela mantendo a proporcao; para 4:3 (iPad) nao ha corte.
        fitted = ImageOps.fit(image, size, method=Image.LANCZOS, centering=(0.5, 0.5))
        fitted.save(os.path.join(bundle_dir, name), "PNG", optimize=True)
        print("  %s (%dx%d)" % (name, size[0], size[1]))

    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
