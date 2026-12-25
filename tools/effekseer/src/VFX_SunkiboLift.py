from vfxkit.primitives import *


def recipe():
    sun_gold = (255, 204, 54, 250)
    ivory = (255, 246, 212, 255)
    amber = (232, 128, 24, 245)
    bronze = (72, 34, 8, 230)
    nimbus = (255, 242, 196, 210)

    return effect('SunkiboLift', 'Sunkibo Nimbus Leap', 'jump', 'holy', .30, [
        shadow('Halo Shadow', bronze, 1.65, life=14, delay=0),
        flash('Solar Kick', WHITE, .95, life=3, delay=0, position=[0, .14, 0]),
        sprite('Rune Seal', 'T_Rune02', life=15, delay=0, blend='Add',
               size=.92, size_end=2.15, easing='EaseOutQuartic',
               rotation=[-72, 0, 0], spin=[0, 0, 2.5], emissive=1.65,
               fade_in=0, fade_out=7, position=[0, .06, 0],
               **ramp((0, ivory), (45, sun_gold), (100, fade(amber, 0)))),
        sprite('Halo Ring', 'T_Ring01', life=14, delay=0, blend='Add',
               size=.78, size_end=2.55, easing='EaseOutQuartic',
               rotation=[-72, 0, 0], emissive=1.80, fade_in=0, fade_out=6, position=[0, .08, 0],
               **ramp((0, WHITE), (40, sun_gold), (100, fade(amber, 0)))),
        smoke('Nimbus Ring', nimbus, count=6, size=(.56, .84), grow=1.70,
              life=(12, 16), delay=1, fade_in=1, fade_out=6, rise=.0018,
              position=[0, .12, 0],
              spawn=dict(shape='Circle', radius=[.15, .45], rotate=False)),
        sprite('Nimbus Stars', 'T_Star01', count=12, delay=1, life=[12, 16],
               blend='Add', emissive=2.0, size=.34, size_end=.09,
               fade_in=1, fade_out=5, rotation=[0, 0, [-180, 180]], spin=[0, 0, [-7, 7]],
               position=[0, .18, 0],
               **spray([[-.95, .95], [.85, 2.10], [-.25, .25]], radius=.28),
               **ramp((0, WHITE), (40, sun_gold), (100, fade(amber, 0)))),
    ], attach='ground', peak=.04, delivery=SELF,
       design='Glowing ivory-gold nimbus cloud ring with celestial halo seal and rising golden stars.')