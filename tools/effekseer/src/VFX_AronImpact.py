from vfxkit.primitives import *


def recipe():
    amber = (255, 143, 31, 255)
    rust = (255, 63, 9, 210)
    return effect('AronImpact', 'Aron Impact', 'hit', 'physical', .35, [
        glow('Glint', amber, .45, life=2),
        shadow('Ink', (41, 12, 7, 185), 2.8, life=10, delay=1),
        flash('Core', WHITE, 1.5, life=4, delay=1, angle=20),
        sprite('Star', 'T_Impact01', amber, color_end=rust, delay=1, life=9,
               size=2.45, size_curve=[[0, .42], [28, 1], [100, 1.14]],
               rotation=[0, 0, [-20, 20]], alpha_texture='T_NoiseTile01',
               cutoff=DISSOLVE, fade_in=0, fade_out=3, emissive=1.87),
        radial_sparks('Splinters', 19, (255, 209, 86, 255), rust, delay=1,
                      life=(8, 16), length=(.38, .88), distance=(.65, 1.92), gravity=.003),
        motes('Cinders', 13, amber, rust, size=(.16, .29), life=(12, 18), delay=3, rise=-.003)
    ], peak=.035, delivery=MELEE, design='Amber contact star with falling sparks.')
