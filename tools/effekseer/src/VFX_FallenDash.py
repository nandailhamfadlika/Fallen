from vfxkit.primitives import *


def recipe():
    crimson = (232, 34, 62, 252)
    violet = (158, 42, 238, 245)
    obsidian = (24, 8, 32, 245)
    magenta_hot = (255, 224, 248, 255)

    def shadow_arc(name, size, color, life, blend='Add', emissive=1.22, cutoff_end=.72, color_ramp=None):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        if color_ramp is not None:
            extra.update(ramp(*color_ramp))
        else:
            extra['color'] = color
        return sprite(name, 'T_Slash02', life=life, delay=0, blend=blend,
                      scale_start=[size * .52, size * 1.15, 1],
                      scale_end=[size * .66, size * 1.42, 1],
                      easing='EaseOutCubic',
                      billboard='Fixed', rotation=[0, 0, 84], position=[-.52, -.04, 0],
                      travel=dict(end=[-1.16, .04, 0], easing='EaseOutCubic'),
                      alpha_texture='T_NoiseStreak01',
                      cutoff=dict(start=0, end=cutoff_end, easing='EaseInQuadratic'),
                      fade_in=0, fade_out=4, **extra)

    core_ramp = ((0, fade(magenta_hot, 140)), (18, WHITE), (34, fade(magenta_hot, 0)), (100, fade(magenta_hot, 0)))

    return effect('FallenDash', 'Fallen Shadow Lunge', 'dash', 'dark', .22, [
        shadow_arc('Void Arc Dark', 2.38, obsidian, 11, blend='Blend', cutoff_end=.68),
        shadow_arc('Void Arc Violet', 2.26, violet, 11, emissive=1.22, cutoff_end=.72),
        shadow_arc('Void Arc Crimson', 2.04, crimson, 11, emissive=1.30, cutoff_end=.70),
        shadow_arc('Void Arc Core', 1.80, None, 11, emissive=1.75, cutoff_end=.72, color_ramp=core_ramp),
        smoke('Void Wake', (36, 10, 48, 200), count=6, size=(.58, .88), grow=1.65,
              life=(9, 11), delay=1, fade_in=1, fade_out=5, rise=.0010,
              position=[-.78, -.10, 0],
              spawn=dict(shape='Sphere', radius=[0, .20], rotate=False),
              velocity=[[-.14, -.08], [.004, .016], [0, 0]]),
        sprite('Abyss Embers', 'T_Spark01', count=16, delay=1, life=[9, 11],
               blend='Add', emissive=1.80,
               scale_start=[.14, .76, 1], scale_end=[.07, .32, 1],
               billboard='Fixed', rotation=[0, 0, [70, 106]],
               position=[-.68, -.06, 0],
               fade_in=1, fade_out=3,
               **spray([[-2.45, -1.05], [-.40, .46], [-.10, .10]], radius=.22),
               **ramp((0, magenta_hot), (40, crimson), (100, fade(violet, 165)))),
    ], attach='body', peak=.04, delivery=SELF,
       design='Swept crimson-violet sovereign shadow arc trailing dark void smoke and sharp magenta embers.')