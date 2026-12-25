from vfxkit.primitives import *


def recipe():
    crimson = (232, 34, 62, 252)
    violet = (158, 42, 238, 245)
    obsidian = (24, 8, 32, 245)
    magenta_hot = (255, 224, 248, 255)

    def claw(name, y, size, color, life, blend='Add', emissive=1.28, cutoff_end=.74, color_ramp=None):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        if color_ramp is not None:
            extra.update(ramp(*color_ramp))
        else:
            extra['color'] = color
        return sprite(name, 'T_Slash02', life=life, delay=0, blend=blend,
                      rotation=[0, 0, 212], billboard='Fixed',
                      position=[-.18, y, .1],
                      scale_start=[size * .58, size * .88, 1],
                      scale_end=[size * .95, size * .72, 1],
                      easing='EaseOutCubic',
                      alpha_texture='T_NoiseStreak01',
                      cutoff=dict(start=.0, end=cutoff_end, easing='EaseInQuadratic'),
                      fade_in=0, fade_out=4, **extra)

    core_ramp = ((0, fade(magenta_hot, 140)), (18, WHITE), (32, fade(magenta_hot, 0)), (100, fade(magenta_hot, 0)))

    return effect('FallenP2Impact', 'Fallen Beast Void Claws', 'slash', 'dark', .28, [
        shadow('Beast Backing', obsidian, 2.35, life=15, delay=0, position=[0, -.06, 0]),
        flash('Rend Flash', magenta_hot, 1.15, life=3, delay=0, angle=140, emissive=1.65, position=[0, -.06, .1]),
        claw('Claw Rim Top', .34, 1.85, obsidian, 14, blend='Blend', cutoff_end=.70),
        claw('Claw Rim Mid', -.06, 2.02, obsidian, 15, blend='Blend', cutoff_end=.66),
        claw('Claw Rim Low', -.46, 1.80, obsidian, 14, blend='Blend', cutoff_end=.70),
        claw('Claw Top', .34, 1.72, crimson, 14, emissive=1.30),
        claw('Claw Mid', -.06, 1.90, violet, 15, emissive=1.35, cutoff_end=.68),
        claw('Claw Low', -.46, 1.68, crimson, 14, emissive=1.30),
        claw('Claw Core Mid', -.06, 1.68, None, 15, emissive=1.80, cutoff_end=.70, color_ramp=core_ramp),
        smoke('Void Plume', (42, 12, 54, 195), count=5, size=(.65, .96), grow=1.65,
              life=(11, 15), delay=1, fade_in=1, fade_out=6, rise=.0012,
              position=[0, -.06, 0]),
        radial_sparks('Void Rend Sparks', 24, magenta_hot, violet,
                      distance=(1.0, 2.5), life=(11, 15), delay=1,
                      width=.15, length=(.48, .96), gravity=.0020, emissive=2.05,
                      position=[0, -.06, 0],
                      **spray([[.20, 2.15], [-.35, 1.35], [-.25, .25]])),
    ], peak=.035, delivery=MELEE,
       design='Three arched serrated void-crimson and royal-violet beast claw rends bursting dark smoke and sparks.')