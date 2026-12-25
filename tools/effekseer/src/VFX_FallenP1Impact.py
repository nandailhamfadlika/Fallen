from vfxkit.primitives import *


def recipe():
    crimson = (232, 34, 62, 252)
    violet = (148, 38, 224, 240)
    obsidian = (24, 8, 32, 245)
    rose_hot = (255, 228, 238, 255)

    def cleave(name, size, rot, color, life, blend='Add', emissive=1.25):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        return sprite(name, 'T_Slash02', color, life=life, delay=0, blend=blend,
                      size=size, size_curve=[[0, .62], [26, 1.0], [100, 1.18]],
                      billboard='Fixed', rotation=[0, 0, rot], position=[0, -.06, .1],
                      alpha_texture='T_NoiseStreak01',
                      cutoff=dict(start=.03, end=.78, easing='EaseInQuadratic'),
                      fade_in=0, fade_out=max(2, life * .42), **extra)

    return effect('FallenP1Impact', 'Fallen Greatsword Cleave', 'slash', 'dark', .28, [
        shadow('Abyss Backing', obsidian, 2.35, life=15, delay=0, position=[0, -.06, 0]),
        flash('Sovereign Flash', rose_hot, 1.15, life=3, delay=0, angle=32, emissive=1.6, position=[0, -.06, .1]),
        sprite('Crimson Cross', 'T_Cross01', life=5, delay=0, blend='Add',
               size=1.25, size_end=1.85, easing='EaseOutCubic',
               rotation=[0, 0, 22], emissive=1.40, fade_in=0, fade_out=3, position=[0, -.06, .1],
               **ramp((0, WHITE), (40, crimson), (100, fade(violet, 0)))),
        cleave('Blade Rim', 2.45, 206, obsidian, 15, blend='Blend'),
        cleave('Blade Violet', 2.32, 206, violet, 14, emissive=1.18),
        cleave('Blade Crimson', 2.22, 206, crimson, 13, emissive=1.32),
        cleave('Blade Core', 1.98, 206, rose_hot, 4, emissive=1.80),
        radial_sparks('Void Sparks', 22, rose_hot, violet,
                      distance=(1.0, 2.4), life=(11, 15), delay=1,
                      width=.15, length=(.48, .92), gravity=.0025, emissive=2.0,
                      position=[0, -.06, 0],
                      **spray([[.20, 1.95], [-.30, 1.25], [-.25, .25]])),
        debris('Obsidian Shards', 10, [[.25, 1.6], [-.20, .95], [-.25, .25]],
               color=(46, 18, 56, 250), size=(.18, .32), life=(11, 15), delay=1,
               gravity=.0032, position=[0, -.06, 0]),
    ], peak=.035, delivery=MELEE,
       design='Heavy obsidian-crimson greatsword cleave arc with royal-violet rim, cross flash, and void shards.')