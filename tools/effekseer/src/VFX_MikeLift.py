from vfxkit.primitives import *


def recipe():
    steel = (176, 206, 232, 248)
    steel_blue = (96, 148, 198, 240)
    iron_dark = (32, 38, 46, 235)
    weld_hot = (255, 224, 148, 255)
    weld_orange = (255, 134, 42, 245)
    dust = (92, 96, 102, 185)

    return effect('MikeLift', 'Mike Heavy Jump', 'jump', 'physical', .30, [
        shadow('Kick Shadow', iron_dark, 1.65, life=14, delay=0),
        flash('Stomp Flash', WHITE, .95, life=3, delay=0, position=[0, .12, 0]),
        sprite('Ground Ring Dark', 'T_Ring01', iron_dark, life=15, delay=0, blend='Blend',
               size=.95, size_end=2.55, easing='EaseOutQuartic',
               rotation=[-72, 0, 0], fade_in=0, fade_out=7, position=[0, .06, 0]),
        sprite('Ground Ring Steel', 'T_Ring01', life=14, delay=0, blend='Add',
               size=.88, size_end=2.40, easing='EaseOutQuartic',
               rotation=[-72, 0, 0], emissive=1.75, fade_in=0, fade_out=6, position=[0, .06, 0],
               **ramp((0, WHITE), (40, steel), (100, fade(steel_blue, 0)))),
        radial_sparks('Weld Fountain', 16, weld_hot, weld_orange,
                      distance=(.7, 1.8), life=(12, 16), delay=1,
                      width=.14, length=(.38, .72), gravity=.0034, emissive=2.0,
                      **spray([[-.85, .85], [.85, 2.15], [-.25, .25]])),
        smoke('Street Dust', dust, count=5, size=(.55, .84), grow=1.7,
              life=(12, 16), delay=1, fade_in=1, fade_out=6, rise=.0010,
              position=[0, .08, 0]),
    ], attach='ground', peak=.04, delivery=SELF,
       design='Tilted steel stomp shock ring, radial street dust, and upward welding sparks.')