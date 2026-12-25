from vfxkit.primitives import *


def recipe():
    crimson = (232, 32, 54, 245)
    acid = (118, 245, 76, 245)

    def x_bar(name, rot, color, width, life, delay):
        return slice_line(name, color, 3.3, width=width, delay=delay, life=life,
                          fade_out=life * .55, emissive=1.8, rotation=[0, 0, rot],
                          position=[0, .28, 0], billboard='Fixed',
                          alpha_texture=tex('T_NoiseStreak01'),
                          cutoff=dict(start=.08, end=.9, easing='EaseInQuadratic'),
                          travel=dict(end=[0, -.12, 0], easing='EaseOutCubic'))

    return effect('KemetLift', 'Kemet Claw Leap', 'jump', 'physical', .30, [
        shadow('Pit Mark', (36, 10, 16, 195), 1.55, life=12),
        flash('Kick Snap', WHITE, .80, life=3, delay=1, position=[0, .22, 0]),
        x_bar('Cross Claw A Rim', 40, crimson, .32, 13, 1),
        x_bar('Cross Claw A Core', 40, WHITE, .12, 7, 1),
        x_bar('Cross Claw B Rim', -40, acid, .32, 13, 2),
        x_bar('Cross Claw B Core', -40, WHITE, .12, 7, 2),
        radial_sparks('Bio Shards', 20, acid, fade(crimson, 0), delay=1,
                      life=(13, 17), length=(.34, .65), width=.17, gravity=.003,
                      emissive=2.1, **spray([[-.75, .75], [.85, 2.05], [-.3, .3]])),
        smoke('Kick Dust', (72, 48, 56, 175), count=4, size=(.55, .80),
              life=(12, 15), delay=2, fade_in=1, fade_out=5, rise=.0015),
    ], attach='ground', peak=.04, delivery=SELF,
       design='Bold eroding X-cross crimson-lime claw impulse launching bio shards upward.')
