from vfxkit.primitives import *


def recipe():
    crimson = (232, 34, 62, 252)
    violet = (158, 42, 238, 245)
    obsidian = (24, 8, 32, 245)
    magenta_hot = (255, 224, 248, 255)

    return effect('FallenLift', 'Fallen Abyssal Vault', 'jump', 'dark', .30, [
        shadow('Throne Shadow', obsidian, 1.95, life=15, delay=0),
        flash('Vault Snap', magenta_hot, .95, life=3, delay=0, position=[0, .14, 0]),
        sprite('Void Seal', 'T_Rune02', life=16, delay=0, blend='Add',
               size=1.05, size_end=2.45, easing='EaseOutQuartic',
               rotation=[-72, 0, 0], spin=[0, 0, -2.5], emissive=1.70,
               fade_in=0, fade_out=7, position=[0, .06, 0],
               **ramp((0, magenta_hot), (42, crimson), (100, fade(violet, 0)))),
        sprite('Vault Ring Dark', 'T_Ring01', obsidian, life=16, delay=0, blend='Blend',
               size=.95, size_end=2.75, easing='EaseOutQuartic',
               rotation=[-72, 0, 0], fade_in=0, fade_out=7, position=[0, .06, 0]),
        sprite('Vault Ring Crimson', 'T_Ring01', life=15, delay=0, blend='Add',
               size=.88, size_end=2.62, easing='EaseOutQuartic',
               rotation=[-72, 0, 0], emissive=1.80, fade_in=0, fade_out=6, position=[0, .08, 0],
               **ramp((0, magenta_hot), (40, crimson), (100, fade(violet, 0)))),
        smoke('Void Dust', (42, 12, 54, 195), count=6, size=(.60, .92), grow=1.75,
              life=(12, 16), delay=1, fade_in=1, fade_out=6, rise=.0016,
              position=[0, .10, 0],
              spawn=dict(shape='Circle', radius=[.15, .45], rotate=False)),
        radial_sparks('Abyss Sparks', 18, magenta_hot, violet,
                      distance=(.8, 2.0), life=(12, 16), delay=1,
                      width=.14, length=(.42, .78), gravity=.0018, emissive=2.0,
                      **spray([[-.95, .95], [.85, 2.25], [-.25, .25]])),
    ], attach='ground', peak=.04, delivery=SELF,
       design='Abyssal crimson-violet rune seal and shock ring bursting dark void dust and rising embers.')