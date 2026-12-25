from vfxkit.primitives import *


def recipe():
    rose = (225, 24, 132, 255)
    dark_rose = (48, 6, 36, 250)
    gold = (255, 185, 28, 255)

    def x_crescent(name, size, rot, color, delay, life, blend='Add', emissive=1.1, spin_z=0):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        return sprite(name, 'T_Slash02', color, life=life, delay=delay, blend=blend,
                      size=size, size_curve=[[0, .52], [24, .96], [100, 1.32]],
                      billboard='Fixed', rotation=[0, 0, rot], spin=[0, 0, spin_z],
                      position=[0, -.20, .1],
                      alpha_texture='T_NoiseStreak01',
                      alpha_scroll=[-.05, 0],
                      cutoff=dict(start=.04, end=.78, easing='EaseInQuadratic'),
                      fade_in=0, fade_out=3, **extra)

    return effect('RinImpact', 'Rin Astral Ribbon', 'slash', 'holy', .27, [
        shadow('Velvet Backing', dark_rose, 1.85, life=13, delay=1, position=[0, -.20, 0]),
        flash('Star Contact', WHITE, .82, life=3, delay=1, angle=45, emissive=1.55, position=[0, -.20, .1]),
        x_crescent('Rose Underlay', 2.10, 215, dark_rose, 1, 14, blend='Blend', spin_z=-6),
        x_crescent('Rose Crescent', 1.86, 215, rose, 1, 14, emissive=1.05, spin_z=-6),
        x_crescent('Rose Core', 1.48, 215, WHITE, 1, 3, emissive=1.25, spin_z=-6),
        x_crescent('Gold Underlay', 2.04, 135, dark_rose, 1, 14, blend='Blend', spin_z=6),
        x_crescent('Gold Crescent', 1.80, 135, gold, 1, 14, emissive=1.00, spin_z=6),
        x_crescent('Gold Core', 1.42, 135, WHITE, 1, 3, emissive=1.20, spin_z=6),
        sprite('Astral Stars', 'T_Star01', count=14, delay=1, life=[13, 15],
               blend='Add', emissive=1.35,
               size=.44, size_end=.18, fade_in=0, fade_out=3,
               rotation=[0, 0, [-180, 180]], spin=[0, 0, [-7, 7]],
               position=[0, -.20, 0],
               forces=[dict(type='Gravity', gravity=[0, .0016, 0]),
                       dict(type='Turbulence', power=.0035, scale=5)],
               **spray([[-1.75, 1.75], [-.35, 1.35], [-.20, .20]], radius=.12),
               **ramp((0, WHITE), (40, gold), (100, fade(rose, 140)))),
        sprite('Ribbon Flecks', 'T_Spark01', count=12, delay=2, life=[12, 14],
               blend='Add', emissive=1.20,
               scale_start=[.12, .52, 1], scale_end=[.06, .20, 1],
               billboard='Fixed', rotation=[0, 0, [-65, 65]],
               position=[0, -.20, 0],
               fade_in=0, fade_out=3,
               **spray([[-1.55, 1.55], [-.25, 1.15], [-.20, .20]], radius=.10),
               **ramp((0, gold), (45, rose), (100, fade(dark_rose, 140)))),
    ], peak=.045, delivery=MELEE,
       design='Open crossing rose-gold painted X-crescents bursting spinning astral stars.')
