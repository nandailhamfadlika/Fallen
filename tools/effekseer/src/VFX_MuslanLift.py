from vfxkit.primitives import *


def recipe():
    emerald = (56, 232, 152, 248)
    mint = (182, 255, 218, 255)
    brass = (248, 204, 84, 248)
    forest = (14, 52, 36, 230)

    return effect('MuslanLift', 'Muslan Bass Drop Leap', 'jump', 'wind', .30, [
        shadow('Bass Shadow', forest, 1.55, life=14, delay=0),
        flash('Chord Snap', WHITE, .85, life=3, delay=0, position=[0, .14, 0]),
        sprite('Bass Ring Dark', 'T_Ring01', forest, life=16, delay=0, blend='Blend',
               size=.85, size_end=2.70, easing='EaseOutQuartic',
               rotation=[-72, 0, 0], fade_in=0, fade_out=7, position=[0, .06, 0]),
        sprite('Bass Ring Emerald', life=15, delay=0, blend='Add',
               texture='T_Ring01',
               size=.78, size_end=2.55, easing='EaseOutQuartic',
               rotation=[-72, 0, 0], emissive=1.75, fade_in=0, fade_out=6, position=[0, .06, 0],
               alpha_texture='T_NoiseStreak01', cutoff=dict(start=.0, end=.55, easing='EaseInQuadratic'),
               **ramp((0, mint), (40, emerald), (100, fade(emerald, 0)))),
        sprite('Bass Ring Brass', 'T_Ring01', life=14, delay=2, blend='Add',
               size=.56, size_end=1.95, easing='EaseOutCubic',
               rotation=[-72, 0, 0], emissive=1.90, fade_in=0, fade_out=6, position=[0, .10, 0],
               **ramp((0, WHITE), (40, brass), (100, fade(brass, 0)))),
        slice_line('Wave Left', mint, 2.3, width=.15, angle=74, life=11, delay=1,
                   emissive=1.75, position=[-.42, .45, 0],
                   travel=dict(end=[-.58, 1.35, 0], easing='EaseOutCubic')),
        slice_line('Wave Right', brass, 2.3, width=.15, angle=106, life=11, delay=1,
                   emissive=1.75, position=[.42, .45, 0],
                   travel=dict(end=[.58, 1.35, 0], easing='EaseOutCubic')),
        sprite('Bass Motes', 'T_Glow01', count=14, delay=1, life=[12, 16],
               blend='Add', emissive=1.70, size=.24, size_end=.07,
               fade_in=1, fade_out=5, position=[0, .15, 0],
               forces=[dict(type='Turbulence', power=.0045, scale=5)],
               **spray([[-.95, .95], [.75, 2.05], [-.25, .25]], radius=.30),
               **ramp((0, mint), (45, emerald), (100, fade(brass, 0)))),
    ], attach='ground', peak=.04, delivery=SELF,
       design='Double concentric emerald and brass-gold acoustic bass rings launching upward wave streaks and motes.')