from vfxkit.primitives import *


def recipe():
    crimson = (228, 32, 44, 250)
    amber = (255, 152, 42, 245)
    gold = (255, 198, 72, 255)
    dark_crimson = (62, 10, 16, 220)

    def crescent(name, size, rot, color, life, delay=1, blend='Add', emissive=1.05, fade_out=4):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        return sprite(name, 'T_Slash02', color, life=life, delay=delay, blend=blend,
                      scale_start=[size * .52, size * 1.20, 1],
                      scale_end=[size * .62, size * 1.44, 1],
                      easing='EaseOutCubic',
                      billboard='Fixed', rotation=[0, 0, rot], position=[-.52, -.04, 0],
                      travel=dict(end=[-.55, .10, 0], easing='EaseOutCubic'),
                      alpha_texture='T_NoiseStreak01',
                      cutoff=dict(start=0, end=.76, easing='EaseInQuadratic'),
                      fade_in=0, fade_out=fade_out, **extra)

    def silk(name, y, rot, color, length, width, life, delay=1, emissive=1.15):
        return slice_line(name, color, length, width=width, delay=delay, life=life,
                          fade_out=max(2, life * .42), rotation=[0, 0, rot], emissive=emissive,
                          position=[-.42, y, 0], billboard='Fixed',
                          alpha_texture=tex('T_NoiseStreak01'),
                          cutoff=dict(start=.08, end=.88, easing='EaseInQuadratic'),
                          travel=dict(end=[-1.25, .24, 0], easing='EaseOutQuartic'))

    return effect('ButlerDash', 'Butler Silk Dash', 'dash', 'fire', .20, [
        shadow('Dash Backing', dark_crimson, 1.35, life=8, delay=1, position=[-.42, -.04, 0]),
        crescent('Crescent Underlay', 2.30, 84, dark_crimson, 11, delay=1, blend='Blend'),
        crescent('Crescent Crimson', 2.20, 84, crimson, 10, delay=1, emissive=1.05),
        crescent('Crescent Amber', 1.88, 88, amber, 9, delay=2, emissive=1.20),
        crescent('Crescent Core', 1.70, 84, WHITE, 4, delay=1, emissive=1.80, fade_out=2),
        silk('Silk High', .30, -6, amber, 4.0, .22, 8, delay=1, emissive=1.15),
        silk('Silk Mid', -.04, 0, crimson, 4.6, .22, 9, delay=1, emissive=1.20),
        silk('Silk Mid Core', -.04, 0, WHITE, 4.4, .12, 3, delay=1, emissive=1.35),
        silk('Silk Low', -.34, 6, gold, 3.6, .20, 8, delay=2, emissive=1.15),
        sprite('Silk Slivers', 'T_Spark01', count=18, delay=1, life=[9, 11],
               blend='Add', emissive=1.35,
               scale_start=[.14, .82, 1], scale_end=[.07, .28, 1],
               billboard='Fixed', rotation=[0, 0, [62, 86]],
               position=[-.48, -.04, 0],
               fade_in=1, fade_out=3,
               **spray([[-2.45, -1.15], [.45, 1.35], [-.12, .12]], radius=.18),
               **ramp((0, WHITE), (35, gold), (100, fade(crimson, 140)))),
    ], attach='body', peak=.04, delivery=SELF,
       design='Swept-back horizontal crimson-amber fire slipstream arcs and rising ember slivers.')
