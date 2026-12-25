from vfxkit.primitives import *


def recipe():
    amber = (255, 178, 48, 240)
    crimson = (224, 34, 36, 255)

    return effect('ButlerLift', 'Butler Flame Lift', 'jump', 'fire', .24, [
        decal('Heat Ring', 'T_Ring01', crimson, size=1.35, life=13, delay=0, emissive=.85,
              alpha_texture='T_NoiseTile01', cutoff=dict(start=0, end=.88, easing='EaseInQuadratic'),
              fade_in=1, fade_out=5, size_curve=[[0, .3], [28, 1.0], [100, 1.35]]),
        flash('Ignite Kick', WHITE, .36, life=2, delay=1, position=[0, .14, 0], emissive=.45),
        mesh('Flame Crown Outer', 'Cylinder', crimson, life=14, delay=0,
             radius=.46, radius2=.60, depth=1.95, sides=36, rings=4,
             texture='T_FlameBand01', uv_scroll=[.045, 0],
             alpha_texture='T_NoiseStreak02', alpha_scroll=[.01, -.055],
             cutoff=dict(start=.04, end=.78, easing='EaseInQuadratic'),
             scale_start=[1, .50, 1], scale_end=[1.22, 1.25, 1.22], easing='EaseOutCubic',
             culling='Double', z_test=True, blend='Add', emissive=.80, fade_in=0, fade_out=5),
        mesh('Flame Core Inner', 'Cylinder', amber, life=11, delay=0,
             radius=.32, radius2=.40, depth=1.55, sides=32, rings=4,
             texture='T_FlameBand01', uv_scroll=[-.055, 0],
             alpha_texture='T_NoiseStreak02', alpha_scroll=[0, -.065],
             cutoff=dict(start=.04, end=.68, easing='EaseInQuadratic'),
             scale_start=[1, .45, 1], scale_end=[1.1, 1.18, 1.1], easing='EaseOutCubic',
             culling='Double', z_test=True, blend='Add', emissive=.55, fade_in=0, fade_out=4),
        radial_sparks('Rising Flame Embers', 24, amber, fade(crimson, 140), delay=1,
                      life=(11, 13), width=.19, length=(.50, .90), gravity=-.0024,
                      fade_out=3, emissive=1.35, **spray([[-.65, .65], [1.15, 2.45], [-.4, .4]], radius=.22)),
        smoke('Lift Smoke', (118, 72, 66, 200), count=5, size=(.66, .94), grow=1.7,
              life=(10, 12), delay=2, fade_in=1, fade_out=3,
              speed=(.032, .052), rise=.0028, radius=(.08, .28)),
    ], attach='ground', peak=.05, delivery=SELF,
       design='Grounded crimson-amber flame crown launching tapered ember streaks past the caster head.')
