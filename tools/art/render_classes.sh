#!/bin/sh
# Regera as folhas das classes (armas alternativas). ~10 min por folha.
cd "$(dirname "$0")"
for w in daggers shovel crossbow; do BLIGHT_WEAPON=$w python gen_hero.py; done
for w in censer scourge candle; do BLIGHT_WEAPON=$w python gen_penitent.py; done
