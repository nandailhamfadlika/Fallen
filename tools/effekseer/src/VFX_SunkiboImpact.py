from vfxkit.primitives import *


def recipe():
    sun_gold = (255, 204, 54, 250)
    ivory = (255, 246, 212, 255)
    amber = (232, 128, 24, 245)
    bronze = (72, 34, 8, 230)

    def staff_arc(name, size, rot, color, life, delay=0, blend='Add', emissive=1.22):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        return sprite(name, 'T_Slash02', color, life=life, delay=delay, blend=blend,
                      size=size, size_curve=[[0, .62], [28, 1.0], [100, 1.18]],
                      billboard='Fixed', rotation=[0, 0, rot], position=[0, -.06, .1],
                      alpha_texture='T_NoiseStreak01',
                      cutoff=dict(start=.03, end=.78, easing='EaseInQuadratic'),
                      fade_in=0, fade_out=max(2, life * .42), **extra)

    return effect('SunkiboImpact', 'Sunkibo Golden Staff Impact', 'slash', 'holy', .26, [
        shadow('Bronze Backing', bronze, 1.95, life=13, delay=0, position=[0, -.06, 0]),
        flash('Solar Bite', WHITE, .90, life=3, delay=0, angle=38, emissive=1.45, position=[0, -.06, .1]),
        sprite('Celestial Cross', 'T_Cross01', life=5, delay=0, blend='Add',
               size=1.05, size_end=1.55, easing='EaseOutCubic',
               rotation=[0, 0, 24], emissive=1.35, fade_in=0, fade_out=3, position=[0, -.06, .1],
               **ramp((0, WHITE), (40, sun_gold), (100, fade(amber, 0)))),
        staff_arc('Staff Rim', 2.15, 198, bronze, 13, blend='Blend'),
        staff_arc('Staff Gold', 2.02, 198, sun_gold, 12, emissive=1.25),
        staff_arc('Staff Core', 1.78, 198, ivory, 4, emissive=1.80),
        radial_sparks('Solar Sparks', 18, ivory, amber,
                      distance=(.9, 2.2), life=(10, 14), delay=1,
                      width=.14, length=(.46, .88), gravity=.0018, emissive=2.0,
                      position=[0, -.06, 0],
                      **spray([[.20, 1.85], [-.25, 1.15], [-.2, .2]])),
        sprite('Gold Stars', 'T_Star01', count=8, delay=1, life=[10, 14],
               blend='Add', emissive=2.0, size=.34, size_end=.09,
               rotation=[0, 0, [-180, 180]], spin=[0, 0, [-8, 8]],
               fade_in=1, fade_out=4, position=[0, -.06, .1],
               **spray([[.15, 1.65], [-.35, 1.05], [-.15, .15]], radius=.20),
               **ramp((0, WHITE), (38, sun_gold), (100, fade(amber, 0)))),
    ], peak=.035, delivery=MELEE,
       design='Sun-gold staff crescent with celestial cross flash, golden sparks, and spinning star bursts.')