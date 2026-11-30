"""Regera toda a arte do jogo. Uso: python tools/art/build_all.py

Requer Python 3.10+ com numpy e Pillow. O resultado é determinístico: sem
mudar o código, os PNGs saem idênticos.
"""
import gen_collector
import gen_decals
import gen_ground
import gen_hero
import gen_husk
import gen_penitent
import gen_props

if __name__ == "__main__":
    gen_ground.main()
    gen_props.main()
    gen_decals.main()
    gen_hero.main()
    gen_penitent.main()
    gen_husk.main()
    gen_collector.main()
