"""Build script for Paperfold Chronicles SFX & stereo ambience library.

Uses the installed sound-effects skill (sfxkit) + FSD50K CC0 recordings
and layered synthesis tailored to a warm cardboard-and-paper diorama world.
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, r"C:\Users\schre\.codex\skills\sound-effects\scripts")
from sfxkit import (
    bp,
    clip,
    crack,
    decay,
    hp,
    looped,
    lp,
    modal,
    noise,
    rec,
    rumble,
    save,
    sound,
    take,
    thump,
    tone,
    whoosh,
    wind,
)

OUT_DIR = Path(__file__).resolve().parent.parent / "audio_build"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def build_project() -> None:
    sounds = [
        # --- Movement & Paper-Craft Foley ---
        sound(
            "step",
            "foley",
            "Soft footstep on hollow corrugated cardboard deck.",
            [
                rec("fsd50k-eval", [
                    take("427684", 0.044, gain=6),
                    take("427684", 0.587, gain=3),
                    take("427684", 1.127, gain=14),
                    take("427684", 1.646, gain=13),
                ], 0.0, 0.22, filt=lp(2400)),
                thump(0.0, 145, 72, 0.08, gain=-14),
            ],
            variants=4,
            vary={"pitch_cents": 45, "gain_db": 1.2},
            trim_db=-8,
        ),
        sound(
            "jump",
            "foley",
            "Light upward hop off cardboard with soft paper puff.",
            [
                whoosh(0.0, 0.16, 280, 950, gain=-8, q=1.8, peak=0.45),
                tone(0.0, 0.16, [[0.0, 195], [0.16, 460]], wave="triangle", env=decay(0.16, 0.008), gain=-10),
            ],
            variants=3,
            vary={"pitch_cents": 50, "gain_db": 1.0},
            trim_db=-4,
        ),

        # --- Improved Machete Slash & Impact ---
        sound(
            "slash",
            "foley",
            "Crisp machete cleave combining recorded blade swoosh with thin metallic air ring.",
            [
                rec("fsd50k-eval", [
                    take("263595", 0.0, gain=0),
                    take("268227", 0.0, gain=2),
                    take("268226", 0.0, gain=3),
                ], 0.0, 0.34, filt=hp(260), env=clip(0.34, 0.005, 0.09)),
                whoosh(0.01, 0.20, 620, 2600, gain=-10, q=2.2, peak=0.42),
                modal(0.02, 0.16, 2100, 140, modes=3, hardness=0.7, gain=-26),
            ],
            variants=3,
            vary={"pitch_cents": 55, "gain_db": 1.0},
            trim_db=-1,
        ),
        sound(
            "slash_hit",
            "impact",
            "Punchy machete strike on cardboard enemy or prop.",
            [
                crack(0.0, gain=-2, cutoff=3200, length=0.010),
                rec("fsd50k-eval", [take("369710", 0.0, gain=0), take("103999", 0.0, gain=1, library="fsd50k-dev")], 0.0, 0.18, filt=lp(3200)),
                thump(0.0, 185, 68, 0.12, gain=-6),
                modal(0.004, 0.12, 1650, 110, modes=3, hardness=0.8, gain=-20),
            ],
            variants=3,
            vary={"pitch_cents": 45, "gain_db": 1.0},
            trim_db=0,
        ),
        sound(
            "vine_cut",
            "foley",
            "Tearing cardboard jungle vines apart cleanly.",
            [
                rec("fsd50k-dev", [take("90801", 2.757, gain=2), take("343098", 0.0, gain=1, library="fsd50k-eval"), take("90801", 3.411, gain=1)], 0.0, 0.34, filt=hp(240), env=clip(0.34, 0.004, 0.08)),
                whoosh(0.0, 0.22, 420, 1800, gain=-12, q=1.5, peak=0.35),
            ],
            variants=3,
            vary={"pitch_cents": 60, "gain_db": 1.0},
            trim_db=-1,
        ),

        # --- Swinging Liana ---
        sound(
            "vine_grab",
            "foley",
            "Catching a hanging twine liana and leaves.",
            [
                rec("fsd50k-dev", [take("405320", 0.078, gain=3)], 0.0, 0.18, filt=bp(1400, 0.9), env=decay(0.18, 0.004)),
                thump(0.0, 130, 68, 0.09, gain=-10),
            ],
            variants=2,
            vary={"pitch_cents": 45},
            trim_db=-4,
        ),
        sound(
            "vine_swing",
            "foley",
            "Airy whoosh through jungle canopy while swinging on a vine.",
            [
                whoosh(0.0, 0.42, 260, 1150, gain=-8, q=1.8, peak=0.52),
            ],
            variants=2,
            vary={"pitch_cents": 50},
            trim_db=-9,
        ),

        # --- Crossbow & Bolts ---
        sound(
            "bow_shoot",
            "foley",
            "Crossbow release combining real bow twang with wooden latch snap.",
            [
                rec("fsd50k-eval", [take("394185", 0.0, gain=0), take("394178", 0.0, gain=0)], 0.0, 0.32, env=clip(0.32, 0.002, 0.08)),
                crack(0.0, gain=-8, cutoff=2800, length=0.007),
            ],
            variants=2,
            vary={"pitch_cents": 35},
            trim_db=0,
        ),
        sound(
            "bolt_stick",
            "impact",
            "Wooden dowel bolt thunking firmly into cardboard wall or target.",
            [
                rec("fsd50k-eval", [take("369710", 0.0, gain=0), take("103999", 0.0, gain=1, library="fsd50k-dev")], 0.0, 0.18),
                thump(0.0, 210, 82, 0.08, gain=-10),
            ],
            variants=3,
            vary={"pitch_cents": 50},
            trim_db=-2,
        ),
        sound(
            "bolt_hit_enemy",
            "impact",
            "Punchy meaty cardboard-creature thwack when a crossbow bolt strikes an enemy.",
            [
                rec("fsd50k-dev", [take("348244", 0.0, gain=0), take("332661", 0.0, gain=1), take("71274", 0.0, gain=0)], 0.0, 0.22, filt=lp(3400), env=clip(0.22, 0.002, 0.07)),
                crack(0.0, gain=-5, cutoff=3600, length=0.012),
                thump(0.0, 175, 58, 0.12, gain=-5),
            ],
            variants=3,
            vary={"pitch_cents": 45, "gain_db": 0.8},
            trim_db=0,
        ),
        sound(
            "enemy_hurt",
            "voice",
            "Short stylized creature yelp/grunt on taking damage.",
            [
                rec("fsd50k-dev", [take("208032", 0.248, gain=6), take("208032", 0.196, gain=8)], 0.0, 0.18, filt=bp(1100, 0.7), env=clip(0.18, 0.006, 0.07)),
                tone(0.0, 0.16, [[0.0, 380], [0.16, 220]], wave="triangle", env=decay(0.16, 0.006), gain=-11),
            ],
            variants=3,
            vary={"pitch_cents": 95, "gain_db": 1.0},
            trim_db=-2,
        ),
        sound(
            "enemy_scream",
            "voice",
            "Comical dramatic cardboard-creature defeat cry.",
            [
                rec("fsd50k-dev", [take("320247", 0.273, gain=0), take("169811", 0.12, gain=2)], 0.0, 0.42, filt=lp(3400), env=clip(0.42, 0.010, 0.14)),
                tone(0.0, 0.38, [[0.0, 560], [0.38, 165]], wave="saw", filt=lp(1400), env=decay(0.38, 0.008), gain=-14),
            ],
            variants=3,
            vary={"pitch_cents": 110, "gain_db": 1.0},
            trim_db=-2,
        ),
        sound(
            "player_scream",
            "voice",
            "Expressive male explorer scream when falling onto spikes/traps or being defeated.",
            [
                rec("fsd50k-eval", [take("203594", 0.106, gain=0), take("345450", 0.087, gain=1, library="fsd50k-dev"), take("343954", 0.136, gain=0, library="fsd50k-dev")], 0.0, 0.62, filt=lp(4200), env=clip(0.62, 0.005, 0.14)),
            ],
            variants=3,
            vary={"pitch_cents": 45, "gain_db": 0.6},
            trim_db=-1,
        ),
        sound(
            "spider_hiss",
            "voice",
            "Sharp jungle spider hiss when lunging or recoiling from light.",
            [
                rec("fsd50k-dev", [take("234782", 0.0, gain=0)], 0.0, 0.28, filt=hp(1100), env=clip(0.28, 0.01, 0.10)),
                noise(0.0, 0.22, color="white", env=decay(0.22, 0.008), filt=bp(4200, 1.4), gain=-12),
            ],
            variants=2,
            vary={"pitch_cents": 70},
            trim_db=-4,
        ),
        sound(
            "guardian_cry",
            "voice",
            "Low fierce temple guardian war grunt on attack windup.",
            [
                rec("fsd50k-dev", [take("372535", 0.05, gain=0)], 0.0, 0.44, filt=lp(1600), env=clip(0.44, 0.01, 0.14)),
                tone(0.0, 0.34, [[0.0, 165], [0.18, 198], [0.34, 128]], wave="saw", filt=lp(750), env=decay(0.34, 0.012), gain=-12),
            ],
            variants=2,
            vary={"pitch_cents": 55},
            trim_db=-2,
        ),
        sound(
            "bat_screech",
            "voice",
            "High chirping cave bat screech on swoop or flashlight recoil.",
            [
                rec("fsd50k-eval", [take("288941", 0.0, gain=0)], 0.0, 0.26, filt=hp(900), env=clip(0.26, 0.008, 0.09)),
                tone(0.0, 0.18, [[0.0, 2100], [0.09, 3200], [0.18, 1850]], wave="sine", env=decay(0.18, 0.005), gain=-12),
            ],
            variants=2,
            vary={"pitch_cents": 80},
            trim_db=-4,
        ),
        sound(
            "beetle_clack",
            "foley",
            "Crisp chitinous shell clack when cave beetle charges.",
            [
                rec("fsd50k-dev", [take("338219", 0.0, gain=0), take("338220", 0.0, gain=0)], 0.0, 0.16, filt=hp(500), env=clip(0.16, 0.002, 0.05)),
                modal(0.015, 0.09, 980, 70, modes=3, hardness=0.8, gain=-14),
            ],
            variants=2,
            vary={"pitch_cents": 65},
            trim_db=-3,
        ),
        sound(
            "chomper_snap",
            "impact",
            "Crunchy snap-paper flytrap jaw clamping shut.",
            [
                rec("fsd50k-dev", [take("382660", 0.304, gain=6)], 0.0, 0.20, filt=lp(3800), env=clip(0.20, 0.002, 0.06)),
                rec("fsd50k-eval", [take("403645", 0.0, gain=-2)], 0.0, 0.18, filt=hp(400), env=clip(0.18, 0.002, 0.05)),
                thump(0.0, 190, 70, 0.09, gain=-6),
            ],
            variants=2,
            vary={"pitch_cents": 55},
            trim_db=-1,
        ),
        sound(
            "hornet_buzz",
            "foley",
            "Close buzzing origami wasp wings while patrolling or hovering.",
            [
                rec("fsd50k-eval", [take("398487", 0.0, gain=2), take("398486", 0.0, gain=1)], 0.0, 0.56, filt=bp(900, 0.45), env=clip(0.56, 0.04, 0.16)),
                tone(0.0, 0.52, [[0.0, 215], [0.26, 232], [0.52, 208]], wave="saw", filt=bp(620, 1.2), env=clip(0.52, 0.05, 0.14), gain=-16),
            ],
            variants=2,
            vary={"pitch_cents": 60},
            trim_db=-7,
        ),
        sound(
            "hornet_sting",
            "impact",
            "Sharp darting wasp sting dive and needle prick.",
            [
                whoosh(0.0, 0.16, 980, 3400, gain=-6, q=2.4, peak=0.35),
                crack(0.06, gain=-6, cutoff=4200, length=0.008),
                modal(0.06, 0.12, 2600, 90, modes=3, hardness=0.85, gain=-18),
            ],
            variants=2,
            vary={"pitch_cents": 55},
            trim_db=-2,
        ),
        sound(
            "hornet_die",
            "voice",
            "Descending sputter-buzz pop when an origami wasp is defeated.",
            [
                rec("fsd50k-eval", [take("398486", 0.0, gain=1)], 0.0, 0.34, filt=bp(950, 0.55), env=clip(0.34, 0.01, 0.16)),
                tone(0.0, 0.30, [[0.0, 260], [0.30, 82]], wave="saw", filt=lp(980), env=decay(0.30, 0.008), gain=-10),
                crack(0.0, gain=-10, cutoff=2800, length=0.008),
            ],
            variants=2,
            vary={"pitch_cents": 70},
            trim_db=-3,
        ),
        sound(
            "bug_die",
            "impact",
            "Crisp chitinous pop-squish when a beetle is defeated.",
            [
                rec("fsd50k-dev", [take("369122", 0.0, gain=0)], 0.0, 0.18, filt=lp(3200), env=clip(0.18, 0.002, 0.06)),
                tone(0.0, 0.16, [[0.0, 340], [0.16, 95]], wave="triangle", env=decay(0.16, 0.004), gain=-9),
                crack(0.0, gain=-8, cutoff=3400, length=0.007),
            ],
            variants=2,
            vary={"pitch_cents": 80},
            trim_db=-2,
        ),
        sound(
            "spider_squish",
            "impact",
            "Juicy cardboard-splat squish when a jungle or cave spider is defeated.",
            [
                rec("fsd50k-dev", [take("360942", 0.0, gain=0), take("361030", 0.0, gain=0)], 0.0, 0.34, filt=lp(3400), env=clip(0.34, 0.003, 0.10)),
                thump(0.0, 190, 62, 0.12, gain=-10),
            ],
            variants=2,
            vary={"pitch_cents": 70},
            trim_db=-1,
        ),
        sound(
            "dart_deflect",
            "impact",
            "Crisp metallic machete ping deflecting an incoming enemy blowdart.",
            [
                rec("fsd50k-dev", [take("326802", 0.103, gain=0), take("118799", 0.011, gain=0, library="fsd50k-eval")], 0.0, 0.26, filt=hp(420), env=clip(0.26, 0.002, 0.10)),
                modal(0.0, 0.18, 2200, 110, modes=3, hardness=0.9, gain=-14),
            ],
            variants=2,
            vary={"pitch_cents": 55},
            trim_db=0,
        ),
        sound(
            "totem_crumble",
            "impact",
            "Hollow wooden and cardboard clatter when a carved tiki totem collapses.",
            [
                rec("fsd50k-dev", [take("349265", 0.0, gain=0), take("349264", 0.0, gain=0)], 0.0, 0.44, filt=lp(2800), env=clip(0.44, 0.005, 0.14)),
                thump(0.0, 155, 58, 0.18, gain=-6),
            ],
            variants=2,
            vary={"pitch_cents": 50},
            trim_db=-2,
        ),
        sound(
            "blowpipe_fire",
            "foley",
            "Sharp hunter bamboo blowgun puff launching an aimed poison dart.",
            [
                whoosh(0.0, 0.15, 680, 2600, gain=-3, q=3.0, peak=0.30),
                crack(0.01, gain=-12, cutoff=3200, length=0.006),
            ],
            variants=2,
            vary={"pitch_cents": 45},
            trim_db=-2,
        ),
        sound(
            "jeep_engine",
            "foley",
            "Audible off-road 4x4 engine ignition and mid-range chug driving into the clearing.",
            [
                rec("fsd50k-dev", [take("242740", 0.0, gain=0)], 0.0, 1.55, filt=hp(95), env=clip(1.55, 0.08, 0.25)),
                rec("fsd50k-dev", [take("50896", 0.583, gain=-2)], 0.0, 1.45, filt=bp(650, 0.5), env=clip(1.45, 0.05, 0.22)),
            ],
            variants=1,
            trim_db=0,
        ),
        sound(
            "jeep_brake",
            "foley",
            "Gravel tire skid and suspension bounce stopping before the fallen trunk.",
            [
                rec("fsd50k-eval", [take("174936", 0.0, gain=0)], 0.0, 0.56, filt=bp(1400, 0.7), env=clip(0.56, 0.02, 0.16)),
                thump(0.28, 110, 48, 0.18, gain=-6),
            ],
            variants=1,
            trim_db=-3,
        ),
        sound(
            "bridge_snap",
            "impact",
            "Wooden suspension bridge planks cracking and collapsing into the gorge.",
            [
                rec("fsd50k-eval", [take("403645", 0.0, gain=0), take("354102", 0.0, gain=0, library="fsd50k-dev"), take("354097", 0.0, gain=0, library="fsd50k-dev")], 0.0, 0.36, env=clip(0.36, 0.004, 0.10)),
                thump(0.0, 140, 56, 0.14, gain=-8),
            ],
            variants=3,
            vary={"pitch_cents": 55},
            trim_db=-1,
        ),
        sound(
            "slope_slide",
            "foley",
            "Fast rustling leaf-and-gravel toboggan whoosh sliding down jungle slope.",
            [
                rec("fsd50k-eval", [take("174936", 0.25, gain=-1), take("174936", 1.1, gain=-1)], 0.0, 0.58, filt=bp(1600, 0.65), env=clip(0.58, 0.06, 0.18)),
                whoosh(0.0, 0.55, 380, 1450, gain=-10, q=1.5, peak=0.45),
            ],
            variants=2,
            vary={"pitch_cents": 45},
            trim_db=-6,
        ),
        sound(
            "water_splash",
            "impact",
            "Big buoyant cardboard raft splashdown at the bottom of a waterfall.",
            [
                rec("fsd50k-dev", [take("420223", 0.0, gain=2), take("243519", 0.0, gain=3)], 0.0, 0.82, env=clip(0.82, 0.01, 0.25)),
                thump(0.0, 130, 52, 0.22, gain=-8),
            ],
            variants=2,
            vary={"pitch_cents": 40},
            trim_db=-1,
        ),
        sound(
            "waterfall_roar",
            "foley",
            "Rushing cavern waterfall plunge swell while dropping on the raft.",
            [
                rec("fsd50k-eval", [take("179361", 0.0, gain=0)], 0.0, 1.10, filt=lp(2400), env=clip(1.10, 0.10, 0.30)),
                rumble(0.0, 110, 1.05, gain=-14),
            ],
            variants=1,
            trim_db=-4,
        ),
        sound(
            "bolt_pickup",
            "ui",
            "Snappy wooden pop picking a bolt back into the quiver.",
            [
                modal(0.0, 0.14, 580, 120, modes=3, hardness=0.6, gain=-6),
                tone(0.03, 0.12, [[0.0, 660], [0.12, 920]], wave="triangle", env=decay(0.12, 0.004), gain=-10),
            ],
            variants=2,
            vary={"pitch_cents": 35},
            trim_db=-3,
        ),
        sound(
            "dry_fire",
            "ui",
            "Empty crossbow latch click.",
            [
                rec("fsd50k-dev", [take("414763", 0.0, gain=0)], 0.0, 0.12, filt=hp(400)),
            ],
            variants=2,
            vary={"pitch_cents": 40},
            trim_db=-4,
        ),

        # --- Flashlight, Doors, Switches, Folding ---
        sound(
            "flashlight_click",
            "foley",
            "Tactile mechanical flashlight thumb-switch click.",
            [
                rec("fsd50k-dev", [take("242866", 0.0, gain=0), take("414763", 0.0, gain=0)], 0.0, 0.12, filt=hp(320)),
            ],
            variants=2,
            vary={"pitch_cents": 30},
            trim_db=-3,
        ),
        sound(
            "door",
            "foley",
            "Cardboard temple shutter sliding shut.",
            [
                rec("fsd50k-dev", [take("378278", 0.0, gain=-2)], 0.0, 0.42, filt=lp(2400), env=clip(0.42, 0.01, 0.10)),
                thump(0.12, 120, 48, 0.22, gain=-8),
                rumble(0.0, 150, 0.38, gain=-16),
            ],
            variants=2,
            vary={"pitch_cents": 35},
            trim_db=-2,
        ),
        sound(
            "paper_fold",
            "foley",
            "Crisp cardboard & kraft paper unfolding like a pop-up book.",
            [
                rec("fsd50k-dev", [take("405320", 0.078, gain=2), take("405320", 0.633, gain=0), take("405320", 1.141, gain=3)], 0.0, 0.38, filt=hp(260), env=clip(0.38, 0.01, 0.10)),
            ],
            variants=3,
            vary={"pitch_cents": 45},
            trim_db=-3,
        ),
        sound(
            "cardboard_pop",
            "foley",
            "Hollow cardboard cutout locking upright.",
            [
                thump(0.0, 165, 92, 0.10, gain=-4),
                rec("fsd50k-eval", [take("330523", 0.0, gain=-4)], 0.0, 0.14, filt=lp(1800)),
            ],
            variants=3,
            vary={"pitch_cents": 65},
            trim_db=-5,
        ),
        sound(
            "switch_hit",
            "impact",
            "Ancient cardboard gear switch clunking into motion with chime.",
            [
                rec("fsd50k-eval", [take("154465", 0.0, gain=0)], 0.0, 0.24, filt=lp(2600)),
                modal(0.03, 0.45, 523.25, 380, modes=4, hardness=0.5, gain=-10),
                modal(0.14, 0.50, 783.99, 420, modes=4, hardness=0.5, gain=-12),
            ],
            variants=2,
            vary={"pitch_cents": 20},
            trim_db=-1,
        ),

        # --- Pickups, Hurt, Dart, Fanfares ---
        sound(
            "coin",
            "magic",
            "Embossed brass-paper sun coin chime and clink.",
            [
                rec("fsd50k-dev", [take("368203", 0.0, gain=0), take("400113", 0.0, gain=0), take("400115", 0.0, gain=0)], 0.0, 0.26, filt=hp(600)),
                modal(0.0, 0.32, 1174.66, 360, modes=4, hardness=0.7, gain=-12),
                modal(0.06, 0.38, 1567.98, 420, modes=3, hardness=0.7, gain=-14),
            ],
            variants=3,
            vary={"pitch_cents": 25},
            trim_db=-3,
        ),
        sound(
            "heart",
            "magic",
            "Warm ascending chime when restoring a heart.",
            [
                tone(0.0, 0.22, 523.25, wave="triangle", env=decay(0.22, 0.006), gain=-8),
                tone(0.08, 0.26, 659.25, wave="triangle", env=decay(0.26, 0.006), gain=-8),
                tone(0.16, 0.34, 783.99, wave="sine", env=decay(0.34, 0.008), gain=-6),
            ],
            variants=1,
            trim_db=-3,
        ),
        sound(
            "hurt",
            "impact",
            "Dull cardboard knockback thud when taking damage.",
            [
                thump(0.0, 220, 62, 0.22, gain=-2),
                noise(0.0, 0.14, color="brown", env=decay(0.14, 0.004), filt=lp(1100), gain=-8),
            ],
            variants=2,
            vary={"pitch_cents": 40},
            trim_db=0,
        ),
        sound(
            "dart_fire",
            "foley",
            "Hollow bamboo blowdart puff from a carved tiki totem.",
            [
                whoosh(0.0, 0.14, 520, 1950, gain=-4, q=2.8, peak=0.35),
                thump(0.0, 240, 120, 0.06, gain=-14),
            ],
            variants=2,
            vary={"pitch_cents": 45},
            trim_db=-3,
        ),
        sound(
            "idol_fanfare",
            "magic",
            "Triumphant warm chime chord uncovering the Golden Paper Sun Idol.",
            [
                modal(0.00, 0.65, 523.25, 620, modes=4, hardness=0.55, gain=-8),
                modal(0.12, 0.65, 659.25, 620, modes=4, hardness=0.55, gain=-8),
                modal(0.24, 0.70, 783.99, 680, modes=4, hardness=0.55, gain=-7),
                modal(0.36, 0.95, 1046.50, 820, modes=5, hardness=0.60, gain=-6),
            ],
            variants=1,
            chain={"room": {"size": 1.3, "decay": 1.1, "mix": 0.22}},
            trim_db=-1,
        ),
        sound(
            "ko_jingle",
            "retro",
            "Playful descending cardboard standee KO jingle.",
            [
                tone(0.00, 0.20, 440.00, wave="triangle", env=decay(0.20, 0.006), gain=-7),
                tone(0.18, 0.20, 392.00, wave="triangle", env=decay(0.20, 0.006), gain=-7),
                tone(0.36, 0.20, 349.23, wave="triangle", env=decay(0.20, 0.006), gain=-7),
                tone(0.54, 0.42, [[0.0, 261.63], [0.42, 240.0]], wave="triangle", env=decay(0.42, 0.008), gain=-6),
            ],
            variants=1,
            trim_db=-2,
        ),

        # --- Seamless Stereo Ambience Loops ---
        sound(
            "amb_jungle",
            "ambience",
            "Warm jungle canopy diorama ambience with breeze, cicadas, and distant birds.",
            [
                wind(0.0, 14.0, band_hz=320, turbulence=0.18, gust_hz=0.16, gain=-18, spread=1.0),
            ]
            + looped("fsd50k-dev", "268955", 14.0, 2.5, (0.5, 8.0), filt=bp(3800, 0.7), gain=-18, pan=-0.35)
            + looped("fsd50k-dev", "268955", 14.0, 2.5, (3.2, 10.5), filt=bp(3400, 0.7), gain=-19, pan=0.35)
            + [
                rec("fsd50k-eval", "122618", 2.2, 3.2, offset=0.4, filt=hp(800), gain=-14, pan=-0.55, env=clip(3.2, 0.3, 0.5)),
                rec("fsd50k-eval", "122618", 9.0, 2.8, offset=5.1, filt=hp(900), gain=-16, pan=0.55, env=clip(2.8, 0.3, 0.5)),
            ],
            use="loop",
            loop={"seconds": 14.0},
            channels=2,
            variants=1,
            trim_db=-12,
        ),
        sound(
            "amb_cavern",
            "ambience",
            "Hollow subterranean cardboard cavern air with echoing water drips.",
            [
                noise(0.0, 14.0, color="brown", filt=lp(340), gain=-16, spread=1.0),
                wind(0.0, 14.0, band_hz=180, turbulence=0.22, gust_hz=0.12, gain=-20, spread=1.0),
                rec("fsd50k-dev", "249806", 1.4, 2.4, offset=0.0, filt=hp(420), gain=-10, pan=-0.45, env=clip(2.4, 0.05, 0.45)),
                rec("fsd50k-eval", "369989", 6.2, 3.2, offset=1.2, filt=hp(500), gain=-12, pan=0.48, env=clip(3.2, 0.15, 0.55)),
                rec("fsd50k-dev", "249806", 10.6, 2.2, offset=0.8, filt=hp(420), gain=-11, pan=0.12, env=clip(2.2, 0.05, 0.45)),
            ],
            use="loop",
            loop={"seconds": 14.0},
            channels=2,
            variants=1,
            chain={"room": {"size": 1.8, "decay": 1.4, "mix": 0.30}},
            trim_db=-12,
        ),
        sound(
            "amb_rapids",
            "ambience",
            "Rushing subterranean cavern river and echoing distant waterfall loop.",
            [
                noise(0.0, 14.0, color="brown", filt=lp(420), gain=-14, spread=1.0),
            ]
            + looped("fsd50k-dev", "411843", 14.0, 3.0, (0.5, 11.0), filt=lp(2600), gain=-12, pan=-0.28)
            + looped("fsd50k-eval", "179361", 14.0, 3.2, (1.5, 11.0), filt=lp(2100), gain=-13, pan=0.30),
            use="loop",
            loop={"seconds": 14.0},
            channels=2,
            variants=1,
            chain={"room": {"size": 1.6, "decay": 1.1, "mix": 0.24}},
            trim_db=-12,
        ),
    ]

    save(
        str(OUT_DIR / "project.json"),
        "Paperfold Chronicles",
        sounds,
        variants=3,
        seed=4207,
        style={"space": {"size": 0.45, "decay": 0.35, "mix": 0.08}, "tilt_db": -0.5},
        level={"mode": "match", "ceiling_dbtp": -1.0, "limit_db": 6.0, "target_lufs": -18.0},
        notes="CC0 FSD50K recordings + layered cardboard/paper synthesis for Paperfold Chronicles.",
    )
    print(f"Wrote {OUT_DIR / 'project.json'} with {len(sounds)} sounds.")


if __name__ == "__main__":
    build_project()
