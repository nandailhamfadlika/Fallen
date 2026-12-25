from vfxkit.primitives import *


def recipe():
    sun_gold = (255, 204, 54, 235)
    ivory = (255, 246, 212, 245)
    amber = (232, 128, 24, 215)
    bronze = (128, 62, 14, 185)

    outer_ki = mesh(
        'Golden Ki Outer', 'Cylinder', amber, life=74, delay=0,
        radius=.44, radius2=.58, depth=1.68, sides=36, rings=4,
        position=[0, -.78, 0],
        texture='T_FlameBand01', uv_scroll=[.026, 0],
        alpha_texture='T_NoiseStreak02', alpha_scroll=[.014, -.060],
        cutoff=dict(start=.14, end=.34, easing='Linear'),
        culling='Double', z_test=True, blend='Add', emissive=1.65,
        fade_in=10, fade_out=22,
    )
    inner_ki = mesh(
        'Golden Ki Inner', 'Cylinder', sun_gold, life=72, delay=1,
        radius=.34, radius2=.44, depth=1.44, sides=32, rings=4,
        position=[0, -.78, 0],
        texture='T_FlameBand01', uv_scroll=[-.030, 0],
        alpha_texture='T_NoiseStreak02', alpha_scroll=[-.016, -.068],
        cutoff=dict(start=.14, end=.34, easing='Linear'),
        culling='Double', z_test=True, blend='Add', emissive=1.80,
        fade_in=10, fade_out=22,
    )
    halo_band = orbit_band(
        'Celestial Band Orbit', sun_gold, fade(ivory, 105), fade(amber, 0),
        radius=.60, width=.16, life=74, tilt=(-72, 0, 12), flow=-.09, delay=0,
        spin=[2.0, 4.8, 5.5], emissive=1.65, fade_in=14, fade_out=22, z_test=True,
    )
    halo_crest = orbit_band(
        'Celestial Crest', WHITE, fade(ivory, 155), fade(sun_gold, 0),
        radius=.61, width=.10, life=74, tilt=(-72, 0, 12), arc=(0, 110), flow=-.09, delay=0,
        spin=[2.0, 4.8, 8.5], emissive=2.15, fade_in=14, fade_out=22, z_test=True,
    )
    halo_crest['ring'].update(angle_fade=[18, 18])
    gold_sparks = sprite(
        'Golden Sparks', 'T_Spark01',
        count=20, interval=3, delay=0, life=[20, 26],
        blend='Add', billboard='DirectionalBillboard', emissive=1.90,
        scale_start=[.18, .52, 1], scale_end=[.08, .20, 1],
        fade_in=2, fade_out=7,
        spawn=dict(shape='Circle', radius=[.16, .40], rotate=False),
        position=[0, .05, 0],
        velocity=[[-.014, .014], [.058, .092], [-.006, .006]],
        forces=[dict(type='Turbulence', power=.004, scale=5)],
        **ramp((0, ivory), (40, sun_gold), (100, fade(bronze, 0))),
    )
    gold_stars = sprite(
        'Celestial Stars', 'T_Star01',
        count=18, interval=4, delay=2, life=[16, 22],
        blend='Add', emissive=2.05,
        size=.26, size_end=.07, fade_in=4, fade_out=7,
        spawn=dict(shape='Sphere', radius=[.22, .56], rotate=False),
        velocity=[[-.008, .008], [.022, .038], [-.002, .002]],
        spin=[0, 0, [-4.5, 4.5]],
        **ramp((0, WHITE), (32, sun_gold), (100, fade(amber, 0))),
    )
    return effect('SunkiboAura', 'Sunkibo Celestial Gold Aura', 'status', 'holy', 1.28, [
        outer_ki,
        inner_ki,
        halo_band,
        halo_crest,
        gold_sparks,
        gold_stars,
    ], attach='body', peak=.32, loop=True, delivery=SELF,
       design='Radiant sun-gold ki shroud wrapped by a precessing celestial halo band, sparks, and twinkling stars.')