"""Gera a folha de sprites da Carcaça (assets/sprites/enemies/husk.png).

Um morto que a praga pôs de pé: corcunda de tumores com espinhos de osso,
costelas à mostra, mortalha em tiras, um braço inchado com garras compridas,
a algema ainda no outro pulso, olhos e pústulas acesos.
"""
from __future__ import annotations

import numpy as np

import anatomy
from common import ASSETS
from gear import cape, cloth, cloth_points, tatters
from rig import Placer, Pose, Skeleton, solve, vec
from sdf import Scene

UP = vec(0, 0, 1)
FRAME_SIZE = (140, 140)
PIVOT = (70, 102)
SCALE = 2.0
RIM_LIGHT = True
DRAMATIC = True
#: Enquadramento do retrato provisório (gen_portraits.py).
PORTRAIT = {"scale": 4.0, "offset": (0, -2), "animation": "idle"}
#: Quanto os trapos abrem para trás em cada animação.
SWAY = {"chase": 1.8, "strike": 3.0, "recover": 1.6, "stagger": -1.0, "windup": 0.2}

ANIMATIONS = {
    "spawn": {"frames": 8, "fps": 10},
    "idle": {"frames": 12, "fps": 7, "loop": True},
    "chase": {"frames": 12, "fps": 13, "loop": True},
    # Antecipação: o quadro acompanha o progresso do aviso (0 a 1).
    "windup": {"frames": 6},
    "strike": {"frames": 3, "fps": 20},
    "recover": {"frames": 4, "fps": 6},
    "stagger": {"frames": 2, "fps": 8},
    "dead": {"frames": 6, "fps": 10},
}

HUNCH = 26.0
ARM_L = vec(1.5, 3.0, -10.5)
ARM_R = vec(-1.5, 3.5, -10.0)


def base_pose() -> Pose:
    pose = Pose(pitch=HUNCH, roll=6.0)
    pose.pelvis = vec(0, -1.0, 11.0)
    pose.foot_l = vec(2.8, 0.5, 0)
    pose.foot_r = vec(-2.8, -0.5, 0)
    pose.hand_l, pose.hand_r = ARM_L.copy(), ARM_R.copy()
    pose.head = vec(0.4, 2.2, -2.6)  # cabeça caída para frente
    return pose


def make_pose(animation: str, frame: int) -> tuple[Pose, float]:
    """Devolve (pose, afundamento): o afundamento enterra o corpo no chão."""
    count = ANIMATIONS[animation]["frames"]
    t = frame / count
    phase = 2 * np.pi * t
    pose = base_pose()
    sink = 0.0
    if animation == "spawn":
        rise = (frame + 1) / count
        sink = 24.0 * (1 - rise) ** 1.3
        pose.pitch = HUNCH + 20 * (1 - rise)
        # Os braços saem primeiro, agarrando a borda da cova.
        reach = 1 - rise
        pose.hand_l = ARM_L + vec(1.0, 4.0 * reach, 14.0 * reach)
        pose.hand_r = ARM_R + vec(-1.0, 5.0 * reach, 12.0 * reach)
    elif animation == "idle":
        # Respiração rouca: o peito arfa, a cabeça pende e os braços balançam soltos, atrasados.
        breath = np.sin(phase)
        late = np.sin(phase - 1.0)
        pose.breath = breath
        pose.pitch = HUNCH - 2.0 * breath
        pose.roll = 6 + 2 * late
        pose.hand_l = ARM_L + vec(0.4 * late, 0.8 * late, 0.3 * breath)
        pose.hand_r = ARM_R + vec(-0.3 * late, 0.6 * np.sin(phase - 1.8), 0.2 * breath)
        pose.head = vec(0.4 + 0.3 * late, 2.2, -2.6 - 0.3 * breath)
    elif animation == "chase":
        swing = np.sin(phase)
        pose.pitch = HUNCH + 6
        pose.roll = 6 + 7 * swing  # manca de um lado para o outro
        pose.pelvis = vec(0.6 * swing, -0.5, 10.6 + 0.7 * abs(np.cos(phase)))
        pose.foot_l = vec(2.8, 3.6 * swing, 1.8 * max(0.0, np.cos(phase)))
        pose.foot_r = vec(-2.8, -3.2 * swing, 1.2 * max(0.0, -np.cos(phase)))
        # Braços estendidos para a presa, balançando.
        pose.hand_l = vec(1.0, 7.0 - 1.5 * swing, -4.5)
        pose.hand_r = vec(-1.0, 6.0 + 1.5 * swing, -6.0)
    elif animation == "windup":
        power = (frame + 1) / count
        pose.pitch = HUNCH - 34 * power
        pose.pelvis = vec(0, -1.0 - 1.0 * power, 11.0 + 0.6 * power)
        pose.hand_l = vec(2.0, 1.0 - 2.5 * power, -6.0 + 13.0 * power)
        pose.hand_r = vec(-2.0, 1.0 - 2.0 * power, -6.0 + 14.5 * power)
        pose.head = vec(0.4, 2.2 - 1.2 * power, -2.6 + 1.6 * power)
        pose.foot_r = vec(-2.8, -2.0 * power, 0)
    elif animation == "strike":
        # O corpo todo cai para a frente atrás das garras; o braço inchado chega por último, mais fundo.
        reach = (0.45, 0.85, 1.0)[frame]
        pose.pitch = HUNCH + 8 + 24 * reach
        pose.twist = 16 * reach
        pose.pelvis = vec(0, 2.2 * reach, 11.0 - 1.5 * reach)
        pose.foot_l = vec(2.8, 0.5 + 4.8 * reach, 0)
        pose.foot_r = vec(-2.8, -0.5 - 3.2 * reach, 0)
        pose.hand_l = vec(1.0, 6.0 + 3.0 * reach, 5.0 - 7.0 * reach)
        pose.hand_r = vec(-1.0, 5.0 + 4.8 * reach, 7.0 - 12.0 * reach)
        pose.head = vec(0.4, 2.2, -2.6 + 1.0 * reach)
    elif animation == "recover":
        # Fica um instante preso no fim do golpe e só então se recolhe, devagar.
        back = (0.0, 0.2, 0.6, 0.9)[frame]
        pose.pitch = HUNCH + 32 - 18 * back
        pose.twist = 16 * (1 - back)
        pose.pelvis = vec(0, 2.2 - 3.0 * back, 9.5 + 1.4 * back)
        pose.foot_l = vec(2.8, 5.3 - 4.4 * back, 0)
        pose.foot_r = vec(-2.8, -3.7 + 3.0 * back, 0)
        pose.hand_l = vec(1.0 + 0.5 * back, 9.0 - 5.5 * back, -2.0 - 7.5 * back)
        pose.hand_r = vec(-1.0 - 0.5 * back, 9.8 - 5.8 * back, -5.0 - 4.5 * back)
    elif animation == "stagger":
        recoil = 1.0 if frame == 0 else 0.6
        pose.pitch = HUNCH - 44 * recoil
        pose.twist = -18 * recoil
        pose.pelvis = vec(0, -2.0 * recoil, 11.0)
        pose.hand_l = vec(4.0, -1.0, -3.0)
        pose.hand_r = vec(-4.5, 0.0, -5.0)
        pose.head = vec(0.4, 0.5, -1.0)
        pose.foot_l = vec(2.8, -2.5 * recoil, 0)
    elif animation == "dead":
        keys = [  # inclinação (para trás), pelve
            (-10, vec(0, -1.5, 10.5)), (-35, vec(0, -3.0, 8.0)), (-62, vec(0, -4.5, 5.0)),
            (-84, vec(0, -5.5, 3.0)), (-90, vec(0, -5.5, 2.6)), (-90, vec(0, -5.5, 2.5)),
        ]
        pose.pitch, pose.pelvis = keys[frame]
        pose.roll = 0
        fall = min(frame / 3, 1.0)
        pose.foot_l = vec(3.0, 3.0 + 3.0 * fall, 0.8 * fall)
        pose.foot_r = vec(-3.0, 2.0 + 4.0 * fall, 0.8 * fall)
        pose.hand_l = vec(4.0 + 2.0 * fall, 0.0, -5.0 + 4.0 * fall)
        pose.hand_r = vec(-4.0 - 2.0 * fall, 0.0, -6.0 + 3.0 * fall)
        pose.head = vec(0.4, 1.0 - fall, -1.5 + fall)
    return pose, sink


def dress(scene: Scene, s: Skeleton, place: Placer, sway: float = 0.5) -> None:
    """Veste o esqueleto: carne podre, mortalha em tiras, corcunda de tumores
    com espinhos de osso e o braço direito inchado pela praga."""
    _legs(scene, s, place)
    _torso(scene, s, place, sway)
    _hump(scene, s, place)
    _head(scene, s, place)
    _arms(scene, s, place)
    _shroud(scene, s, place, sway)


def _shroud(scene: Scene, s: Skeleton, p: Placer, sway: float) -> None:
    """Resto da mortalha preso nos espinhos: uma capa rasgada, roxa de praga por dentro."""
    back = -s.forward
    top = s.chest + back * 4.6 + s.spine * 0.4
    cape(scene, p, top, back, s.side, max(float(top[2]) - 3.0, 3.0), 1.0 + sway, 0.8, "rags", "violet",
         phase=2.0 * sway, ripple=0.8, width=3.2, flare=1.3, shade=-1)


def _legs(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Pernas secas: coxa murcha, joelho ossudo, uma canela só no osso, pés com garras."""
    for index, (sign, hip, knee, ankle, sole) in enumerate(((1.0, s.hip_l, s.knee_l, s.ankle_l, s.foot_l),
                                                              (-1.0, s.hip_r, s.knee_r, s.ankle_r, s.foot_r))):
        # Uma canela já é só osso; a outra ainda tem carne e uma faixa.
        anatomy.leg(scene, p, hip, knee, ankle, "rot", "bone" if index else "rot", (-1, -2), thigh=(1.75, 1.15),
                    shin=(0.8, 0.6) if index else (1.2, 0.8), calf=0.0 if index else 1.2, cap=1.05,
                    cap_material="bone", cap_tone=0 if index else -1)
        toe = anatomy.foot(scene, p, ankle, sole, sign, "rot", -2, length=3.0, width=0.95, pointed=1.1)
        for offset in (-0.8, 0.0, 0.8):
            scene.capsule(p(toe + s.side * offset - UP * 0.1), p(toe + s.side * offset * 1.3 + vec(0, 1.2, -0.35)), 0.38, 0.12, "bone", 2,
                          priority=True)


def _torso(scene: Scene, s: Skeleton, p: Placer, sway: float) -> None:
    back = -s.forward
    # Tórax de cadáver: caixa de costelas larga, barriga funda, bacia saltada.
    anatomy.torso(scene, p, s, "rot", 0, chest=2.3, waist=1.1, hips=1.7, depth=2.0, belly_tone=-2)
    anatomy.yoke(scene, p, s, "rot", 1, radius=1.3, neck=1.1)
    # Costelas à mostra de um lado e a barriga aberta, com as tripas pendendo.
    for index in range(3):
        rib = s.chest - s.spine * (1.2 + 1.7 * index) + s.forward * 3.2
        scene.capsule(p(rib + s.side * 0.4), p(rib + s.side * 3.6 - s.forward * 1.2), 0.75, 0.6, "bone", 1, priority=True)
    # O coração da praga aceso atrás das costelas.
    scene.sphere(p(s.chest - s.spine * 2.6 + s.forward * 2.6 + s.side * 1.6), 1.7, "pustule", 1, emissive=True, priority=True)
    belly = s.pelvis + s.spine * 2.6 + s.forward * 2.6 - s.side * 0.6
    scene.sphere(p(belly), 2.5, "gore", 0)
    scene.capsule(p(belly - s.side * 0.8), p(belly - s.side * 1.4 - vec(0, 0, 4.2) + s.forward * 0.6), 1.0, 0.7, "gore", 2)
    # Mortalha: tanga em tiras e um resto de pano atravessado no ombro.
    scene.capsule(p(s.pelvis + s.spine * 1.0), p(s.pelvis - s.spine * 1.6), 3.7, 4.0, "rags", 0)
    for sign, length in ((1.0, 6.5), (-1.0, 5.0)):
        top = s.pelvis + s.forward * 3.4 * sign - s.spine * 0.5
        line = cloth_points(top, back, s.side, length, sway * (0.6 if sign > 0 else 1.2), 0.6 * sign, steps=3)
        cloth(scene, p, line, s.side, 2.6, 2.0, "rags", 1 if sign > 0 else -1, 0.7)
        tatters(scene, p, line[-1], back, s.side, 2.0, (1.8, 0.8, 2.4), sway, "rags", -1)
    sash = cloth_points(s.shoulder_l + back * 2.2 + s.spine * 0.6, back, s.side, 9.0, 1.0 + sway, 1.2, steps=3)
    cloth(scene, p, sash, s.side, 2.2, 1.6, "rags", 2, 0.7)
    tatters(scene, p, sash[-1], back, s.side, 1.6, (2.2, 1.0), sway, "rags", 0)
    scene.capsule(p(s.shoulder_l + s.spine * 0.9), p(s.chest + s.forward * 3.6 - s.side * 2.6 - s.spine * 3.0), 1.5, 1.3, "rags", 2)


def _hump(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Tumores da praga nas costas, espinhos de osso rompendo a pele e pústulas acesas."""
    back = -s.forward
    hump = s.chest + back * 2.8 + s.spine * 0.8
    scene.sphere(p(hump - s.side * 1.4), 3.7, "violet", 0)
    scene.sphere(p(hump + s.side * 2.6 - s.spine * 2.2), 2.8, "violet", -1)
    scene.sphere(p(hump - s.side * 3.4 - s.spine * 2.6 + back * 0.4), 2.2, "violet", 1)
    for side, lean, length in ((-2.4, 0.9, 8.5), (0.6, 0.5, 11.0), (3.2, 1.3, 7.0)):
        root = hump + s.side * side + s.spine * 1.6
        tip = root + s.spine * length * 0.8 + back * length * lean * 0.5 + s.side * side * 0.5
        scene.capsule(p(root), p(tip), 1.1, 0.2, "bone", 1, priority=True)
    main = hump - s.side * 2.8 + s.spine * 2.6 + back * 1.6
    scene.sphere(p(main), 1.5, "pustule", 1, emissive=True, priority=True)
    scene.sphere(p(hump + s.side * 3.4 + back * 1.6 - s.spine * 0.6), 1.0, "pustule", 0, emissive=True, priority=True)
    scene.sphere(p(s.shoulder_r + s.spine * 1.6 + back * 0.6), 0.9, "pustule", -1, emissive=True, priority=True)
    scene.mark("glow", p(main))


def _head(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Caveira com resto de carne: órbitas fundas com a brasa da praga lá
    dentro, buraco do nariz, e o maxilar caído mostrando as duas fileiras de dentes."""
    f = anatomy.head_frame(s, turn=0.3)
    with scene.blended(0.45):
        scene.sphere(p(f.on(-0.3, 0, 0.6)), 3.0, "rot", 1)
        scene.sphere(p(f.on(-0.5, -1.2, 1.5)), 2.3, "bone", -1)             # o crânio aparecendo
        scene.capsule(p(f.on(1.4, 0, -0.4)), p(f.on(2.3, 0, -1.3)), 1.9, 1.5, "bone", -1)   # maxila
    # Maxilar solto, aberto: a boca é o vão escuro entre as duas fileiras de dentes.
    jaw = f.on(1.9, 0, -3.3)
    scene.capsule(p(f.on(0.4, 0, -2.4)), p(jaw), 1.5, 1.25, "gore", -1)
    scene.capsule(p(f.on(2.9, -0.9, -2.15)), p(f.on(2.9, 0.9, -2.15)), 0.5, 0.5, "stone_dark", -4, emissive=True, priority=True)
    for side in (-1.1, -0.37, 0.37, 1.1):
        scene.sphere(p(f.on(3.3, side, -1.6)), 0.34, "bone", 3, priority=True)            # dentes de cima
        scene.sphere(p(jaw + f.fwd * 1.15 + f.side * side * 0.85 + f.up * 0.95), 0.32, "bone", 2, priority=True)
    # Órbitas escuras com o olho aceso no fundo; buraco do nariz.
    for sign in (1.0, -1.0):
        socket = f.on(2.45, 1.2 * sign, 0.25)
        scene.sphere(p(socket), 0.95, "stone_dark", -4, emissive=True, priority=True)
        scene.sphere(p(socket + f.fwd * 0.75 - f.side * 0.1 * sign), 0.5, "eye", 0, emissive=True, priority=True)
    scene.sphere(p(f.on(3.2, 0, -0.75)), 0.36, "stone_dark", -4, emissive=True, priority=True)
    # Coroa de chifres de osso: três pontas tortas para trás.
    for side, length in ((-1.9, 4.6), (0.2, 6.0), (2.1, 4.0)):
        root = f.on(-0.6, side, 2.6)
        scene.capsule(p(root), p(root + f.up * length * 0.8 - f.fwd * length * 0.55 + f.side * side * 0.4), 0.95, 0.2, "bone", 2, priority=True)
    scene.mark("head", p(f.at))


def _arms(scene: Scene, s: Skeleton, p: Placer) -> None:
    # Braço esquerdo: magro, só tendão, com a algema de quando o enterraram vivo.
    wrist = anatomy.arm(scene, p, s.shoulder_l, s.elbow_l, s.hand_l, "rot", "rot", (0, -1), upper_r=(1.35, 0.95), lower_r=(1.0, 0.7), cap=1.5)
    scene.sphere(p(s.elbow_l - s.forward * 0.5), 0.95, "bone", 0)             # cotovelo ossudo
    cuff = s.elbow_l + (wrist - s.elbow_l) * 0.8
    scene.sphere(p(cuff), 1.25, "iron", 2, priority=True, metal=True)
    for link in (1.4, 2.6):
        scene.sphere(p(cuff - vec(0, 0, link)), 0.7, "iron", 3, priority=True, metal=True)
    _claws(scene, s, p, wrist, s.hand_l, 1.0, 2.8, (-0.8, 0.0, 0.8))
    # Braço direito: inchado de praga, mão enorme, garras compridas de osso.
    wrist = anatomy.arm(scene, p, s.shoulder_r, s.elbow_r, s.hand_r, "rot", "violet", (0, 1), upper_r=(2.0, 1.7), lower_r=(2.1, 1.5), cap=2.5)
    scene.sphere(p(s.shoulder_r - s.side * 0.9 + s.spine * 0.4), 1.9, "violet", 0)
    scene.sphere(p(s.elbow_r - s.forward * 0.8), 1.3, "bone", -1)
    tip = _claws(scene, s, p, wrist, s.hand_r, 1.7, 7.0, (-1.5, -0.5, 0.5, 1.5))
    scene.mark("weapon_base", p(s.elbow_r))
    scene.mark("weapon_tip", p(tip))


def _claws(scene: Scene, s: Skeleton, p: Placer, wrist, hand, palm: float, length: float, spread: tuple[float, ...]):
    """Mão de verdade: palma chata saindo do punho, um osso por dedo abrindo
    em leque, e a garra na ponta de cada um. Devolve a ponta da garra do meio."""
    along = hand - wrist
    along = along / max(float(np.linalg.norm(along)), 1e-6)
    reach = s.forward * 0.75 - s.spine * 0.66
    across = s.side - along * float(s.side @ along)
    across = across / max(float(np.linalg.norm(across)), 1e-6)
    knuckles = hand + along * palm * 0.6
    scene.slab(p(wrist), p(knuckles), p(across), palm * 0.7, palm, palm * 0.5, "rot", -1)
    tips = []
    for offset in spread:
        root = knuckles + across * offset * palm * 0.55
        joint = root + (along * 0.5 + reach * 0.5) * length * 0.3 + across * offset * 0.4
        tips.append(joint + reach * length * 0.75 + across * offset * 0.5)
        scene.capsule(p(root), p(joint), 0.5, 0.42, "bone", 0, priority=True)
        scene.capsule(p(joint), p(tips[-1]), 0.5, 0.12, "bone", 2, priority=True)
    return tips[len(tips) // 2]


def frame_scene(animation: str, frame: int, direction: int) -> Scene:
    return build_scene(animation, frame, Placer(direction))


def build_scene(animation: str, frame: int, place) -> Scene:
    """Monta o quadro com um posicionador qualquer (o retrato usa um próprio)."""
    pose, sink = make_pose(animation, frame)
    pose.pelvis = pose.pelvis - vec(0, 0, sink)
    pose.foot_l = pose.foot_l - vec(0, 0, sink)
    pose.foot_r = pose.foot_r - vec(0, 0, sink)
    scene = Scene(clip_ground=sink > 0)
    dress(scene, solve(pose, torso=9.0, neck=1.0, head=3.0, shoulder=4.8, hip=2.6), place, SWAY.get(animation, 0.5))
    return scene


def main(preview_dir=None, only=None):
    import sheet
    print("Carcaça:")
    if preview_dir:
        return sheet.build("gen_husk", preview_dir / "husk.png", preview_dir / "husk.json", only)
    return sheet.build("gen_husk", ASSETS / "sprites" / "enemies" / "husk.png", ASSETS / "sprites" / "enemies" / "husk.json")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None, sys.argv[2:] or None)
