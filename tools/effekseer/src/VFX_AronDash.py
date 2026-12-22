from vfxkit.primitives import *


def recipe():
    blue = (46, 164, 255, 235)
    ice = (139, 226, 255, 244)

    def streak(name, y, length, delay, life, color):
        return slice_line(name, color, length, width=.155, delay=delay, life=life,
                          fade_out=life * .42, emissive=2.65,
                          position=[-.44, y, 0], billboard='Fixed',
                          travel=dict(end=[1.1, 0, 0], easing='EaseOutQuartic'))

    front = tilted_ring('Front', ice, .93, life=11, delay=1, tilt=(0, 65, 0), thickness=.52)
    front['ring'].update(angle_start=[0, 178], angle_end=[360, 205], angle_fade=[16, 18])
    return effect('AronDash', 'Aron Dash', 'dash', 'wind', .32, [
        glow('Gather', blue, 1.1, life=5),
        flash('Break', WHITE, .92, life=3, delay=1),
        front,
        streak('High', .38, 2.1, 1, 9, blue),
        streak('Wake', .04, 3.45, 1, 12, ice),
        streak('Low', -.29, 2.32, 3, 12, blue),
        motes('Spray', 13, ice, blue, size=(.14, .26), life=(10, 16), delay=3)
    ], attach='body', peak=.04, delivery=SELF, design='Cyan pressure front and three staggered streaks.')
