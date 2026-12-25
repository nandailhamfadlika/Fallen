from vfxkit.primitives import *


def recipe():
    rose = (255, 74, 172, 235)
    gold = (255, 226, 114, 250)

    seal = sprite(
        'Woven Seal', 'T_Rune02', rose,
        color_end=fade(gold, 0),
        count=1, delay=0, life=27,
        blend='Add', emissive=1.75,
        billboard='Fixed', rotation=[-90, 0, 0], position=[0, .05, 0],
        spin=[0, 0, 2.4], z_test=True,
        alpha_texture='T_NoiseTile01', cutoff=dict(start=0, end=.68, easing='EaseInQuadratic'),
        size=.94, size_curve=[[0, .45], [22, 1.25], [100, 1.52]],
        fade_in=2, fade_out=8,
    )
    ring = tilted_ring('Star Rim', gold, 1.05, life=22, delay=2,
                       tilt=(-90, 0, 0), thickness=.26, position=[0, .06, 0], z_test=True)

    return effect('RinLift', 'Rin Astral Lift', 'jump', 'holy', .45, [
        glow('Astral Seed', rose, .95, life=5),
        flash('Star Kick', WHITE, 1.15, life=4, delay=1, angle=45),
        seal,
        ring,
        motes('Ascend Stars', 16, gold, fade(rose, 0), size=(.18, .30),
              life=(18, 24), distance=(.32, .85), delay=2, rise=.0042, texture='T_Star01', emissive=2.0,
              spawn=dict(shape='Circle', radius=[.18, .55], rotate=False)),
    ], attach='ground', peak=.06, delivery=SELF,
       design='Centered flat rose-gold woven rune seal and rim lifting twinkling stars beneath feet.')
