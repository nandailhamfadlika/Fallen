from vfxkit.primitives import *


def recipe():
    crimson = (232, 34, 62, 255)
    violet = (158, 42, 238, 250)
    obsidian = (24, 8, 32, 245)
    magenta_hot = (255, 224, 248, 255)

    return effect('FallenPhase2Burst', 'Fallen Phase 2 Awakening', 'explosion', 'dark', .65, [
        shadow('Cataclysm Backing', obsidian, 3.6, life=30, delay=0, position=[0, 0, 0]),
        flash('Awakening Flash', WHITE, 2.45, life=5, delay=0, angle=24, emissive=1.95, position=[0, 0, .2]),
        sprite('Awakening Flare', 'T_Flare01', life=10, delay=0, blend='Add',
               size=2.2, size_end=4.2, easing='EaseOutCubic',
               emissive=1.85, fade_in=0, fade_out=6, position=[0, 0, .2],
               **ramp((0, WHITE), (32, crimson), (100, fade(violet, 0)))),
        sprite('Void Ring Dark', 'T_Ring01', obsidian, life=32, delay=1, blend='Blend',
               size=1.1, size_end=5.4, easing='EaseOutQuartic',
               rotation=[-65, 0, 0], fade_in=0, fade_out=14, position=[0, 0, 0]),
        sprite('Void Ring Crimson', 'T_Ring01', life=28, delay=1, blend='Add',
               size=1.0, size_end=5.1, easing='EaseOutQuartic',
               rotation=[-65, 0, 0], emissive=1.90, fade_in=0, fade_out=12, position=[0, .05, 0],
               **ramp((0, magenta_hot), (36, crimson), (100, fade(violet, 0)))),
        sprite('Void Ring Violet', 'T_Ring01', life=30, delay=4, blend='Add',
               size=.85, size_end=4.5, easing='EaseOutCubic',
               rotation=[-30, 18, 0], emissive=1.75, fade_in=0, fade_out=13, position=[0, .05, 0],
               **ramp((0, magenta_hot), (40, violet), (100, fade(crimson, 0)))),
        sprite('Abyssal Seal', 'T_Rune02', life=30, delay=0, blend='Add',
               size=1.2, size_end=4.0, easing='EaseOutQuartic',
               rotation=[-70, 0, 0], spin=[0, 0, -2.0], emissive=1.65,
               fade_in=0, fade_out=14, position=[0, -.12, 0],
               **ramp((0, magenta_hot), (45, crimson), (100, fade(violet, 0)))),
        smoke('Void Explosion', (38, 10, 52, 215), count=10, size=(.95, 1.55), grow=1.95,
              life=(22, 34), delay=2, fade_in=2, fade_out=14, rise=.0015,
              position=[0, 0, 0],
              spawn=dict(shape='Sphere', radius=[.15, .65], rotate=False),
              velocity=[[-.035, .035], [.01, .045], [-.02, .02]]),
        radial_sparks('Cataclysm Sparks', 28, magenta_hot, violet,
                      distance=(1.5, 4.2), life=(18, 30), delay=1,
                      width=.18, length=(.62, 1.25), gravity=.0022, emissive=2.1,
                      position=[0, 0, 0]),
        debris('Obsidian Debris', 14, [[-2.4, 2.4], [-.4, 2.6], [-.5, .5]],
               color=(44, 16, 56, 250), size=(.22, .42), life=(20, 32), delay=1,
               gravity=.0035, position=[0, 0, 0]),
    ], attach='body', peak=.06, delivery=SELF,
       design='Colossal crimson-violet Phase 2 cataclysm burst with twin abyssal shockwaves, rune seal, dark smoke, and debris.')