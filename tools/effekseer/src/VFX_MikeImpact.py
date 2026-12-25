from vfxkit.primitives import *


def recipe():
    steel = (176, 206, 232, 248)
    steel_blue = (96, 148, 198, 240)
    iron_dark = (32, 38, 46, 235)
    weld_hot = (255, 224, 148, 255)
    weld_orange = (255, 134, 42, 245)
    dust = (86, 92, 98, 185)

    return effect('MikeImpact', 'Mike Steel Chair Bash', 'hit', 'physical', .26, [
        shadow('Iron Backing', iron_dark, 1.95, life=13, delay=0, position=[0, -.06, 0]),
        flash('Bash Flash', WHITE, .95, life=3, delay=0, angle=22, emissive=1.45, position=[0, -.06, .1]),
        sprite('Steel Cross', 'T_Cross01', life=5, delay=0, blend='Add',
               size=1.10, size_end=1.65, easing='EaseOutCubic',
               rotation=[0, 0, 18], emissive=1.30, fade_in=0, fade_out=3,
               position=[0, -.06, .1],
               **ramp((0, WHITE), (40, steel), (100, fade(steel_blue, 0)))),
        sprite('Shock Ring Dark', 'T_Ring01', iron_dark, life=13, delay=1, blend='Blend',
               size=.95, size_end=2.45, easing='EaseOutQuartic',
               rotation=[-55, 0, 12], fade_in=0, fade_out=6,
               position=[0, -.06, 0]),
        sprite('Shock Ring Steel', 'T_Ring01', life=12, delay=1, blend='Add',
               size=.88, size_end=2.35, easing='EaseOutQuartic',
               rotation=[-55, 0, 12], emissive=1.65, fade_in=0, fade_out=5,
               position=[0, -.06, 0],
               **ramp((0, WHITE), (35, steel), (100, fade(steel_blue, 0)))),
        radial_sparks('Welding Sparks', 20, weld_hot, weld_orange,
                      distance=(.9, 2.2), life=(10, 14), delay=1,
                      width=.14, length=(.44, .88), gravity=.0032, emissive=2.0,
                      position=[0, -.06, 0],
                      **spray([[.25, 1.85], [-.25, 1.15], [-.2, .2]])),
        debris('Iron Shards', 8, [[.30, 1.5], [-.20, .85], [-.2, .2]],
               color=(68, 76, 86, 250), size=(.16, .28), life=(10, 14), delay=1,
               gravity=.0035, position=[0, -.06, 0]),
        smoke('Impact Dust', dust, count=3, size=(.55, .82), grow=1.55,
              life=(11, 13), delay=2, fade_in=1, fade_out=5, rise=.0008,
              position=[0, -.08, 0]),
    ], peak=.035, delivery=MELEE,
       design='Heavy steel-silver chair bash cross, tilted shock ring, hot welding sparks, and dark iron debris.')