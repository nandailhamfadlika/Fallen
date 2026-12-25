from vfxkit.primitives import *


def recipe():
    crimson = (232, 24, 34, 255)
    amber = (255, 148, 38, 250)
    gold = (255, 204, 72, 255)
    ember_dark = (78, 12, 18, 225)

    def slash(name, size, rot, color, delay, life, blend='Add', emissive=1.1):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        return sprite(name, 'T_Slash02', color, life=life, delay=delay, blend=blend,
                      size=size, size_curve=[[0, .65], [26, 1.0], [100, 1.15]],
                      billboard='Fixed', rotation=[0, 0, rot], position=[0, -.14, .1],
                      alpha_texture='T_NoiseStreak01',
                      cutoff=dict(start=.04, end=.78, easing='EaseInQuadratic'),
                      fade_in=0, fade_out=3, **extra)

    return effect('ButlerImpact', 'Butler Cloth Rapier', 'slash', 'fire', .27, [
        shadow('Velvet Cut', ember_dark, 1.9, life=13, delay=1, position=[0, -.14, 0]),
        flash('Needle Flash', WHITE, .68, life=3, delay=1, angle=135, emissive=1.35, position=[0, -.14, .1]),
        slash('Arc Underlay', 2.04, 155, ember_dark, 1, 15, blend='Blend'),
        slash('Arc Crimson', 1.94, 155, crimson, 1, 14, emissive=1.05),
        slash('Arc Amber', 1.80, 155, amber, 1, 12, emissive=1.15),
        slash('Arc Core', 1.62, 155, WHITE, 1, 4, emissive=1.45),
        slash('Arc Whip', 1.74, 130, amber, 2, 13, emissive=.95),
        slice_line('Rapier Cut Crimson', crimson, 3.2, width=.30, angle=16, life=12, delay=1,
                   position=[0, -.14, .11], billboard='Fixed',
                   alpha_texture=tex('T_NoiseStreak01'),
                   cutoff=dict(start=.06, end=.80, easing='EaseInQuadratic'),
                   emissive=1.15),
        slice_line('Rapier Cut Core', WHITE, 2.7, width=.16, angle=16, life=5, delay=1,
                   position=[0, -.14, .12], billboard='Fixed',
                   alpha_texture=tex('T_NoiseStreak01'),
                   cutoff=dict(start=.06, end=.86, easing='EaseInQuadratic'),
                   emissive=1.50),
        radial_sparks('Silk Shards', 20, amber, fade(crimson, 140), delay=1,
                      life=(13, 15), width=.18, length=(.46, .84), gravity=-.0018,
                      position=[0, -.14, 0],
                      alpha_texture=tex('T_NoiseStreak01'),
                      cutoff=dict(start=.05, end=.72, easing='EaseInQuadratic'),
                      fade_out=3, emissive=1.25, **spray([[.45, 1.55], [.05, .85], [-.2, .2]], radius=.12)),
        sprite('Ember Flecks', 'T_Spark01', count=14, delay=2, life=[12, 14],
               blend='Add', emissive=1.20,
               scale_start=[.10, .42, 1], scale_end=[.07, .24, 1],
               billboard='Fixed', rotation=[0, 0, [-38, -8]],
               spawn=dict(shape='Sphere', radius=[.06, .24], rotate=False),
               position=[0, -.14, 0],
               velocity=[[.04, .10], [.025, .065], [-.008, .008]],
               fade_in=0, fade_out=3,
               **ramp((0, gold), (45, amber), (100, fade(crimson, 140)))),
    ], peak=.04, delivery=MELEE,
       design='Asymmetric diagonal crimson-amber rapier fire cut peeling into rising embers.')
