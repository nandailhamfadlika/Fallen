from vfxkit.primitives import *


def recipe():
    crimson = (224, 30, 58, 225)
    violet = (146, 36, 228, 205)
    magenta_hot = (255, 210, 240, 245)
    soot = (34, 12, 42, 165)

    outer_void = mesh(
        'Void Shroud Outer', 'Cylinder', violet, life=74, delay=0,
        radius=.48, radius2=.66, depth=1.88, sides=36, rings=4,
        position=[0, -.88, 0],
        texture='T_FlameBand01', uv_scroll=[.024, 0],
        alpha_texture='T_NoiseStreak02', alpha_scroll=[.014, -.058],
        cutoff=dict(start=.14, end=.34, easing='Linear'),
        culling='Double', z_test=True, blend='Add', emissive=1.55,
        fade_in=10, fade_out=22,
    )
    inner_crimson = mesh(
        'Void Shroud Inner', 'Cylinder', crimson, life=72, delay=1,
        radius=.36, radius2=.48, depth=1.58, sides=32, rings=4,
        position=[0, -.88, 0],
        texture='T_FlameBand01', uv_scroll=[-.030, 0],
        alpha_texture='T_NoiseStreak02', alpha_scroll=[-.016, -.068],
        cutoff=dict(start=.14, end=.34, easing='Linear'),
        culling='Double', z_test=True, blend='Add', emissive=1.75,
        fade_in=10, fade_out=22,
    )
    crown_band = orbit_band(
        'Sovereign Crown Orbit', crimson, fade(magenta_hot, 110), fade(violet, 0),
        radius=.64, width=.16, life=74, tilt=(-72, 0, -14), flow=.085, delay=0,
        spin=[1.8, 4.4, -5.2], emissive=1.65, fade_in=14, fade_out=22, z_test=True,
    )
    crown_crest = orbit_band(
        'Sovereign Crest', WHITE, fade(magenta_hot, 150), fade(crimson, 0),
        radius=.65, width=.10, life=74, tilt=(-72, 0, -14), arc=(0, 110), flow=.085, delay=0,
        spin=[1.8, 4.4, -8.5], emissive=2.10, fade_in=14, fade_out=22, z_test=True,
    )
    crown_crest['ring'].update(angle_fade=[18, 18])
    void_smoke = smoke('Void Haze', soot, count=6, size=(.44, .66), grow=1.80,
                       life=(20, 28), delay=2, interval=8, speed=(.026, .044),
                       rise=.0026, radius=(.10, .28), position=[0, -.35, 0])
    embers = sprite(
        'Abyssal Embers', 'T_Spark01',
        count=22, interval=3, delay=0, life=[20, 28],
        blend='Add', billboard='DirectionalBillboard', emissive=1.90,
        scale_start=[.20, .54, 1], scale_end=[.08, .22, 1],
        fade_in=2, fade_out=7,
        spawn=dict(shape='Circle', radius=[.18, .44], rotate=False),
        position=[0, .05, 0],
        velocity=[[-.016, .016], [.054, .090], [-.006, .006]],
        forces=[dict(type='Turbulence', power=.0045, scale=5)],
        **ramp((0, magenta_hot), (38, crimson), (100, fade(violet, 0))),
    )
    return effect('FallenAura', 'The First Fallen Void Aura', 'status', 'dark', 1.32, [
        void_smoke,
        outer_void,
        inner_crimson,
        crown_band,
        crown_crest,
        embers,
    ], attach='body', peak=.32, loop=True, delivery=SELF,
       design='Tall crimson-violet abyssal void shroud with precessing sovereign crown band, dark haze, and rising embers.')