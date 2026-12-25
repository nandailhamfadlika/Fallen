from vfxkit.primitives import *


def recipe():
    crimson = (232, 32, 54, 255)
    acid = (118, 245, 72, 245)
    acid_dark = (36, 150, 40, 210)
    dark_blood = (54, 10, 18, 225)

    def claw_slash(name, size, rot, color, delay, life, y=0, blend='Add', emissive=1.15):
        extra = {'emissive': emissive} if blend == 'Add' else {}
        return sprite(name, 'T_Slash02', color, life=life, delay=delay, blend=blend,
                      size=size, size_curve=[[0, .65], [26, 1.0], [100, 1.15]],
                      billboard='Fixed', rotation=[0, 0, rot], position=[0, y, .1],
                      alpha_texture='T_NoiseStreak01',
                      cutoff=dict(start=.04, end=.88, easing='EaseInQuadratic'),
                      fade_in=0, fade_out=max(2, life * .42), **extra)

    return effect('KemetImpact', 'Kemet Triple Claw', 'slash', 'physical', .24, [
        shadow('Tear Backing', dark_blood, 1.95, life=12, delay=1, position=[0, -.12, 0]),
        flash('Claw Bite', WHITE, .64, life=3, delay=1, angle=118, emissive=1.25, position=[0, -.12, .1]),
        claw_slash('Claw Rim Top', 1.95, 204, dark_blood, 1, 12, y=.14, blend='Blend'),
        claw_slash('Claw Crimson Top', 1.85, 204, crimson, 1, 11, y=.14, emissive=.95),
        claw_slash('Claw Acid Mid', 1.88, 204, acid, 1, 9, y=-.08, emissive=.75),
        claw_slash('Claw White Core', 1.66, 204, WHITE, 1, 4, y=-.08, emissive=1.40),
        claw_slash('Claw Crimson Low', 1.82, 204, crimson, 2, 11, y=-.28, emissive=.95),
        radial_sparks('Bio Spray', 22, acid, fade(acid_dark, 140), delay=1,
                      life=(11, 13), width=.18, length=(.50, .96), gravity=.0025,
                      position=[0, -.12, 0],
                      fade_out=3, emissive=1.05, **spray([[.35, 1.65], [-.25, .85], [-.2, .2]])),
        debris('Dark Shards', 10, [[.35, 1.4], [-.15, .7], [-.2, .2]],
               color=(148, 30, 46, 245), size=(.17, .30), life=(10, 12), delay=2,
               gravity=.003, position=[0, -.12, 0]),
    ], peak=.035, delivery=MELEE,
       design='Three staggered torso-centered crimson-acid-white painted claw arcs tearing sharp shards.')
