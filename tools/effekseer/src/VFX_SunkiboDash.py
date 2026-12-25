from vfxkit.primitives import *


def recipe():
    sun_gold = (255, 204, 54, 250)
    ivory = (255, 246, 212, 245)
    amber = (232, 128, 24, 245)
    bronze = (72, 34, 8, 230)
    nimbus = (255, 240, 188, 195)

    def wind_arc(name, y, size, color, life, blend='Add', emissive=1.22, color_ramp=None):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        if color_ramp is not None:
            extra.update(ramp(*color_ramp))
        else:
            extra['color'] = color
        return sprite(name, 'T_Slash02', life=life, delay=0, blend=blend,
                      scale_start=[size * .50, size * 1.10, 1],
                      scale_end=[size * .66, size * 1.38, 1],
                      easing='EaseOutCubic',
                      billboard='Fixed', rotation=[0, 0, 86], position=[-.46, y, 0],
                      travel=dict(end=[-1.12, y + .08, 0], easing='EaseOutCubic'),
                      alpha_texture='T_NoiseStreak01',
                      cutoff=dict(start=0, end=.70, easing='EaseInQuadratic'),
                      fade_in=0, fade_out=4, **extra)

    core_ramp = ((0, fade(ivory, 145)), (20, WHITE), (36, fade(ivory, 0)), (100, fade(ivory, 0)))

    return effect('SunkiboDash', 'Sunkibo Nimbus Dash', 'dash', 'holy', .22, [
        wind_arc('Nimbus Arc Dark Top', .18, 1.85, bronze, 11, blend='Blend'),
        wind_arc('Nimbus Arc Dark Low', -.22, 1.72, bronze, 11, blend='Blend'),
        wind_arc('Nimbus Arc Top', .18, 1.76, sun_gold, 11, emissive=1.24),
        wind_arc('Nimbus Arc Low', -.22, 1.64, amber, 11, emissive=1.20),
        wind_arc('Nimbus Arc Core', .18, 1.56, None, 11, emissive=1.75, color_ramp=core_ramp),
        smoke('Nimbus Cloud', nimbus, count=6, size=(.54, .82), grow=1.55,
              life=(9, 11), delay=1, fade_in=1, fade_out=5, rise=.0010,
              position=[-.76, -.12, 0],
              spawn=dict(shape='Sphere', radius=[0, .20], rotate=False),
              velocity=[[-.14, -.07], [.004, .016], [0, 0]]),
        sprite('Golden Stars', 'T_Star01', count=12, delay=1, life=[9, 11],
               blend='Add', emissive=1.95, size=.36, size_end=.10,
               fade_in=1, fade_out=3, rotation=[0, 0, [-180, 180]], spin=[0, 0, [-7, 7]],
               position=[-.68, -.06, 0],
               forces=[dict(type='Turbulence', power=.0045, scale=5)],
               **spray([[-2.35, -1.05], [-.40, .48], [-.12, .12]], radius=.22),
               **ramp((0, WHITE), (40, sun_gold), (100, fade(amber, 165)))),
    ], attach='body', peak=.04, delivery=SELF,
       design='Twin swept sun-gold wind arcs trailing ivory-gold nimbus clouds and spinning celestial stars.')