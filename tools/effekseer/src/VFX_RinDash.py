from vfxkit.primitives import *


def recipe():
    rose = (232, 34, 148, 250)
    gold = (255, 206, 72, 250)
    dark_rose = (78, 12, 52, 225)

    def crescent(name, size, rot, color, life, delay=1, blend='Add', emissive=1.05):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        return sprite(name, 'T_Slash02', color, life=life, delay=delay, blend=blend,
                      size=size, size_curve=[[0, .65], [24, 1.0], [100, 1.18]],
                      billboard='Fixed', rotation=[0, 0, rot], position=[-.18, 0, 0],
                      alpha_texture='T_NoiseStreak01',
                      cutoff=dict(start=0, end=.86, easing='EaseInQuadratic'),
                      fade_in=0, fade_out=max(2, life * .4), **extra)

    def slip(name, y, color, length, width, life, delay=1, emissive=1.25):
        return slice_line(name, color, length, width=width, delay=delay, life=life,
                          fade_out=life * .42, rotation=[0, 0, 0], emissive=emissive,
                          position=[-.22, y, 0], billboard='Fixed',
                          alpha_texture=tex('T_NoiseStreak01'),
                          cutoff=dict(start=.08, end=.88, easing='EaseInQuadratic'),
                          travel=dict(end=[-.98, 0, 0], easing='EaseOutQuartic'))

    return effect('RinDash', 'Rin Hover Ribbon Dash', 'dash', 'holy', .20, [
        shadow('Hover Backing', dark_rose, 1.9, life=10, delay=0, position=[-.18, 0, 0]),
        flash('Ribbon Break', WHITE, .72, life=3, delay=1, angle=45, position=[-.08, 0, 0]),
        crescent('Rose Underlay', 2.40, 68, dark_rose, 11, delay=1, blend='Blend'),
        crescent('Rose Crescent', 2.30, 68, rose, 10, delay=1, emissive=1.05),
        crescent('Gold Crescent', 1.88, 78, gold, 9, delay=2, emissive=1.3),
        slip('Slip High', .32, rose, 2.85, .22, 8, delay=1, emissive=1.2),
        slip('Slip Mid', .0, gold, 3.25, .18, 9, delay=1, emissive=1.3),
        slip('Slip Mid Core', .0, WHITE, 2.45, .07, 6, delay=1, emissive=1.5),
        slip('Slip Low', -.30, rose, 2.75, .18, 8, delay=2, emissive=1.2),
        sprite('Star Wake', 'T_Star01',
               count=12, delay=1, life=[9, 11],
               blend='Add', emissive=1.35,
               size=.40, size_end=.12, fade_in=1, fade_out=3,
               rotation=[0, 0, [-180, 180]], spin=[0, 0, [-6, 6]],
               spawn=dict(shape='Sphere', radius=[.28, .62], rotate=False),
               position=[-.68, -.04, 0],
               velocity=[[-.078, -.035], [.005, .022], [-.008, .008]],
               forces=[dict(type='Turbulence', power=.0045, scale=5)],
               **ramp((0, WHITE), (40, gold), (100, fade(rose, 140)))),
    ], attach='body', peak=.04, delivery=SELF,
       design='Nested rose-gold crescents, tapered slipstream streaks, and spinning star wake.')
