from vfxkit.primitives import *


def recipe():
    ember_hot = (255, 228, 152, 255)
    ember = (255, 118, 34, 248)
    crimson = (182, 34, 20, 235)
    ash = (178, 176, 172, 205)
    soot = (48, 42, 40, 235)

    return effect('OmHamiLift', 'Om Hami Smoke Leap', 'jump', 'fire', .30, [
        shadow('Soot Mark', soot, 1.65, life=14, delay=0),
        flash('Ember Snap', WHITE, .95, life=3, delay=0, position=[0, .14, 0]),
        sprite('Ember Ring Dark', 'T_Ring01', soot, life=15, delay=0, blend='Blend',
               size=.88, size_end=2.45, easing='EaseOutQuartic',
               rotation=[-72, 0, 0], fade_in=0, fade_out=7, position=[0, .06, 0]),
        sprite('Ember Ring Hot', 'T_Ring01', life=14, delay=0, blend='Add',
               size=.82, size_end=2.35, easing='EaseOutQuartic',
               rotation=[-72, 0, 0], emissive=1.80, fade_in=0, fade_out=6, position=[0, .06, 0],
               **ramp((0, ember_hot), (40, ember), (100, fade(crimson, 0)))),
        smoke('Ash Ring', ash, count=6, size=(.58, .88), grow=1.75,
              life=(12, 16), delay=1, fade_in=1, fade_out=6, rise=.0018,
              position=[0, .10, 0],
              spawn=dict(shape='Circle', radius=[.15, .45], rotate=False)),
        radial_sparks('Rising Embers', 16, ember_hot, crimson,
                      distance=(.7, 1.8), life=(12, 16), delay=1,
                      width=.14, length=(.38, .72), gravity=.0016, emissive=2.0,
                      **spray([[-.85, .85], [.85, 2.05], [-.25, .25]])),
    ], attach='ground', peak=.04, delivery=SELF,
       design='Billowing ash-smoke leap ring with glowing orange ember ring and rising cigarette embers.')