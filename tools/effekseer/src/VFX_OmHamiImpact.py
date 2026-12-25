from vfxkit.primitives import *


def recipe():
    ember_hot = (255, 228, 152, 255)
    ember = (255, 118, 34, 248)
    crimson = (182, 34, 20, 235)
    ash = (176, 174, 170, 205)
    soot = (48, 42, 40, 235)

    return effect('OmHamiImpact', 'Om Hami Smoke Cane Smash', 'hit', 'fire', .28, [
        shadow('Soot Backing', soot, 2.05, life=14, delay=0, position=[0, -.06, 0]),
        flash('Cane Flash', ember_hot, 1.35, life=4, delay=0, angle=32, emissive=1.9, position=[0, -.06, .1]),
        sprite('Ember Flare', 'T_Flare01', life=6, delay=0, blend='Add',
               size=1.45, size_end=2.25, easing='EaseOutCubic',
               emissive=1.85, fade_in=0, fade_out=4, position=[0, -.06, .1],
               **ramp((0, WHITE), (40, ember), (100, fade(crimson, 0)))),
        smoke('Ash Billow', ash, count=6, size=(.72, 1.05), grow=1.75,
              life=(11, 15), delay=1, fade_in=1, fade_out=6, rise=.0014,
              position=[0, -.06, 0],
              spawn=dict(shape='Sphere', radius=[.05, .28], rotate=False),
              velocity=[[.02, .06], [.005, .025], [-.006, .006]]),
        radial_sparks('Cigarette Embers', 18, ember_hot, crimson,
                      distance=(.8, 2.1), life=(10, 15), delay=1,
                      width=.14, length=(.42, .82), gravity=.0028, emissive=2.0,
                      position=[0, -.06, 0],
                      **spray([[.20, 1.85], [-.25, 1.05], [-.2, .2]])),
        debris('Cinder Chunks', 7, [[.25, 1.4], [-.15, .8], [-.2, .2]],
               color=(62, 48, 44, 248), size=(.15, .26), life=(11, 15), delay=1,
               gravity=.003, position=[0, -.06, 0]),
    ], peak=.035, delivery=MELEE,
       design='Heavy cane smash flash bursting billowing ash smoke and glowing cigarette embers.')