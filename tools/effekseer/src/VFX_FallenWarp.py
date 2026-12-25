from vfxkit.primitives import *


def recipe():
    crimson = (232, 34, 62, 250)
    violet = (158, 42, 238, 245)
    obsidian = (24, 8, 32, 245)
    magenta_hot = (255, 224, 248, 255)

    return effect('FallenWarp', 'Fallen Void Rift Warp', 'buff', 'dark', .40, [
        shadow('Rift Backing', obsidian, 2.25, life=20, delay=0),
        flash('Rift Tear', magenta_hot, 1.15, life=4, delay=0, angle=90, emissive=1.75),
        slice_line('Rift Core', magenta_hot, 3.8, width=.24, angle=90, life=16, delay=0,
                   emissive=2.10, alpha_texture=tex('T_NoiseStreak01'),
                   cutoff=dict(start=.04, end=.78, easing='EaseInQuadratic')),
        slice_line('Rift Crimson', crimson, 4.2, width=.42, angle=90, life=18, delay=0,
                   emissive=1.65, alpha_texture=tex('T_NoiseStreak01'),
                   cutoff=dict(start=.04, end=.78, easing='EaseInQuadratic')),
        sprite('Portal Seal', 'T_Rune02', life=20, delay=0, blend='Add',
               size=1.05, size_end=2.65, easing='EaseOutCubic',
               rotation=[0, 0, 0], spin=[0, 0, 3.2], emissive=1.70,
               fade_in=1, fade_out=9,
               **ramp((0, magenta_hot), (45, violet), (100, fade(crimson, 0)))),
        smoke('Rift Smoke', (40, 12, 54, 195), count=6, size=(.62, .98), grow=1.75,
              life=(14, 20), delay=1, fade_in=2, fade_out=8, rise=.0014,
              spawn=dict(shape='Sphere', radius=[.10, .35], rotate=False)),
        sprite('Rift Motes', 'T_Glow01', count=16, delay=1, life=[14, 20],
               blend='Add', emissive=1.85, size=.26, size_end=.07,
               fade_in=2, fade_out=7,
               forces=[dict(type='Turbulence', power=.006, scale=5)],
               **spray([[-1.45, 1.45], [-1.35, 1.35], [-.3, .3]], radius=.28),
               **ramp((0, magenta_hot), (40, crimson), (100, fade(violet, 0)))),
    ], attach='body', peak=.06, delivery=SELF,
       design='Vertical crimson-violet void rift tear with spinning portal seal, dark smoke, and swirling motes.')