from vfxkit.primitives import *


def recipe():
    mint_core = (242, 255, 236, 255)
    acid = (122, 252, 72, 250)
    emerald = (34, 208, 88, 245)
    toxic_dark = (12, 46, 18, 235)

    def claw_ribbon(name, y, color, length, height, life, blend='Add', emissive=1.22, cutoff_end=.74, fade_out=4, color_ramp=None):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        if color_ramp is not None:
            extra.update(ramp(*color_ramp))
        else:
            extra['color'] = color
        return sprite(name, 'T_Slash02', life=life, delay=0, blend=blend,
                      rotation=[0, 0, 12], billboard='Fixed',
                      position=[-.58, y, 0],
                      scale_start=[length * .42, height * .82, 1],
                      scale_end=[length * .96, height * .68, 1],
                      easing='EaseOutCubic',
                      alpha_texture='T_NoiseStreak01',
                      cutoff=dict(start=.0, end=cutoff_end, easing='EaseInQuadratic'),
                      travel=dict(end=[-1.78, y - .26, 0], easing='EaseOutCubic'),
                      fade_in=0, fade_out=fade_out, **extra)

    core_ramp = ((0, fade(mint_core, 105)), (16, mint_core), (28, mint_core), (42, fade(mint_core, 0)), (100, fade(mint_core, 0)))

    return effect('KemetDash', 'Kemet Feral Dash', 'dash', 'physical', .20, [
        claw_ribbon('Claw Back High', .36, toxic_dark, 4.1, .96, 11, blend='Blend', cutoff_end=.70),
        claw_ribbon('Claw Back Mid', -.12, toxic_dark, 4.6, 1.04, 12, blend='Blend', cutoff_end=.64),
        claw_ribbon('Claw Back Low', -.60, toxic_dark, 3.9, .92, 11, blend='Blend', cutoff_end=.70),
        claw_ribbon('Claw High', .36, acid, 4.1, .84, 11, emissive=1.24, cutoff_end=.74),
        claw_ribbon('Claw Mid', -.12, emerald, 4.6, .92, 12, emissive=1.28, cutoff_end=.66),
        claw_ribbon('Claw Low', -.60, acid, 3.9, .80, 11, emissive=1.24, cutoff_end=.74),
        claw_ribbon('Claw Core High', .36, None, 4.1, .64, 11, emissive=1.60, cutoff_end=.74, fade_out=0, color_ramp=core_ramp),
        claw_ribbon('Claw Core Mid', -.12, None, 4.6, .70, 12, emissive=1.75, cutoff_end=.68, fade_out=0, color_ramp=core_ramp),
        claw_ribbon('Claw Core Low', -.60, None, 3.9, .62, 11, emissive=1.60, cutoff_end=.74, fade_out=0, color_ramp=core_ramp),
        sprite('Claw Slivers', 'T_Spark01', count=14, delay=1, life=[9, 11],
               blend='Add', emissive=1.45,
               scale_start=[.14, .76, 1], scale_end=[.06, .28, 1],
               billboard='Fixed', rotation=[0, 0, [94, 108]],
               position=[-.68, -.08, 0],
               fade_in=1, fade_out=4,
               **spray([[-2.45, -1.15], [-.75, .42], [-.12, .12]], radius=.24),
               **ramp((0, acid), (45, emerald), (100, fade(emerald, 170)))),
    ], attach='body', peak=.04, delivery=SELF,
       design='Three parallel arched serrated bio-acid claw-rake ribbons shedding sharp fading claw slivers.')