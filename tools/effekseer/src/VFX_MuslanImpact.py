from vfxkit.primitives import *


def recipe():
    emerald = (56, 232, 152, 248)
    mint = (182, 255, 218, 255)
    brass = (248, 204, 84, 248)
    forest = (14, 52, 36, 230)

    return effect('MuslanImpact', 'Muslan Acoustic Chord Hit', 'hit', 'wind', .26, [
        shadow('Chord Backing', forest, 1.85, life=13, delay=0, position=[0, -.06, 0]),
        flash('Chord Snap', WHITE, 1.15, life=4, delay=0, angle=0, emissive=1.85, position=[0, -.06, .1]),
        sprite('Bass Ring Dark', 'T_Ring01', forest, life=14, delay=0, blend='Blend',
               size=.80, size_end=2.65, easing='EaseOutQuartic',
               rotation=[-42, 18, 0], fade_in=0, fade_out=6, position=[0, -.06, 0]),
        sprite('Bass Ring Emerald', 'T_Ring01', life=13, delay=0, blend='Add',
               size=.74, size_end=2.55, easing='EaseOutQuartic',
               rotation=[-42, 18, 0], emissive=1.75, fade_in=0, fade_out=6, position=[0, -.06, 0],
               **ramp((0, mint), (45, emerald), (100, fade(emerald, 0)))),
        sprite('Treble Ring Brass', 'T_Ring01', life=12, delay=2, blend='Add',
               size=.52, size_end=1.95, easing='EaseOutCubic',
               rotation=[-42, 18, 0], emissive=1.95, fade_in=0, fade_out=5, position=[0, -.06, 0],
               **ramp((0, WHITE), (40, brass), (100, fade(brass, 0)))),
        slice_line('String High', mint, 3.2, width=.15, angle=14, life=10, delay=0,
                   emissive=1.95, position=[0, .14, .1],
                   alpha_texture=tex('T_NoiseStreak01'),
                   cutoff=dict(start=.04, end=.75, easing='EaseInQuadratic')),
        slice_line('String Low', brass, 2.8, width=.14, angle=-10, life=11, delay=1,
                   emissive=1.85, position=[0, -.24, .1],
                   alpha_texture=tex('T_NoiseStreak01'),
                   cutoff=dict(start=.04, end=.75, easing='EaseInQuadratic')),
        sprite('Resonance Motes', 'T_Glow01', count=16, delay=1, life=[10, 14],
               blend='Add', emissive=1.8, size=.26, size_end=.07,
               fade_in=1, fade_out=5, position=[0, -.06, 0],
               forces=[dict(type='Turbulence', power=.005, scale=5)],
               **spray([[.15, 1.85], [-.75, .95], [-.25, .25]], radius=.24),
               **ramp((0, WHITE), (35, emerald), (100, fade(brass, 0)))),
    ], peak=.035, delivery=MELEE,
       design='Concentric emerald and brass-gold acoustic shock rings with plucked string lines and resonance motes.')