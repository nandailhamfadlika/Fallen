from vfxkit.primitives import *


def recipe():
    ember_hot = (255, 228, 152, 255)
    ember = (255, 118, 34, 248)
    crimson = (182, 34, 20, 235)
    ash = (178, 176, 172, 200)
    soot = (48, 42, 40, 235)

    def swipe(name, size, color, life, blend='Add', emissive=1.15, cutoff_end=.70, color_ramp=None):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        if color_ramp is not None:
            extra.update(ramp(*color_ramp))
        else:
            extra['color'] = color
        return sprite(name, 'T_Slash02', life=life, delay=0, blend=blend,
                      scale_start=[size * .50, size * 1.12, 1],
                      scale_end=[size * .64, size * 1.36, 1],
                      easing='EaseOutCubic',
                      billboard='Fixed', rotation=[0, 0, 84], position=[-.48, -.04, 0],
                      travel=dict(end=[-1.06, .04, 0], easing='EaseOutCubic'),
                      alpha_texture='T_NoiseStreak01',
                      cutoff=dict(start=0, end=cutoff_end, easing='EaseInQuadratic'),
                      fade_in=0, fade_out=4, **extra)

    core_ramp = ((0, fade(ember_hot, 145)), (20, WHITE), (36, fade(ember_hot, 0)), (100, fade(ember_hot, 0)))

    return effect('OmHamiDash', 'Om Hami Smoke Dash', 'dash', 'fire', .22, [
        swipe('Soot Underlay', 2.22, soot, 11, blend='Blend', cutoff_end=.66),
        swipe('Ember Swipe', 2.10, ember, 11, emissive=1.22, cutoff_end=.70),
        swipe('Ember Core', 1.86, None, 11, emissive=1.75, cutoff_end=.70, color_ramp=core_ramp),
        smoke('Ash Trail', ash, count=6, size=(.56, .86), grow=1.65,
              life=(9, 11), delay=1, fade_in=1, fade_out=5, rise=.0010,
              position=[-.76, -.10, 0],
              spawn=dict(shape='Sphere', radius=[0, .20], rotate=False),
              velocity=[[-.14, -.07], [.004, .016], [0, 0]]),
        sprite('Ember Flecks', 'T_Spark01', count=16, delay=1, life=[9, 11],
               blend='Add', emissive=1.80,
               scale_start=[.14, .74, 1], scale_end=[.07, .30, 1],
               billboard='Fixed', rotation=[0, 0, [72, 106]],
               position=[-.66, -.08, 0],
               fade_in=1, fade_out=3,
               **spray([[-2.35, -1.05], [-.40, .44], [-.10, .10]], radius=.22),
               **ramp((0, ember_hot), (45, ember), (100, fade(crimson, 165)))),
    ], attach='body', peak=.04, delivery=SELF,
       design='Amber-ember leading swipe trailing billowing ash-grey cigarette smoke and orange ember flecks.')