from vfxkit.primitives import *


def recipe():
    steel = (176, 206, 232, 248)
    steel_blue = (96, 148, 198, 240)
    iron_dark = (32, 38, 46, 235)
    weld_hot = (255, 224, 148, 255)
    weld_orange = (255, 134, 42, 245)
    dust = (88, 92, 96, 175)

    def arc(name, size, color, life, blend='Add', emissive=1.15, cutoff_end=.72, color_ramp=None):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        if color_ramp is not None:
            extra.update(ramp(*color_ramp))
        else:
            extra['color'] = color
        return sprite(name, 'T_Slash02', life=life, delay=0, blend=blend,
                      scale_start=[size * .52, size * 1.15, 1],
                      scale_end=[size * .66, size * 1.38, 1],
                      easing='EaseOutCubic',
                      billboard='Fixed', rotation=[0, 0, 86], position=[-.52, -.04, 0],
                      travel=dict(end=[-1.10, .02, 0], easing='EaseOutCubic'),
                      alpha_texture='T_NoiseStreak01',
                      cutoff=dict(start=0, end=cutoff_end, easing='EaseInQuadratic'),
                      fade_in=0, fade_out=4, **extra)

    def bar(name, y, color, length, width, life, blend='Add', emissive=1.20, color_ramp=None):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        if color_ramp is not None:
            extra.update(ramp(*color_ramp))
        else:
            extra['color'] = color
        return sprite(name, 'T_Streak01', life=life, delay=0, blend=blend,
                      rotation=[0, 0, 0], billboard='Fixed',
                      position=[-.42, y, 0],
                      scale_start=[length * .46, width / .08 * .80, 1],
                      scale_end=[length * 1.05, width / .08 * .42, 1],
                      easing='EaseOutCubic',
                      alpha_texture='T_NoiseTile01',
                      cutoff=dict(start=.03, end=.58, easing='EaseInQuadratic'),
                      travel=dict(end=[-1.62, y, 0], easing='EaseOutCubic'),
                      fade_in=0, fade_out=4, **extra)

    core_ramp = ((0, fade(WHITE, 140)), (18, WHITE), (32, fade(WHITE, 0)), (100, fade(WHITE, 0)))

    return effect('MikeDash', 'Mike Heavy Steel Dash', 'dash', 'physical', .22, [
        arc('Shock Underlay', 2.24, iron_dark, 11, blend='Blend', cutoff_end=.68),
        arc('Shock Steel', 2.12, steel, 11, emissive=1.18, cutoff_end=.72),
        arc('Shock Core', 1.88, None, 11, emissive=1.75, cutoff_end=.72, color_ramp=core_ramp),
        bar('Bar Back Top', .24, iron_dark, 3.6, .34, 11, blend='Blend'),
        bar('Bar Back Low', -.24, iron_dark, 3.8, .36, 11, blend='Blend'),
        bar('Bar Top', .24, steel, 3.6, .24, 11, emissive=1.22),
        bar('Bar Low', -.24, steel_blue, 3.8, .26, 11, emissive=1.22),
        bar('Bar Core Top', .24, None, 3.6, .12, 11, emissive=1.65, color_ramp=core_ramp),
        bar('Bar Core Low', -.24, None, 3.8, .13, 11, emissive=1.65, color_ramp=core_ramp),
        smoke('Street Dust', dust, count=4, size=(.48, .72), grow=1.5,
              life=(9, 11), delay=1, fade_in=1, fade_out=5, rise=.0006,
              position=[-.78, -.28, 0],
              spawn=dict(shape='Sphere', radius=[0, .18], rotate=False),
              velocity=[[-.13, -.07], [.002, .012], [0, 0]]),
        sprite('Weld Sparks', 'T_Spark01', count=14, delay=1, life=[9, 11],
               blend='Add', emissive=1.75,
               scale_start=[.14, .76, 1], scale_end=[.07, .32, 1],
               billboard='Fixed', rotation=[0, 0, [74, 106]],
               position=[-.68, -.06, 0],
               fade_in=1, fade_out=3,
               **spray([[-2.35, -1.05], [-.35, .42], [-.10, .10]], radius=.20),
               **ramp((0, weld_hot), (45, weld_orange), (100, fade(weld_orange, 140)))),
    ], attach='body', peak=.04, delivery=SELF,
       design='Blunt steel-silver shock arc, twin kinetic bars, street dust, and hot welding sparks.')