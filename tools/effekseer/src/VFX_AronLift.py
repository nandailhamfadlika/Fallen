from vfxkit.primitives import *


def recipe():
    mint = (73, 255, 207, 254)
    teal = (23, 152, 168, 213)
    wave = tilted_ring('Wave', mint, 1.18, life=15, delay=1, tilt=(-71, 0, 0), thickness=.42)
    wave['ring'].update(angle_start=[-90, -55], angle_end=[270, 180], angle_fade=[15, 15])
    return effect('AronLift', 'Aron Lift', 'jump', 'wind', .44, [
        glow('Seed', mint, 1.35, life=5),
        flash('Kick', WHITE, 1.57, life=4, delay=1),
        wave,
        tilted_ring('Echo', mint, .87, life=16, delay=5, tilt=(-73, 0, 0),
                    thickness=.38, position=[0, -.16, 0]),
        radial_sparks('Dust', 14, mint, teal, delay=2, life=(9, 18), length=(.14, .33),
                      distance=(.34, .86), gravity=.005),
        motes('Residue', 12, mint, teal, life=(13, 22), distance=(.42, 1), delay=4, rise=-.004)
    ], attach='ground', peak=.05, delivery=SELF, design='Mint double ripple at the second jump.')
