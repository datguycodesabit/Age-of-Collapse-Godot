"""Editable source for the original Dice Expedition sound effects and ambience."""

from math import exp, pi, sin, tanh
from pathlib import Path
from random import Random
from struct import pack
from wave import open as wave_open

RATE = 22050
OUT = Path(__file__).parent


def write(name, duration, voice):
    random = Random(92)
    with wave_open(str(OUT / (name + ".wav")), "wb") as track:
        track.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        samples = bytearray()
        for frame in range(round(RATE * duration)):
            t = frame / RATE
            if name == "ambience":
                ramp = 1.0
            else:
                ramp = min(1, t * 440, (duration - t) * 45)
            samples.extend(pack("<h", round(29000 * tanh(voice(t, random)) * ramp)))
        track.writeframes(samples)


def tone(t, hz, decay):
    return sin(2 * pi * hz * t) * exp(-decay * t)


def metal(t, root, decay):
    return sum(tone(t, root * ratio, decay * (1 + index * .24)) / (1 + index)
               for index, ratio in enumerate((1., 2.35, 3.71, 5.34)))


def scatter(t, gap, count, voice):
    return sum(voice(t - i * gap, i) for i in range(count) if t >= i * gap)


def cave(t, _random):
    breath = .49 + .29 * sin(2 * pi * t / 12) + .12 * sin(2 * pi * t / 4)
    stone = .07 * sin(2 * pi * 44 * t) + .05 * sin(2 * pi * 53.25 * t)
    air = sum(sin(2 * pi * (109 + i * 2.25) * t + i * i) for i in range(14)) * .004
    drops = sum(.027 * tone((t - phase) % 12, 660 + phase * 23, 8) for phase in (1, 4.75, 8.25))
    return breath * (stone + air) + drops


if __name__ == "__main__":
    write("ambience", 12, cave)
    write("mine", .42, lambda t, r: .32 * metal(t, 537, 12) + .35 * r.uniform(-1, 1) * exp(-45*t))
    write("pull", .46, lambda t, r: .21 * r.uniform(-1, 1) * sin(pi*t/.46)**2 + .13 * tone(t, 155, 9))
    write("flip", .27, lambda t, r: .38 * r.uniform(-1, 1) * exp(-17*t) * (1 + .2*sin(2*pi*800*t)))
    write("dice", .58, lambda t, r: scatter(t, .091, 5, lambda x, i: (.38 - i*.042) * (tone(x, 220+i*31, 40) + r.uniform(-1,1)*exp(-95*x))))
    write("hit", .34, lambda t, r: .56 * tone(t, 92, 15) + .32 * r.uniform(-1, 1) * exp(-34*t))
    write("block", .48, lambda t, r: .37 * metal(t, 780, 10) + .20 * tone(t, 99, 23))
    write("treasure", .72, lambda t, r: scatter(t, .12, 3, lambda x, i: .25 * metal(x, (523, 659, 784)[i], 7)))
    write("bank", .88, lambda t, r: .44 * tone(t, 83, 18) + scatter(max(0,t-.14), .075, 5, lambda x, i: .22 * metal(x, 672+91*i, 13)))
    write("collapse", 1.62, lambda t, r: .52 * tone(t, 37, 2.1) + .24*sin(2*pi*51*t)*exp(-1.6*t) + scatter(max(0,t-.27), .16, 6, lambda x,i: .22*r.uniform(-1,1)*exp(-17*x)))
