from vfxkit.primitives import *


def recipe():
    emerald = (56, 232, 152, 248)
    mint = (182, 255, 218, 255)
    brass = (248, 204, 84, 248)
    forest = (14, 52, 36, 230)

    def string_wave(name, y, color, length, width, life, blend='Add', emissive=1.25, color_ramp=None):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        if color_ramp is not None:
            extra.update(ramp(*color_ramp))
        else:
            extra['color'] = color
        return sprite(name, 'T_Streak01', life=life, delay=0, blend=blend,
                      rotation=[0, 0, 0], billboard='Fixed',
                      position=[-.42, y, 0],
                      scale_start=[length * .48, width / .08 * .80, 1],
                      scale_end=[length * 1.12, width / .08 * .38, 1],
                      easing='EaseOutCubic',
                      alpha_texture='T_NoiseTile01',
                      cutoff=dict(start=.03, end=.58, easing='EaseInQuadratic'),
                      travel=dict(end=[-1.68, y, 0], easing='EaseOutCubic'),
                      fade_in=0, fade_out=4, **extra)

    core_ramp = ((0, fade(WHITE, 130)), (18, WHITE), (34, fade(WHITE, 0)), (100, fade(WHITE, 0)))

    return effect('MuslanDash', 'Muslan Acoustic Dash', 'dash', 'wind', .22, [
        sprite('Chord Ring Dark', 'T_Ring01', forest, life=11, delay=0, blend='Blend',
               size=.85, size_end=1.85, easing='EaseOutCubic',
               rotation=[0, 68, 0], position=[-.36, -.04, 0],
               travel=dict(end=[-.92, -.04, 0], easing='EaseOutCubic'),
               fade_in=0, fade_out=5),
        sprite('Chord Ring Emerald', 'T_Ring01', life=11, delay=0, blend='Add',
               size=.80, size_end=1.78, easing='EaseOutCubic',
               rotation=[0, 68, 0], position=[-.36, -.04, 0],
               travel=dict(end=[-.92, -.04, 0], easing='EaseOutCubic'),
               emissive=1.70, fade_in=0, fade_out=5,
               **ramp((0, mint), (45, emerald), (100, fade(brass, 0)))),
        string_wave('String Back Top', .34, forest, 3.6, .30, 11, blend='Blend'),
        string_wave('String Back Mid', .00, forest, 4.3, .34, 12, blend='Blend'),
        string_wave('String Back Low', -.34, forest, 3.4, .28, 11, blend='Blend'),
        string_wave('String Top', .34, emerald, 3.6, .20, 11, emissive=1.25),
        string_wave('String Mid', .00, brass, 4.3, .22, 12, emissive=1.35),
        string_wave('String Low', -.34, emerald, 3.4, .18, 11, emissive=1.25),
        string_wave('String Core Mid', .00, None, 4.3, .11, 12, emissive=1.75, color_ramp=core_ramp),
        sprite('Acoustic Motes', 'T_Glow01', count=14, delay=1, life=[9, 11],
               blend='Add', emissive=1.65, size=.24, size_end=.08,
               fade_in=1, fade_out=3, position=[-.72, -.04, 0],
               forces=[dict(type='Turbulence', power=.005, scale=5)],
               **spray([[-2.35, -.95], [-.58, .58], [-.12, .12]], radius=.24),
               **ramp((0, mint), (42, emerald), (100, fade(brass, 170)))),
    ], attach='body', peak=.04, delivery=SELF,
       design='Tilted acoustic bass ring with three parallel plucked-string vibration waves and emerald-gold motes.')