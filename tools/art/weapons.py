"""Armas das classes dos heróis (ver docs/04_Sistemas/Classes e Habilidades.md).

Cada herói tem quatro classes e cada classe empunha uma arma. A arma de
origem de cada herói (espada longa, malho) fica no módulo dele; as outras
moram aqui. A variável de ambiente ``BLIGHT_WEAPON`` escolhe qual desenhar:

    BLIGHT_WEAPON=daggers python tools/art/gen_hero.py

Toda arma grava os marcadores ``weapon_base`` e ``weapon_tip`` (o jogo prende
o rastro do golpe neles).
"""
from __future__ import annotations

import os

import numpy as np

from rig import Placer, Pose, Skeleton, unit, vec
from sdf import Scene

#: Arma pedida na linha de comando (vazio = a arma de origem do herói).
CHOSEN = os.environ.get("BLIGHT_WEAPON", "")

#: arma -> (estilo dos golpes em hero_poses.make_pose, duas mãos no cabo)
STYLES = {
    "daggers": ("slash", False),
    "shovel": ("slash", True),
    "crossbow": ("thrust", False),
    "censer": ("slash", False),
    "scourge": ("slash", False),
    "candle": ("staff", True),
}


def style_of(weapon: str, default_two_handed: bool) -> tuple[str, bool]:
    return STYLES.get(weapon, ("slash", default_two_handed))


def _cross(s: Skeleton, w: np.ndarray) -> np.ndarray:
    return unit(np.cross(w, s.spine) if abs(float(w @ s.spine)) < 0.95 else np.cross(w, s.forward))


def daggers(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """Par de facas de esfola: lâmina curta e larga, uma em cada mão."""
    w = s.weapon
    mirrored = unit(w - 2.0 * float(w @ s.side) * s.side)
    for hand, direction, main in ((s.hand_r, w, True), (s.hand_l, mirrored, False)):
        guard = _cross(s, direction)
        scene.capsule(p(hand - direction * 1.8), p(hand + direction * 1.4), 0.8, 0.8, "leather", -1)
        scene.sphere(p(hand - direction * 2.2), 0.9, "gold", 0, priority=True, metal=True)
        scene.capsule(p(hand + direction * 1.6 - guard * 1.5), p(hand + direction * 1.6 + guard * 1.5), 0.7, 0.7, "gold", 0,
                      priority=True, metal=True)
        scene.slab(p(hand + direction * 1.8), p(hand + direction * 9.5), p(guard), 1.5, 1.1, 0.4, "silver", 1, priority=True, metal=True)
        scene.slab(p(hand + direction * 9.5), p(hand + direction * 12.0), p(guard), 1.1, 0.1, 0.4, "silver", 2, priority=True, metal=True)
        scene.sphere(p(hand + direction * 4.0), 0.6, "crimson", 2, emissive=True, priority=True)
        if main:
            scene.mark("weapon_base", p(hand + direction * 2.0))
            scene.mark("weapon_tip", p(hand + direction * 12.0))


def shovel(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """Pá de coveiro: cabo comprido, lâmina larga afiada na borda, terra e sangue."""
    w = s.weapon
    cross = _cross(s, w)
    hand = s.hand_r
    scene.capsule(p(hand - w * 6.0), p(hand + w * 17.0), 0.9, 0.9, "wood", 0, priority=True)
    scene.capsule(p(hand - w * 6.4 - cross * 1.8), p(hand - w * 6.4 + cross * 1.8), 0.9, 0.9, "wood", 1, priority=True)  # punho em T
    scene.sphere(p(hand + w * 16.5), 1.4, "gold", -1, priority=True, metal=True)
    head = hand + w * 17.5
    scene.slab(p(head), p(head + w * 7.0), p(cross), 3.6, 3.2, 0.5, "iron", 2, priority=True, metal=True)
    scene.slab(p(head + w * 7.0), p(head + w * 10.0), p(cross), 3.2, 0.6, 0.5, "silver", 1, priority=True, metal=True)
    scene.sphere(p(head + w * 6.0 + cross * 1.4), 1.2, "crimson", 0, priority=True)
    scene.sphere(p(head + w * 3.0 - cross * 1.0), 0.6, "fire", 0, emissive=True, priority=True)
    scene.mark("weapon_base", p(hand + w * 12.0))
    scene.mark("weapon_tip", p(head + w * 10.0))


def crossbow(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """Besta de repetição: coronha de madeira, arco de ferro e o virote em brasa."""
    w = s.weapon
    cross = _cross(s, w)
    hand = s.hand_r
    scene.capsule(p(hand - w * 4.0), p(hand + w * 9.0), 1.2, 1.0, "wood", 1, priority=True)
    scene.sphere(p(hand - w * 4.4), 1.4, "leather", 0, priority=True)
    tip = hand + w * 8.5
    for sign in (1.0, -1.0):
        scene.capsule(p(tip), p(tip + cross * 6.2 * sign - w * 2.6), 1.0, 0.5, "iron", 2, priority=True, metal=True)
        scene.capsule(p(tip + cross * 6.2 * sign - w * 2.6), p(hand + w * 1.0), 0.3, 0.3, "bone", 2, priority=True)  # corda
        scene.sphere(p(tip + cross * 6.2 * sign - w * 2.6), 0.8, "gold", 0, priority=True, metal=True)
    scene.capsule(p(hand + w * 1.0), p(tip + w * 3.4), 0.5, 0.3, "silver", 2, priority=True, metal=True)   # virote
    scene.sphere(p(tip + w * 3.6), 0.7, "fire", 1, emissive=True, priority=True)
    scene.sphere(p(hand + w * 4.0 + s.spine * 1.6), 1.3, "gold", -1, priority=True, metal=True)            # tambor
    scene.mark("weapon_base", p(hand + w * 6.0))
    scene.mark("weapon_tip", p(tip + w * 3.6))


def censer(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """Turíbulo de guerra: cabo curto, corrente e a esfera de ferro em brasa."""
    w = s.weapon
    hand = s.hand_r
    scene.capsule(p(hand - w * 2.6), p(hand + w * 4.0), 0.95, 0.95, "wood", 0, priority=True)
    scene.sphere(p(hand - w * 3.0), 1.2, "gold", 0, priority=True, metal=True)
    scene.sphere(p(hand + w * 4.2), 1.1, "gold", -1, priority=True, metal=True)
    # A corrente segue o golpe com atraso e cede ao peso.
    lag = s.side * pose.swirl * 0.9 - s.forward * 0.4 * pose.sway
    ball = hand + w * 15.5 + lag - vec(0, 0, 2.6)
    links = 5
    previous = hand + w * 4.4
    for step in range(1, links + 1):
        t = step / (links + 1)
        point = (hand + w * 4.4) * (1 - t) + ball * t - vec(0, 0, 1.4 * np.sin(np.pi * t))
        scene.capsule(p(previous), p(point), 0.45, 0.45, "iron", 3 if step % 2 else 1, priority=True, metal=True)
        previous = point
    scene.capsule(p(previous), p(ball), 0.45, 0.45, "iron", 3, priority=True, metal=True)
    scene.sphere(p(ball), 3.1, "iron", 2, priority=True, metal=True)
    scene.sphere(p(ball), 2.0, "fire", 1, emissive=True, priority=True)
    for axis in (s.side, s.forward):
        for sign in (1.0, -1.0):
            scene.sphere(p(ball + axis * 2.9 * sign), 1.0, "gold", 0, priority=True, metal=True)
    scene.capsule(p(ball - vec(0, 0, 2.6)), p(ball - vec(0, 0, 4.6)), 0.9, 0.1, "silver", 0, priority=True, metal=True)
    scene.mark("weapon_base", p(hand + w * 8.0 + lag * 0.4))
    scene.mark("weapon_tip", p(ball))


def scourge(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """Flagelo: cabo de osso e três tiras de couro com ganchos, compridas."""
    w = s.weapon
    cross = _cross(s, w)
    hand = s.hand_r
    scene.capsule(p(hand - w * 2.4), p(hand + w * 3.6), 0.9, 0.8, "bone", 0, priority=True)
    scene.sphere(p(hand - w * 2.8), 1.1, "crimson", 1, priority=True)
    scene.sphere(p(hand + w * 3.8), 1.0, "gold", -1, priority=True, metal=True)
    lag = s.side * pose.swirl * 1.3 - s.forward * 0.5 * pose.sway
    tip = hand + w * 3.8
    for offset, length in ((0.0, 24.0), (1.0, 20.0), (-1.0, 21.0)):
        previous = tip
        steps = 6
        for step in range(1, steps + 1):
            t = step / steps
            wave = np.sin(t * np.pi * 1.5 + pose.flutter + offset) * 1.3 * t
            point = tip + w * length * t + cross * (offset * 2.2 * t + wave) + lag * t * t - vec(0, 0, 3.0 * t * t)
            scene.capsule(p(previous), p(point), 0.55, 0.5, "leather" if step % 2 else "crimson", 1, priority=True)
            previous = point
        scene.sphere(p(previous), 0.9, "silver", 2, priority=True, metal=True)
        if offset == 0.0:
            scene.mark("weapon_tip", p(previous))
    scene.mark("weapon_base", p(hand + w * 10.0 + lag * 0.2))


def candle(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """Círio processional: haste alta, coroa de ouro e três chamas votivas."""
    w = s.weapon
    cross = _cross(s, w)
    hand = s.hand_r
    scene.capsule(p(hand - w * 8.0), p(hand + w * 16.0), 0.85, 0.85, "wood", 0, priority=True)
    scene.sphere(p(hand - w * 8.4), 1.1, "iron", 1, priority=True, metal=True)
    top = hand + w * 16.5
    scene.capsule(p(top - cross * 3.4), p(top + cross * 3.4), 1.0, 1.0, "gold", 0, priority=True, metal=True)
    scene.sphere(p(top), 1.7, "gold", -1, priority=True, metal=True)
    for offset, height in ((0.0, 4.6), (3.2, 3.0), (-3.2, 3.0)):
        base = top + cross * offset
        scene.capsule(p(base), p(base + w * height), 0.9, 0.8, "ivory", 2, priority=True)
        scene.sphere(p(base + w * (height + 1.2)), 1.2 if offset == 0.0 else 0.9, "fire", 2, emissive=True, priority=True)
    # Cera escorrida e uma fita carmesim amarrada na haste.
    scene.sphere(p(top - w * 1.6 + cross * 1.0), 0.8, "ivory", 1, priority=True)
    scene.capsule(p(hand + w * 9.0), p(hand + w * 9.0 - vec(0, 0, 4.0) - s.forward * pose.sway * 0.5), 0.6, 0.3, "crimson", 1, priority=True)
    scene.mark("weapon_base", p(hand + w * 10.0))
    scene.mark("weapon_tip", p(top + w * 5.8))


DRAW = {"daggers": daggers, "shovel": shovel, "crossbow": crossbow, "censer": censer, "scourge": scourge, "candle": candle}
