#!/usr/bin/env python3
"""The film sets of the storylines. See builder.py for how they are made.

    python tools/sets/sets.py MODELS TEXTURES [name ...] [--quick] [--threads N] [--store]

MODELS and TEXTURES hold files of polyhaven.com (CC0): glTF at 1k with their colour pictures, and tile colours at 1k.
--store builds the picture sheet of the furniture and the tiles again. It has to run once before the sets.
"""
import math, pickle, sys
from pathlib import Path
import numpy as np
import builder
from builder import OUT, Set, Store, tiles, turn

PI = math.pi
# Triangles after thinning, side on the picture sheet, parts of the file (all if empty).
WISHES = {"sofa_02": (2200, 256, 0), "ArmChair_01": (2600, 192, 0), "modern_arm_chair_01": (2200, 256, 0), "mid_century_lounge_chair": (2200, 256, 0), "GreenChair_01": (2000, 192, 0), "dining_chair_02": (950, 192, 0), "metal_stool_01": (1200, 128, 0), "bar_chair_round_01": (1400, 128, 0), "SchoolChair_01": (620, 128, 0), "SchoolDesk_01": (560, 128, 0),
          "modern_coffee_table_01": (900, 192, 0), "round_wooden_table_01": (1500, 192, 0), "side_table_01": (700, 128, 0), "modern_wooden_cabinet": (1500, 256, 0), "wooden_display_shelves_01": (900, 192, 0), "drawer_cabinet": (1800, 192, 0), "metal_office_desk": (1500, 192, 0),
          "potted_plant_02": (3600, 256, 0), "potted_plant_04": (2200, 160, 0), "potted_plant_01": (5200, 256, 0), "desk_lamp_arm_01": (1500, 128, 0), "modern_ceiling_lamp_01": (700, 96, 0), "wooden_bowl_01": (700, 96, 0), "BarberShopChair_01": (3200, 256, 0), "ornate_mirror_01": (900, 128, 0), "wall_clock": (500, 128, 0), "standing_picture_frame_01": (300, 96, 0), "hanging_picture_frame_01": (300, 128, 0), "fancy_picture_frame_01": (150, 192, 0), "hanging_industrial_lamp": (1500, 128, 0),
          "dirty_football": (900, 128, 0), "cardboard_box_01": (500, 160, 0), "WetFloorSign_01": (250, 96, 0), "tool_cart": (1800, 160, 0), "medical_box": (700, 96, 0), "classic_laptop": (900, 96, 0), "tea_set_01": (2600, 128, 0), "food_apple_01": (260, 64, 0), "carrot_cake": (500, 96, 0), "wine_bottles_01": (1500, 128, 0), "boombox": (1300, 160, 0), "gaming_console": (500, 96, 0), "vintage_suitcase": (1100, 192, 0), "throw_pillows_01": (900, 128, 0),
          "wooden_picnic_table": (1500, 192, 0), "painted_wooden_bench": (400, 128, 0), "outdoor_table_chair_set_01": (2400, 192, 0), "CoffeeCart_01": (4200, 256, 0), "covered_car": (2200, 192, 0), "standing_chalkboard_01": (500, 128, 0), "wheelchair_01": (3000, 160, 0), "trashbag": (900, 128, 0), "croissant": (300, 64, 0), "alarm_clock_01": (700, 64, 0), "dartboard": (400, 128, 0), "street_lamp_01": (1800, 128, 0), "plastic_crate_01": (1200, 128, 0), "Megaphone_01": (900, 96, 0), "vintage_video_camera": (1500, 96, 0), "projector_screen": (900, 128, 0), "old_bed_frame": (2200, 128, 0), "electric_stove": (1200, 160, 0), "metal_trash_can": (900, 128, 0)}
WOOD, PALE, STEEL, BLACK = ("ply", "c9a06c"), ("laminate", "ffffff"), "8d949e", "17181c"


# ---- things that come back in several places ----
def jersey(s, at, yaw=0.0, club=1, tint="ffffff"):
    """A shirt on its hanger, front to the room."""
    m = turn(yaw); at = np.array(at, float); pts = [(-.11, .30), (.11, .30), (.25, .24), (.42, .02), (.31, -.05), (.235, .06), (.225, -.40), (-.225, -.40), (-.235, .06), (-.31, -.05), (-.42, .02), (-.25, .24)]; f = [(0, 6, 1), (1, 6, 5), (1, 5, 2), (2, 5, 3), (3, 5, 4), (0, 7, 6), (0, 8, 7), (0, 11, 8), (11, 10, 8), (10, 9, 8)]; P, N = [], []
    for tri in f:
        for i in tri: x, y = pts[i]; P.append(m @ np.array([x, y, .02 * math.cos(x * 22) + .012 * (y < 0)]) + at); N.append(m @ np.array([.35 * math.sin(x * 22), 0, 1]))
    s.add("plain", P, np.array(N) / np.linalg.norm(N, axis=1, keepdims=True), [(p[0], p[1]) for p in P], tint, club); g = lambda x, y, z: m @ np.array([x, y, z]) + at; s.box((.17, .022, .02), g(0, .315, .012), tint="f0f0f0" if club == 1 else tint, yaw=yaw, club=2 if club else 0); s.tube(.006, .10, g(0, .37, 0), tint="9aa0a8", sides=6)


def lockers(s, start, way, count, yaw, own=-1, wide=.92, empty=()):
    """A row of open lockers with bench, shelf and shirts. start is the middle of the first one, at the wall."""
    m = turn(yaw); start = np.array(start, float); way = np.array(way, float)
    for i in range(count):
        o = start + way * wide * i; g = lambda x, y, z: m @ np.array([x, y, z]) + o
        s.box((.035, 2.02, .56), g(-wide / 2, 1.01, .28), *WOOD, yaw=yaw, skip="d"); s.box((wide, .035, .56), g(0, 1.86, .28), *WOOD, yaw=yaw); s.box((wide, .035, .52), g(0, .44, .30), *WOOD, yaw=yaw); s.box((wide - .06, .06, .46), g(0, .485, .31), tile="leather", tint="ffffff", yaw=yaw, bevel=.018, club=1); s.box((wide, 1.38, .02), g(0, 1.17, .015), *WOOD, yaw=yaw, skip="b"); s.box((wide - .04, .24, .02), g(0, .20, .47), *WOOD, yaw=yaw, skip="b")
        s.box((.44, .085, .012), g(0, 1.80, .565), tint="f2f3f5", yaw=yaw, club=1 if i != own else 2); s.tube(.009, .5, g(0, 1.66, .20), tint="b9bec6", sides=8, yaw=yaw, roll=PI / 2)
        if i == own: s.sheet("shirt", g(0, 1.24, .19), (.84, .84), yaw); s.sheet("name", g(0, 1.80, .573), (.44, .085), yaw)
        elif i not in empty: jersey(s, g(0, 1.25, .17), yaw)
        if (i * 7 + count) % 3 == 0: s.box((.34, .15, .26), g(.12, 1.955, .26), tint="22262e", yaw=yaw, bevel=.02)
        elif (i * 5) % 3 == 1: s.box((.26, .10, .30), g(-.14, 1.93, .27), tint="e9eaec", yaw=yaw, bevel=.02)
        for k in (-1, 1): s.box((.09, .07, .27), g(.10 * k + .1, .055, .30), tint=["d8e04a", "e8e9ec", "ef5a3c", "2b2e36"][(i * 3 + 1) % 4], yaw=yaw + .1 * k, bevel=.02)
    o = start + way * wide * count; s.box((.035, 2.02, .56), m @ np.array([-wide / 2, 1.01, .28]) + o, *WOOD, yaw=yaw, skip="d")


def strips(s, places, size=(1.5, .16), y=2.94, power=34, tint="eef3ff"):
    """Light panels in the ceiling."""
    for x, z in places: s.box((size[0], .03, size[1]), (x, y, z), tint=tint, glow=9, skip="u"); s.area((x, y - .03, z), (x, 0, z), (size[0], size[1]), power, tint)


def window(s, name, at, size, yaw, frame="f1f1ee", power=120, tint="dbe8ff", bars=2, deep=.12):
    """An opening in a wall with a view behind it. at is the middle on the inner side of the wall."""
    m = turn(yaw); at = np.array(at, float); g = lambda x, y, z: m @ np.array([x, y, z]) + at; w, h = size
    for x in (-w / 2, w / 2): s.box((.05, h + .1, deep + .04), g(x, 0, -deep / 2), tint=frame, yaw=yaw)
    for y in (-h / 2, h / 2): s.box((w + .1, .05, deep + .04 + (.10 if y < 0 else 0)), g(0, y, -deep / 2 + (.05 if y < 0 else 0)), tint=frame, yaw=yaw)
    for i in range(1, bars): s.box((.04, h, .04), g(-w / 2 + w * i / bars, 0, -deep + .02), tint=frame, yaw=yaw)
    s.sheet(name, g(0, 0, -deep - .02), (w * 1.06, h * 1.06), yaw)
    if power: s.area(g(0, 0, -deep * .4), g(0, -.35, 2), (w * .94, h * .94), power, tint)


def cup(s, at, size=1.0, tint="e0b24a"):
    x, y, z = at; k = size; s.box((.12 * k, .05 * k, .12 * k), (x, y + .025 * k, z), tint="1d1a18"); s.tube(.022 * k, .10 * k, (x, y + .10 * k, z), tint=tint, sides=10); s.tube(.035 * k, .15 * k, (x, y + .22 * k, z), tint=tint, sides=14, top=.075 * k)
    for d in (-1, 1): s.box((.012 * k, .10 * k, .02 * k), (x + d * .092 * k, y + .24 * k, z), tint=tint); s.box((.035 * k, .012 * k, .02 * k), (x + d * .075 * k, y + .285 * k, z), tint=tint)


def bottle(s, at, tint="bfe3f2", cap="2f6fd0"): x, y, z = at; s.tube(.032, .19, (x, y + .095, z), tint=tint, sides=10); s.tube(.013, .035, (x, y + .205, z), tint=cap, sides=8)


def table(s, size, at, top=WOOD, legs="2a2c31", yaw=0.0, thick=.045):
    w, h, d = size; x, _, z = at; m = turn(yaw); s.box((w, thick, d), (x, h - thick / 2, z), top[0], top[1], yaw=yaw, bevel=.008)
    for i in (-1, 1):
        for j in (-1, 1): p = m @ np.array([i * (w / 2 - .06), 0, j * (d / 2 - .06)]); s.box((.05, h - thick, .05), (x + p[0], (h - thick) / 2, z + p[2]), tint=legs, yaw=yaw)


def books(s, at, count, yaw=0.0, seed=1):
    r = np.random.RandomState(seed); m = turn(yaw); u = 0.0
    for i in range(count): w, h = r.uniform(.022, .05), r.uniform(.19, .27); s.box((w - .003, h, .17), m @ np.array([u + w / 2, h / 2, 0]) + np.array(at), tint=["8c2f2b", "24476b", "d9d2c3", "3d5a45", "c08a3a", "2a2a30", "6d4a6b"][r.randint(7)], yaw=yaw); u += w


def screen(s, name, at, size, yaw=0.0, stand=False):
    m = turn(yaw); at = np.array(at, float); w, h = size; s.box((w + .03, h + .03, .035), at, tint="0d0e11", yaw=yaw); s.sheet(name, m @ np.array([0, 0, .0195]) + at, (w, h), yaw)
    if stand: s.box((.05, .14, .03), at - np.array([0, h / 2 + .06, 0]), tint="1b1d22", yaw=yaw); s.box((.24, .015, .17), at - np.array([0, h / 2 + .13, 0]), tint="1b1d22", yaw=yaw)


def door(s, at, yaw, tint="5b6472", tall=2.08, wide=.92):
    m = turn(yaw); at = np.array(at, float); g = lambda x, y, z: m @ np.array([x, y, z]) + at; s.box((wide, tall, .05), g(0, tall / 2, .03), tint=tint, yaw=yaw, bevel=.006); s.tube(.012, .13, g(wide / 2 - .10, 1.02, .085), tint="c9ccd2", sides=8, yaw=yaw, roll=PI / 2)
    for x in (-1, 1): s.box((.07, tall + .07, .08), g(x * (wide / 2 + .035), (tall + .07) / 2, .03), tint="e6e7ea", yaw=yaw)
    s.box((wide + .14, .07, .08), g(0, tall + .035, .03), tint="e6e7ea", yaw=yaw)


def bed(s, at, yaw=0.0, cover="e9ebef", frame="b98a5a", wide=1.0, club=0):
    m = turn(yaw); at = np.array(at, float); g = lambda x, y, z: m @ np.array([x, y, z]) + at; s.box((wide, .22, 2.02), g(0, .22, 0), "ply", frame, yaw=yaw, bevel=.01); s.box((wide - .04, .18, 1.96), g(0, .42, 0), tint="f2f2f0", yaw=yaw, bevel=.05); s.box((wide + .02, .10, 1.36), g(0, .485, .30), "carpet", cover, yaw=yaw, bevel=.045, club=club); s.box((wide * .62, .13, .38), g(0, .565, -.74), tint="fafafa", yaw=yaw, bevel=.055); s.box((wide + .04, .92, .06), g(0, .46, -1.03), "ply", frame, yaw=yaw, bevel=.01)


# ---- the sets ----
def dressing(s):
    s.room(7.6, 6.4, 3.0, ("rubber", "cfd3da"), ("plaster", "dfe2e8"), ("plain", "d5d8dd"), skirting="3a3f48"); s.quad([(-3.79, 1.95, 3.19), (-3.79, 1.95, -3.19), (-3.79, 2.45, -3.19), (-3.79, 2.45, 3.19)], club=1); s.quad([(-3.79, 2.45, -3.19), (-3.79, 1.95, -3.19), (3.79, 1.95, -3.19), (3.79, 2.45, -3.19)], club=1)
    lockers(s, (-2.76, 0, -3.18), (1, 0, 0), 7, 0.0, own=3); lockers(s, (-3.78, 0, 2.2), (0, 0, -1), 5, PI / 2, empty=(2,)); s.sheet("crest", (0, 2.62, -3.17), (.62, .62), 0.0)
    s.box((1.9, 1.15, .04), (3.76, 1.55, -.6), tint="f4f5f6", yaw=-PI / 2, bevel=.01); s.sheet("tactics", (3.735, 1.55, -.6), (1.82, 1.07), -PI / 2); s.box((1.9, .04, .08), (3.72, .95, -.6), tint="aab0b8", yaw=-PI / 2); door(s, (3.8, 0, 1.7), -PI / 2, "3a4250")
    s.box((1.5, .62, .75), (.35, .35, .25), tint="2b2f38", bevel=.03); s.box((1.54, .05, .79), (.35, .68, .25), tint="c9ccd2", bevel=.012)
    for i in range(6): bottle(s, (-.2 + i * .085, .705, .12 + .06 * (i % 2)))
    s.box((.34, .05, .26), (.74, .73, .30), tint="ffffff", club=1, bevel=.015); s.box((.34, .05, .26), (.75, .78, .29), tint="ffffff", club=2, bevel=.015); s.prop("dirty_football", (1.55, 0, 1.0)); s.prop("medical_box", (3.35, 0, -1.9), -1.3); s.prop("WetFloorSign_01", (2.9, 0, 2.4), .6); s.box((.5, .55, .5), (3.4, .275, .55), tint="e3e6ea", bevel=.05)
    strips(s, [(-1.9, -1.4), (1.9, -1.4), (-1.9, 1.3), (1.9, 1.3), (0, 0)], power=30); s.bulb((0, 2.2, -2.4), 16, "ffe6c4")
    s.mark("you", (0, 0, -2.80), PI, .515); s.mark("a", (.92, 0, -2.80), PI, .515); s.mark("b", (-1.84, 0, -2.80), PI, .515); s.mark("c", (-3.40, 0, .36), -PI / 2, .515); s.mark("d", (-3.40, 0, 1.28), -PI / 2, .515); s.mark("stand", (0, 0, -1.35), 0.0); s.mark("x", (2.55, 0, -.75), PI / 2 - .25); s.mark("up.you", (-.75, 0, -1.5), -1.15); s.mark("up.a", (.35, 0, -1.15), PI / 2 + .35); s.mark("up.b", (-1.5, 0, -.75), -.7 - PI / 2); s.mark("up.x", (1.2, 0, -.35), .85)
    s.live("spot", (0, 2.9, -.6), (0, .6, -2.7), 2.6, "fff0dc", 7, True, 70); s.live("omni", (-2.2, 2.2, 1.6), None, .55, "cfdcff", 8)


def office(s):
    s.room(5.4, 4.8, 2.8, ("carpet", "5b6370"), {"n": ("plaster", "e9e7e2"), "e": ("plaster", "e9e7e2"), "s": ("plaster", "e9e7e2"), "w": ("plain", "ffffff", 1)}, holes={"n": [(.7, 3.9, .85, 2.25)]}); window(s, "view", (-.4, 1.55, -2.4), (3.2, 1.4), 0.0, bars=3, power=95)
    for k in range(9): s.box((3.16, .022, .045), (-.4, 2.20 - k * .035, -2.36), tint="f4f2ec", pitch=.5)
    s.box((1.9, .05, .85), (-.35, .745, -.75), *WOOD, bevel=.01); s.box((.05, .72, .75), (-1.24, .36, -.75), *WOOD); s.box((.05, .72, .75), (.54, .36, -.75), *WOOD); s.box((1.74, .42, .03), (-.35, .50, -.45), *WOOD)
    screen(s, "monitor", (-.95, 1.10, -.80), (.56, .34), 2.6, True); s.prop("desk_lamp_arm_01", (.38, .77, -1.0), -2.4, .62); s.box((.21, .012, .30), (-.25, .776, -.62), tint="f6f5f0", yaw=.15); s.box((.21, .02, .30), (-.02, .78, -.70), tint="2d6bb5", yaw=-.2); s.tube(.038, .09, (.16, .815, -.55), tint="f2f3f5"); s.prop("standing_picture_frame_01", (-.62, .77, -1.02), 2.9)
    s.prop("mid_century_lounge_chair", (-.35, 0, -1.55), 0, .86); s.prop("modern_arm_chair_01", (-.95, 0, .75), -.35 + PI, .88); s.prop("modern_arm_chair_01", (.42, 0, .80), .35 + PI, .88)
    s.prop("wooden_display_shelves_01", (2.42, 0, -.95), -PI / 2, 1.18); [cup(s, (2.42, y, z), k) for y, z, k in ((1.31, -.58, .9), (1.31, -.95, 1.0), (.89, -1.33, .8), (1.86, -.95, 1.25))]; books(s, (2.50, .89, -1.13), 6, PI / 2, 3); s.prop("dirty_football", (2.42, 1.86, -.50), 0, .9)
    s.box((1.55, 1.0, .035), (-2.67, 1.55, -.3), tint="f5f6f7", yaw=PI / 2, bevel=.008); s.sheet("tactics", (-2.648, 1.55, -.3), (1.48, .93), PI / 2); s.sheet("crest", (-2.68, 1.62, 1.25), (.62, .62), PI / 2); s.prop("potted_plant_02", (2.25, 0, .75), .4, .95); s.prop("drawer_cabinet", (2.45, 0, 1.75), -PI / 2, .62); door(s, (.9, 0, 2.4), PI, "a9793f"); s.prop("hanging_picture_frame_01", (-1.3, 1.2, 2.385), PI, .9); s.prop("wall_clock", (2.68, 2.1, .85), -PI / 2, 1.0)
    strips(s, [(-.3, .6)], (1.2, .30), 2.76, 26, "fff3e2"); s.bulb((.22, 1.12, -.85), 5, "ffc98a", .04)
    s.mark("a", (-.35, 0, -1.46), PI, .46); s.mark("you", (-.95, 0, .72), -.30, .43); s.mark("b", (.42, 0, .76), .30, .43); s.mark("up.a", (1.15, 0, -.75), PI - .35); s.mark("up.you", (.85, 0, .75), -.25); s.mark("up.b", (1.75, 0, .55), .55)
    s.live("spot", (-1.6, 2.6, -2.2), (0, .8, .6), 2.4, "e6eeff", 7, True, 75); s.live("omni", (.3, 1.3, -.7), None, .55, "ffcf9a", 3.4); s.live("omni", (1.6, 2.4, 1.8), None, .55, "fff0dc", 6)


def chairs(s, name, places, scale=1.0):
    """Furniture of Poly Haven looks along +Z. places: x, z, yaw of the person who sits there."""
    for x, z, yaw in places: s.prop(name, (x, 0, z), yaw + PI, scale)


def kitchen(s):
    s.room(5.6, 4.6, 2.6, ("tiles", "b9b2a6"), {"n": ("plaster", "f0e4cf"), "e": ("plaster", "e8d8bd"), "s": ("plaster", "f0e4cf"), "w": ("plaster", "c9d3c0")}, holes={"n": [(3.3, 4.9, 1.05, 2.1)]}); window(s, "view", (1.3, 1.575, -2.3), (1.6, 1.05), 0, power=46, tint="ffd9b0")
    for x in (-2.35, -1.75, -.55, .05): s.box((.58, .84, .58), (x, .44, -2.0), tint="e9ece6", bevel=.012); s.tube(.008, .16, (x, .76, -1.70), tint="b8bcc0", sides=6, roll=PI / 2)
    s.prop("electric_stove", (-1.15, 0, -1.98), 0, 1.02); s.box((1.2, .04, .62), (-2.05, .88, -1.99), *WOOD, bevel=.008); s.box((1.2, .04, .62), (-.25, .88, -1.99), *WOOD, bevel=.008)
    for x in (-2.35, -1.75, -.55, .05): s.box((.58, .62, .33), (x, 1.80, -2.13), tint="e9ece6", bevel=.012)
    s.box((.62, 1.78, .62), (2.35, .89, -1.95), tint="d9443a", bevel=.05); s.box((.02, .5, .03), (2.12, 1.25, -1.62), tint="e8e8ea"); s.sheet("note", (2.36, 1.42, -1.632), (.24, .30), 0)
    s.tube(.72, .04, (0, .74, .35), *WOOD, sides=36); s.tube(.05, .70, (0, .37, .35), *WOOD); s.tube(.30, .03, (0, .02, .35), *WOOD, sides=20); chairs(s, "dining_chair_02", [(0, 1.22, 0), (0, -.52, PI), (-.88, .35, -PI / 2), (.88, .35, PI / 2)])
    s.prop("carrot_cake", (.12, .76, .28), .5, 1.1); s.prop("tea_set_01", (-.12, .76, .52), 1.2, .62); s.prop("croissant", (.38, .765, .52), .6); s.prop("food_apple_01", (-.35, .76, .20)); s.box((.24, .012, .30), (.30, .767, .02), tint="f4f1e8", yaw=.5)
    s.prop("modern_ceiling_lamp_01", (0, 1.62, .35)) if "modern_ceiling_lamp_01" in s.store.items else s.ball(.17, (0, 1.78, .35), tint="fff0d2", glow=5); s.tube(.004, .8, (0, 2.2, .35), tint="222222", sides=5); s.bulb((0, 1.66, .35), 60, "ffc98a", .14); s.area((0, 2.5, 1.2), (0, 0, 1), (2, 1.2), 26, "ffe2bd")
    s.prop("wall_clock", (-2.78, 1.95, .3), PI / 2); s.prop("fancy_picture_frame_01", (-2.79, 1.45, 1.1), PI / 2); s.sheet("photo", (2.79, 1.55, .5), (.62, .82), -PI / 2, bright=False); s.box((.03, .90, .70), (2.795, 1.55, .5), "ply", "8a5a34"); s.prop("potted_plant_04", (.95, 1.03, -2.2), 0, 1.1); s.prop("dirty_football", (2.35, 0, 1.75)); door(s, (-1.9, 0, 2.3), PI, "e4dcc8")
    s.mark("you", (0, 0, 1.17), 0, .47); s.mark("a", (0, 0, -.47), PI, .47); s.mark("b", (-.84, 0, .35), -PI / 2, .47); s.mark("c", (.84, 0, .35), PI / 2, .47); s.mark("up.a", (-.55, 0, -1.35), PI - .3); s.mark("up.you", (.55, 0, -.75), .55); s.mark("up.b", (1.5, 0, .1), 1.0)
    s.live("spot", (0, 2.5, .5), (0, .6, .3), 1.9, "ffdcae", 5, True, 75); s.live("omni", (1.3, 1.9, -1.8), None, .7, "ffc793", 5); s.live("omni", (-1.6, 2.2, 1.8), None, .5, "fff0dc", 6)


def living(s):
    s.room(5.4, 5.0, 2.5, ("carpet", "8a6a52"), {"n": ("plaster", "b7c4b4"), "e": ("plaster", "e6ddcb"), "s": ("plaster", "e6ddcb"), "w": ("plaster", "e6ddcb")}, holes={"e": [(1.6, 3.2, .95, 2.05)]}); window(s, "view", (2.7, 1.5, -.1), (1.6, 1.1), -PI / 2, power=30, tint="cfdcff")
    s.prop("modern_wooden_cabinet", (0, 0, -2.2), 0, .62); screen(s, "tv", (0, 1.02, -2.28), (1.38, .776)); s.box((.4, .03, .2), (0, .44, -2.25), tint="15161a"); s.box((.06, .22, .04), (0, .55, -2.30), tint="15161a")
    s.prop("sofa_02", (0, 0, 1.15), PI, 1.10); s.prop("throw_pillows_01", (.72, .40, 1.12), PI + .3, .55); s.prop("ArmChair_01", (-1.85, 0, .15), PI / 2 + .55, .92); s.prop("modern_coffee_table_01", (0, 0, -.25), PI / 2, .92); s.prop("tea_set_01", (.1, .36, -.25), .4, .55); s.box((.22, .02, .30), (-.36, .37, -.2), tint="c9473a", yaw=.4)
    s.prop("wooden_display_shelves_01", (-2.45, 0, -1.6), PI / 2, 1.12); [cup(s, (-2.45, y, z), k, t) for y, z, k, t in ((1.24, -1.24, .8, "c9a24a"), (1.24, -1.6, .95, "d9b45a"), (.84, -1.96, .7, "b9bcc4"), (1.76, -1.55, 1.05, "e0b24a"), (1.76, -1.95, .75, "c98a4a"))]; books(s, (-2.52, .84, -1.45), 6, -PI / 2, 5)
    s.box((.62, .82, .03), (-1.35, 1.62, -2.485), "ply", "6b4426"); s.sheet("photo", (-1.35, 1.62, -2.466), (.54, .74), 0, bright=False); s.box((.52, .52, .03), (1.35, 1.68, -2.485), "ply", "6b4426"); s.sheet("crest", (1.35, 1.68, -2.466), (.42, .42), 0, bright=False); s.prop("standing_picture_frame_01", (.92, .425, -2.2), -.2, 1.0); s.prop("potted_plant_02", (2.25, 0, -2.0), 0, 1.0)
    s.tube(.14, .03, (2.2, .015, 1.5), tint="2b2622"); s.tube(.012, 1.45, (2.2, .74, 1.5), tint="2b2622", sides=8); s.tube(.20, .28, (2.2, 1.55, 1.5), tint="ffdca6", top=.12, caps=False, glow=3.0); s.bulb((2.2, 1.52, 1.5), 48, "ffbe7a", .10); s.prop("side_table_01", (-1.55, 0, 1.55), 0, .9); s.prop("alarm_clock_01", (-1.55, .5, 1.5), .4); s.area((0, 2.44, 0), (0, 0, 0), (1.6, 1.6), 20, "ffe0b8"); s.area((0, 1.02, -2.2), (0, .8, 0), (1.3, .7), 7, "9cc0ff"); door(s, (1.2, 0, 2.5), PI, "d8cfbb")
    s.mark("a", (-.55, 0, 1.12), 0, .40); s.mark("b", (.05, 0, 1.12), 0, .40); s.mark("c", (.62, 0, 1.12), 0, .40); s.mark("you", (-1.80, 0, .18), -PI / 2 + .55, .42); s.mark("up.you", (.6, 0, -1.35), -.6 - PI / 2); s.mark("up.a", (-.55, 0, -1.55), PI / 2 + .5 + PI); s.mark("up.b", (1.5, 0, -.6), .9); s.mark("up.c", (-1.2, 0, -.6), -.9)
    s.live("spot", (1.6, 2.35, 1.0), (-.4, .5, .2), 2.0, "ffcf9a", 6, True, 80); s.live("omni", (0, 1.1, -1.8), None, .8, "9cc0ff", 4); s.live("omni", (-1.5, 2.1, 1.9), None, .4, "ffe6c8", 6)


def flat(s):
    s.level = .50; s.room(7.4, 5.6, 2.9, ("parquet", "8f7a66"), {"n": None, "e": ("plaster", "565b66"), "s": ("plaster", "6d727d"), "w": ("panel", "8a6a54")} if False else {"n": ("plaster", "3c414c"), "e": ("plaster", "565b66"), "s": ("plaster", "6d727d"), "w": ("plaster", "464b57")}, ("plain", "b9bcc4"), holes={"n": [(.35, 7.05, .08, 2.62)]}, skirting="2a2d34"); window(s, "view", (0, 1.35, -2.8), (6.7, 2.54), 0, "1a1c22", 60, "8fb0ff", 5)
    s.box((2.7, .22, .95), (.2, .21, .75), "leather", "4a4f5a", bevel=.05); s.box((2.7, .52, .24), (.2, .52, 1.16), "leather", "4a4f5a", bevel=.08); s.box((.24, .42, .95), (-1.12, .42, .75), "leather", "4a4f5a", bevel=.07); s.box((.24, .42, .95), (1.52, .42, .75), "leather", "4a4f5a", bevel=.07); [s.box((1.18, .15, .78), (x, .395, .70), "leather", "5a5f6b", bevel=.05) for x in (-.40, .80)]; s.box((.42, .38, .14), (1.15, .62, .92), "carpet", "c98a3a", yaw=-.35, pitch=-.3, bevel=.05)
    s.box((3.4, .02, 2.4), (.2, .01, -.1), "carpet", "a7a2a0", bevel=.008); s.prop("modern_coffee_table_01", (.2, 0, -.45), PI / 2, 1.0); s.prop("gaming_console", (.42, .39, -.4), .4, .8); s.box((.16, .016, .23), (-.2, .40, -.5), tint="1a1b1f", yaw=.4); s.prop("wooden_bowl_01", (.0, .39, -.35)) if "wooden_bowl_01" in s.store.items else None; [s.prop("food_apple_01", (.02 + .07 * k, .40, -.33 + .05 * (k % 2))) for k in range(3)]
    s.prop("mid_century_lounge_chair", (-1.75, 0, -.9), -PI / 2 + PI + .35, .92); s.box((1.9, 1.07, .05), (-3.66, 1.45, -.3), tint="0c0d10", yaw=PI / 2); s.sheet("tv", (-3.632, 1.45, -.3), (1.84, 1.03), PI / 2); s.box((2.4, .32, .42), (-3.45, .22, -.3), "ply", "5c4230", yaw=PI / 2, bevel=.01); s.prop("boombox", (-3.45, .38, .65), PI / 2, .8)
    s.box((2.2, .06, .8), (2.6, 1.02, 1.55), tint="e8e6e2", bevel=.012); s.box((2.1, 1.0, .6), (2.6, .5, 1.6), "ply", "4a3a30"); [s.prop("metal_stool_01", (x, 0, .95), 0, .86) for x in (2.0, 2.75, 3.4)]; s.prop("wine_bottles_01", (3.1, 1.05, 1.6), .2, .9); [s.tube(.05, .11, (x, 1.10, 1.45), tint="f0f0f0") for x in (1.9, 2.1)]
    for x in (2.0, 2.7, 3.4): s.tube(.09, .16, (x, 2.02, 1.5), tint="ffd9a0", glow=5, top=.05); s.tube(.004, .8, (x, 2.5, 1.5), tint="111111", sides=5); s.bulb((x, 1.90, 1.5), 9, "ffc27a", .05)
    s.tube(.012, 1.5, (-1.35, .75, 1.35), tint="1a1a1e", sides=8); s.tube(.17, .24, (-1.35, 1.60, 1.35), tint="ffd9a0", top=.12, glow=4, caps=False); s.bulb((-1.35, 1.58, 1.35), 22, "ffb870", .08); s.prop("potted_plant_01", (3.2, 0, -2.2), .3, 1.1); s.sheet("poster", (1.2, 1.7, 2.79), (.9, 1.2), PI, bright=False); s.box((.98, 1.28, .02), (1.2, 1.7, 2.80), tint="101114"); s.box((3.3, .02, .05), (0, 2.86, 0), tint="ffcf98", glow=5)
    s.mark("you", (-.40, 0, .66), 0, .47); s.mark("a", (.85, 0, .66), 0, .47); s.mark("b", (-1.70, 0, -.88), -PI / 2 - .35 + PI * 0 - .0, .43); s.mark("up.you", (1.0, 0, -2.0), .15); s.mark("up.a", (2.0, 0, -1.6), .75); s.mark("up.b", (-.6, 0, -1.7), -.9); s.marks["b"][3] = round(-PI / 2 + .35, 3)
    s.live("spot", (-1.2, 2.6, 1.6), (.2, .6, .2), 1.9, "ffc890", 7, True, 80); s.live("omni", (0, 1.8, -2.6), None, 1.0, "86a8ff", 6); s.live("omni", (2.6, 1.9, 1.2), None, .7, "ffc27a", 4)


def tunnel(s):
    s.room(3.4, 15, 2.9, ("rubber", "ffffff"), {"n": ("concrete", "6a707c"), "e": ("concrete", "7a808c"), "s": ("concrete", "6a707c"), "w": ("concrete", "7a808c")}, ("plain", "2b2e36"), holes={"n": [(.45, 2.95, 0, 2.5)]}, skirting=None); s.sheet("light", (0, 1.25, -7.75), (2.7, 2.6), 0)
    for x, f in ((-1.695, ((0, 0), (0, 1))), (1.695, None)):
        sign = 1 if x < 0 else -1; c = [(x, .95, 7.4 * sign), (x, .95, -7.4 * sign), (x, 1.62, -7.4 * sign), (x, 1.62, 7.4 * sign)]; s.quad(c, club=1); c = [(x * .9995, 1.64, 7.4 * sign), (x * .9995, 1.64, -7.4 * sign), (x * .9995, 1.70, -7.4 * sign), (x * .9995, 1.70, 7.4 * sign)]; s.quad(c, club=2, glow=.25)
    for k in range(6): z = 6.2 - k * 2.5; s.box((.16, .04, 1.5), (-1.0, 2.86, z), tint="f0f5ff", glow=9); s.box((.16, .04, 1.5), (1.0, 2.86, z), tint="f0f5ff", glow=9); s.area((-1.0, 2.82, z), (-1.0, 0, z), (.16, 1.5), 12, "e6efff"); s.area((1.0, 2.82, z), (1.0, 0, z), (.16, 1.5), 12, "e6efff"); s.box((3.4, .16, .22), (0, 2.80, z + 1.25), "concrete", "565b66")
    s.area((0, 1.3, -7.4), (0, 1.0, 0), (2.4, 2.2), 130, "f2f6ff"); s.sheet("crest", (-1.685, 1.3, 1.2), (.66, .66), PI / 2); s.sheet("crest2", (1.685, 1.3, -1.4), (.66, .66), -PI / 2); door(s, (-1.7, 0, 4.6), PI / 2, "2f3540"); door(s, (1.7, 0, 3.0), -PI / 2, "2f3540"); s.prop("dirty_football", (1.3, 0, -1.0)); s.prop("WetFloorSign_01", (-1.35, 0, -3.2), .5); [s.box((.05, 1.0, .05), (x, .5, -5.9), tint="c9ccd2") for x in (-1.3, 1.3)]
    s.mark("you", (-.25, 0, 1.6), 0); s.mark("a", (.62, 0, 1.75), 0); s.mark("b", (-.95, 0, 2.7), 0); s.mark("c", (.45, 0, 3.0), 0); s.mark("d", (-.4, 0, 4.2), 0); s.mark("x", (.75, 0, -.4), PI + .5); s.mark("up.you", (-.42, 0, .5), -PI / 2 - .25); s.mark("up.a", (.48, 0, .35), PI / 2 - .1); s.mark("up.x", (.4, 0, -.7), PI)
    s.live("spot", (0, 2.6, -4.5), (0, 1.0, 1.8), 3.2, "eef4ff", 11, True, 60); s.live("omni", (0, 2.5, 3.6), None, .7, "dfe8ff", 6); s.live("omni", (0, 2.4, .2), None, .5, "dfe8ff", 5)


def bus(s):
    s.level = .62; s.room(2.5, 9.6, 2.15, ("carpet", "3a3f4c"), {"n": ("plain", "3b3f49"), "e": ("plain", "4a4f5b"), "s": ("plain", "3b3f49"), "w": ("plain", "4a4f5b")}, ("plain", "c3c6cd"), holes={"e": [(.3, 9.3, .95, 1.75)], "w": [(.3, 9.3, .95, 1.75)]}, skirting=None); s.sheet("view", (1.32, 1.35, 0), (9.6, 1.3), -PI / 2); s.sheet("view2", (-1.32, 1.35, 0), (9.6, 1.3), PI / 2)
    for x in (-1.24, 1.24):
        for z in (-3.0, -.6, 1.8, 4.2): s.box((.05, .82, .10), (x, 1.35, z), tint="23262d")
        s.box((.42, .30, 9.4), (x * .80, 1.97, 0), tint="d9dbe0", bevel=.06); s.box((.03, .03, 9.4), (x * .62, 1.82, 0), tint="ffd9a8", glow=3.5)
    for row in range(7):
        z = -3.6 + row * 1.12
        for x in (-.98, -.52, .52, .98): s.box((.43, .13, .46), (x, .44, z), "leather", "2f333d", bevel=.05); s.box((.43, .74, .12), (x, .82, z + .27), "leather", "2f333d", pitch=.13, bevel=.05); s.box((.30, .20, .10), (x, 1.24, z + .34), "leather", "ffffff", pitch=.13, bevel=.045, club=1)
        for x in (-.75, .75): s.box((.90, .30, .08), (x, .22, z + .05), tint="1c1e24")
    s.area((0, 2.1, 0), (0, 0, 0), (.3, 9), 40, "ffe3bf"); s.area((1.2, 1.35, 0), (-1, .8, 0), (9, .8), 40, "8fb0ff"); s.area((-1.2, 1.35, 0), (1, .8, 0), (9, .8), 40, "8fb0ff"); s.box((.16, .24, .08), (-.98, .62, -.30), tint="20222a", bevel=.02)
    s.mark("you", (-.98, 0, -.24), 0, .50); s.mark("a", (-.52, 0, -.24), 0, .50); s.mark("b", (.52, 0, -.24), 0, .50); s.mark("c", (.98, 0, .88), 0, .50); s.mark("d", (-.98, 0, .88), 0, .50); s.mark("x", (0, 0, -1.7), PI); s.mark("up.you", (0, 0, -1.2), PI); s.mark("up.a", (0, 0, -2.0), 0)
    s.live("spot", (.2, 2.0, -1.6), (-.7, .8, -.1), 1.8, "ffe0b8", 5, True, 85); s.live("omni", (-1.15, 1.4, -.8), None, .8, "90b0ff", 3.4); s.live("omni", (1.0, 1.5, .6), None, .5, "90b0ff", 4)


def gym(s):
    s.room(8.4, 6.4, 3.4, ("rubber", "f0f2f6"), {"n": ("concrete", "d9dce2"), "e": ("white_brick", "ffffff"), "s": ("concrete", "d9dce2"), "w": ("concrete", "d9dce2")}, ("plain", "3a3d45"), holes={"n": [(.6, 7.8, .7, 2.8)]}); window(s, "view", (0, 1.75, -3.2), (7.2, 2.1), 0, "2a2d34", 190, "e6eeff", 6); s.quad([(4.19, 2.2, -3.2), (4.19, 2.2, 3.2), (4.19, 2.75, 3.2), (4.19, 2.75, -3.2)], club=1)
    for x in (-2.6, 0): s.box((.5, .10, 1.25), (x, .45, .3), "leather", "20232a", bevel=.04); [s.box((.06, .42, .06), (x + d, .21, z), tint="8d949e") for d in (-.16, .16) for z in (-.2, .8)]; [s.box((.07, 1.25, .07), (x + d, .62, -.42), tint="3a3e47") for d in (-.52, .52)]; s.tube(.014, 2.0, (x, 1.18, -.38), tint="c9ccd2", sides=8, roll=PI / 2); [s.tube(.22, .045, (x + d * .86, 1.18, -.38), tint="22252c", sides=22, roll=PI / 2) for d in (-1, 1)]; [s.tube(.17, .04, (x + d * .92, 1.18, -.38), tint="c9302c" if x else "e0b02c", sides=22, roll=PI / 2) for d in (-1, 1)]
    s.box((3.0, .06, .45), (-1.2, .42, 2.85), tint="3a3e47"); s.box((3.0, .06, .45), (-1.2, .82, 2.85), tint="3a3e47"); [s.box((.05, .9, .4), (x, .45, 2.85), tint="2a2d34") for x in (-2.68, .28)]
    for k in range(9):
        for y in (.51, .91): x = -2.5 + k * .32; s.tube(.012, .16, (x, y, 2.82), tint="b9bec6", sides=6, pitch=PI / 2); [s.tube(.045 + .003 * k, .07, (x, y, 2.82 + d * .10), tint="17181c", sides=12, pitch=PI / 2) for d in (-1, 1)]
    for x in (2.6, 3.5): s.box((.62, .14, 1.6), (x, .10, -1.2), tint="22252c", bevel=.03); s.box((.46, .02, 1.45), (x, .18, -1.15), "rubber", "9a9ca4"); [s.box((.05, 1.15, .05), (x + d, .68, -1.9), tint="8d949e", pitch=-.12) for d in (-.28, .28)]; s.box((.60, .26, .05), (x, 1.28, -1.98), tint="17181c", pitch=-.35, bevel=.02)
    s.box((2.6, 1.9, .02), (2.2, 1.25, 3.185), tint="b9c3cf", yaw=PI); s.ball(.33, (1.4, .33, 2.2), tint="2f6fd0", sides=22); s.ball(.27, (3.3, .27, 2.3), tint="e0e2e8", sides=22, club=1); s.box((1.7, .015, .6), (1.6, .008, 1.0), "leather", "4a6a8c", yaw=.2)
    for x in (-2.6, 0, 2.6): s.box((1.9, .05, .10), (x, 3.3, .6), tint="f2f6ff", glow=8); s.area((x, 3.26, .6), (x, 0, .6), (1.9, .1), 24, "eef4ff")
    s.mark("you", (-2.6, 0, .75), PI, .50); s.mark("a", (-1.35, 0, .35), PI / 2 + .2); s.mark("b", (0, 0, .75), PI, .50); s.mark("x", (.9, 0, -.6), PI / 2 - .3); s.mark("up.you", (1.35, 0, .5), -.9); s.mark("up.a", (2.25, 0, .05), PI / 2 + .1 + .4); s.mark("up.b", (.9, 0, 1.6), -.5); s.mark("run", (2.6, .18, -1.1), 0)
    s.live("spot", (-.6, 3.1, -2.8), (-.6, .8, .6), 3.0, "eef3ff", 9, True, 75); s.live("omni", (1.5, 2.8, 1.8), None, .7, "fff0dc", 7); s.live("omni", (-3.4, 2.4, 1.2), None, .5, "dfe8ff", 6)


def physio(s):
    s.room(5.4, 4.6, 2.7, ("laminate", "dfe3e8"), {"n": ("plaster", "eef2f5"), "e": ("plaster", "eef2f5"), "s": ("plaster", "eef2f5"), "w": ("plain", "ffffff", 1)}, holes={"n": [(3.1, 4.9, 1.3, 2.2)]}); window(s, "view", (1.3, 1.75, -2.3), (1.8, .9), 0, power=50)
    for x in (-1.1, 1.35): s.box((.68, .12, 1.95), (x, .74, -.2), "leather", "2a4a7a", bevel=.045); s.box((.60, .06, 1.8), (x, .655, -.2), tint="d9dce2"); [s.box((.06, .62, .06), (x + a * .24, .31, -.2 + b * .72), tint="aab0b8") for a in (-1, 1) for b in (-1, 1)]; s.box((.62, .015, 1.0), (x, .81, .25), "carpet", "f7f8fa", bevel=.006); s.box((.42, .10, .26), (x, .84, -.98), "leather", "2a4a7a", bevel=.045)
    s.box((2.6, .86, .5), (-1.2, .43, -2.03), tint="f2f4f6", bevel=.01); s.box((2.64, .04, .54), (-1.2, .88, -2.03), tint="c3cad3", bevel=.008); [s.tube(.035, .16, (-2.2 + k * .14, .98, -2.05), tint=c, sides=12) for k, c in enumerate(("ffffff", "9ad0e8", "f0e0a0", "ffffff", "e89a9a"))]; [s.box((.12, .07, .12), (-1.2 + k * .15, .935, -2.0), tint=c, bevel=.02) for k, c in enumerate(("2f6fd0", "e05a3a", "f2f2f2", "3aa06a"))]; s.prop("medical_box", (-.25, .90, -2.03), .2)
    s.box((1.5, .8, .32), (-1.5, 1.75, -2.13), tint="ffffff", bevel=.01); s.box((.62, .88, .02), (2.685, 1.55, -.7), tint="f6f4ea", yaw=-PI / 2); s.sheet("body", (2.67, 1.55, -.7), (.58, .84), -PI / 2, bright=False); s.sheet("crest", (-2.68, 1.7, -.2), (.7, .7), PI / 2); s.box((.8, .6, 1.4), (-2.2, .3, 1.35), tint="e6e9ee", bevel=.06); s.box((.66, .02, 1.26), (-2.2, .605, 1.35), tint="7ab8e0"); s.prop("tool_cart", (.15, 0, 1.9), PI, .7, "d9e6f2"); s.prop("wheelchair_01", (2.1, 0, 1.6), -2.4, .9); s.ball(.30, (.15, .30, -1.2), tint="3aa06a", sides=22); door(s, (-.8, 0, 2.3), PI, "8fa3b8")
    strips(s, [(-1.1, 0), (1.35, 0)], (1.2, .30), 2.66, 30, "f2f7ff")
    s.mark("you", (-1.1, 0, .35), PI + .25, .82); s.mark("a", (-.15, 0, .65), PI / 2 - .45); s.mark("b", (1.35, 0, .35), PI, .82); s.mark("x", (.35, 0, -.4), PI / 2 + .3); s.mark("up.you", (-.15, 0, 1.15), -.7); s.mark("up.a", (.65, 0, .65), PI / 2 + .9)
    s.live("spot", (.4, 2.55, 1.4), (-1.0, .8, .1), 2.4, "f4f8ff", 6, True, 80); s.live("omni", (1.3, 1.9, -1.6), None, .7, "dfe8ff", 5); s.live("omni", (-2.0, 2.2, 1.0), None, .4, "fff0dc", 5)


def barber(s):
    s.room(5.0, 4.8, 2.9, ("slabs", "e9e4dc"), {"n": ("panel", "ffffff"), "e": ("brick", "ffffff"), "s": ("brick", "ffffff"), "w": ("plaster", "2f5a52")}, ("plain", "2f3238"), holes={"s": [(1.2, 3.8, .7, 2.3)]}, skirting="2a1a12"); window(s, "view", (0, 1.5, 2.4), (2.6, 1.6), PI, "2a1a12", 60, "ffd9b0", 3)
    s.box((3.9, .05, .42), (0, .86, -2.18), "dark", "ffffff", bevel=.01); s.box((3.9, .30, .36), (0, .68, -2.2), "dark", "ffffff")
    for x in (-1.25, 0, 1.25):
        s.box((.86, 1.10, .03), (x, 1.62, -2.385), "dark", "ffffff"); s.quad([(x - .38, 1.12, -2.365), (x + .38, 1.12, -2.365), (x + .38, 2.12, -2.365), (x - .38, 2.12, -2.365)], tint="9fb0bd"); [s.ball(.034, (x + d * .46, 1.18 + k * .21, -2.34), tint="ffe6b8", glow=9, sides=10) for d in (-1, 1) for k in range(5)]
        [s.bulb((x + d * .46, 1.6, -2.24), 9, "ffcf98", .2) for d in (-1, 1)]; [s.tube(.028, .14 + .03 * (k % 2), (x - .28 + k * .075, .96, -2.2), tint=("8c5a2a", "d9e6ea", "2a6a5a", "c9a24a", "e8e8e8")[k], sides=10) for k in range(5)]
    s.prop("BarberShopChair_01", (-1.25, 0, -1.1), PI, 1.0); s.prop("BarberShopChair_01", (.35, 0, -1.1), PI, 1.0); s.prop("GreenChair_01", (2.1, 0, .4), -PI / 2, .9); s.prop("GreenChair_01", (2.1, 0, 1.2), -PI / 2, .9); s.prop("side_table_01", (2.15, 0, -.35), 0, .8); s.box((.22, .02, .30), (2.12, .46, -.35), tint="c9473a", yaw=.3); s.prop("boombox", (1.6, .885, -2.18), 0, .7); s.prop("dartboard", (2.49, 1.7, .9), -PI / 2); s.sheet("poster", (-2.49, 1.65, .7), (.8, 1.1), PI / 2, bright=False); s.box((.03, 1.16, .86), (-2.495, 1.65, .7), "dark", "ffffff"); s.prop("wall_clock", (-2.48, 2.3, -.6), PI / 2)
    s.tube(.07, .60, (-2.36, 1.75, 1.9), tint="f4f4f4", sides=16); [s.tube(.0715, .07, (-2.36, 1.52 + k * .15, 1.9), tint="c9302c" if k % 2 else "2f5fd0", sides=16) for k in range(4)]; s.prop("hanging_industrial_lamp", (-.45, 1.75, .6), 0, .85, "d9b070"); s.bulb((-.45, 1.75, .6), 34, "ffca8a", .1); s.area((0, 2.8, -.3), (0, 0, -.3), (2.4, 1.2), 26, "ffe6c8")
    s.mark("you", (-1.25, 0, -1.05), 0, .58); s.mark("a", (-1.35, 0, -.28), .1); s.mark("b", (.35, 0, -1.05), 0, .58); s.mark("c", (2.05, 0, .4), PI / 2, .46); s.mark("x", (.6, 0, .25), .25); s.mark("up.you", (-.3, 0, .55), -PI / 2 + .4); s.mark("up.a", (-1.15, 0, .15), PI + PI / 2 - .1)
    s.live("spot", (.4, 2.6, .5), (-1.0, .9, -1.0), 2.4, "ffe0b4", 6, True, 80); s.live("omni", (-1.25, 1.7, -2.1), None, .9, "ffd9a0", 3.6); s.live("omni", (1.5, 2.1, 1.6), None, .5, "ffcf98", 5)


def podcast(s):
    s.level = .46; s.room(4.6, 4.2, 2.7, ("carpet", "3a3438"), {"n": ("plain", "24262d"), "e": ("plain", "2c2e36"), "s": ("plain", "24262d"), "w": ("brick", "9a8a80")}, ("plain", "1c1d22"), skirting=None)
    for i in range(9):
        for j in range(5): x, y = -2.05 + i * .51, .28 + j * .52; s.box((.48, .48, .05), (x, y, -2.08), tint=("33363f", "2a2c34", "3c3f4a")[(i * 2 + j) % 3], bevel=.05)
    s.box((1.25, .05, .05), (0, 2.05, -2.0), tint="ff5a78", glow=9); s.box((1.25, .05, .05), (0, 1.42, -2.0), tint="ff5a78", glow=9); [s.box((.05, .68, .05), (x, 1.735, -2.0), tint="ff5a78", glow=9) for x in (-.62, .62)]; s.sheet("sign", (0, 1.735, -1.99), (1.1, .5), 0); s.area((0, 1.7, -1.95), (0, 1.0, 0), (1.3, .7), 26, "ff6a88")
    table(s, (1.9, .74, .95), (0, 0, -.15), ("dark", "ffffff"), "1b1c20"); chairs(s, "mid_century_lounge_chair", [(-.75, -.98, PI + .25), (.75, -.98, PI - .25)], .86); chairs(s, "mid_century_lounge_chair", [(0, .85, 0)], .86)
    for x, z, a in ((-.55, -.40, .5), (.55, -.40, -.5), (0, .12, PI)): s.tube(.05, .02, (x, .755, z), tint="17181c"); s.tube(.008, .30, (x, .90, z), tint="8d949e", sides=6); s.tube(.032, .13, (x + .10 * math.sin(a), 1.06, z + .10 * math.cos(a) * -1), tint="17181c", sides=12, pitch=PI / 2 - .3, yaw=a); s.tube(.034, .05, (x + .13 * math.sin(a), 1.07, z - .13 * math.cos(a)), tint="8d949e", sides=12, pitch=PI / 2 - .3, yaw=a)
    s.prop("classic_laptop", (-.2, .74, -.42), PI, .42); [s.tube(.038, .09, (x, .785, z), tint=t) for x, z, t in ((-.85, -.2, "ff5a78"), (.85, -.2, "f0f0f0"), (.3, .15, "f0f0f0"))]; s.prop("vintage_video_camera", (1.75, 1.35, 1.2), 2.3, 1.6); s.tube(.02, 1.35, (1.75, .67, 1.2), tint="17181c", sides=8); s.prop("potted_plant_02", (-1.95, 0, 1.4), 0, .95); s.sheet("poster", (-2.29, 1.6, .0), (.75, 1.0), PI / 2, bright=False); s.box((.02, 1.06, .81), (-2.295, 1.6, 0), tint="101114")
    s.tube(.16, .22, (1.9, 1.45, -1.5), tint="ffc27a", glow=5, top=.10, caps=False); s.tube(.012, 1.4, (1.9, .7, -1.5), tint="17181c", sides=8); s.bulb((1.9, 1.42, -1.5), 24, "ffb468", .1); s.area((0, 2.6, .6), (0, .8, -.4), (1.4, .7), 22, "ffe6cc")
    s.mark("a", (-.75, 0, -.92), PI + .25, .44); s.mark("b", (.75, 0, -.92), PI - .25, .44); s.mark("you", (0, 0, .80), 0, .44); s.mark("up.you", (1.0, 0, 1.0), -.9); s.mark("up.a", (.1, 0, 1.4), -.9 + PI)
    s.live("spot", (1.2, 2.5, 1.0), (-.4, 1.0, -.7), 2.0, "ffe6cc", 6, True, 80); s.live("omni", (0, 1.6, -1.8), None, 1.0, "ff6a88", 4); s.live("omni", (-1.0, 2.2, -1.6), None, .9, "ffd0a0", 5)


def studio(s):
    s.level = .60; s.room(12, 9, 4.6, ("plain", "0d1428"), {k: ("plain", "141c36") for k in "nesw"}, ("plain", "0a0d18"), skirting=None); s.box((6.6, 3.72, .10), (0, 2.45, -4.0), tint="0a0c12"); s.sheet("screen", (0, 2.45, -3.94), (6.5, 3.62), 0); s.area((0, 2.4, -3.85), (0, 1, 0), (6.4, 3.5), 90, "86a8ff")
    for x in (-1, 1):
        s.box((.10, 3.9, .10), (x * 3.42, 2.4, -3.92), tint="b6ff5a", club=0, glow=6)
        for i in range(5): s.box((.14, 5.2, .08), (x * (4.1 + i * .40), 2.2, -3.7 + i * .62), tint=("3f6bff", "355cdc", "2b4cb8", "223c94", "1a2f74")[i], roll=-.14, glow=(5.5, 4.2, 3.0, 2.0, 1.2)[i])
        s.area((x * 4.6, 2.2, -2.6), (0, 1, 0), (1.6, 3.6), 46, "4a74ff")
    s.tube(3.3, .16, (0, .08, -1.6), tint="1b2650", sides=56); s.tube(3.32, .03, (0, .04, -1.6), tint="6f9bff", sides=56, glow=4, caps=False)
    for i in range(17): a = (i - 8) * .115; x, z = math.sin(a) * 2.5, math.cos(a) * 2.5 - 2.6; s.box((.30, .80, .06), (x, .56, z), tint="16204a", yaw=a); s.box((.30, .035, .075), (x, .80, z), tint="b6ff5a", yaw=a, glow=5); s.box((.31, .05, .66), (x - math.sin(a) * .28, .985, z - math.cos(a) * .28), tint="dfe5f2", yaw=a)
    for x in (-3.0, 0, 3.0): s.box((.5, .10, .34), (x, 4.4, 1.6), tint="fff6e6", glow=9); s.area((x, 4.3, 1.8), (x * .3, 1.2, -1), (.8, .5), 210, "fff2e2")
    s.prop("vintage_video_camera", (2.9, 1.5, 2.6), .7, 3.4); s.tube(.05, 1.5, (2.9, .75, 2.6), tint="17181c"); s.tube(.45, .06, (2.9, .03, 2.6), tint="17181c")
    s.mark("a", (-.72, .16, -.72), PI + .15); s.mark("b", (.78, .16, -.72), PI - .15); s.mark("you", (2.0, .16, -1.0), PI - .45); s.mark("up.you", (1.2, .16, -2.2), PI - .3); s.mark("up.a", (-.4, .16, -2.3), PI + .4)
    s.live("spot", (-1.8, 4.2, 2.4), (0, 1.3, -.8), 4.2, "fff0dc", 10, True, 45); s.live("spot", (2.4, 4.0, -3.2), (0, 1.4, -.7), 2.6, "8fb0ff", 8, False, 60); s.live("omni", (1.8, 2.6, 2.2), None, .6, "fff0dc", 7)


def press(s):
    s.room(8.0, 7.0, 3.0, ("carpet", "4a5262"), {"n": ("plaster", "2b3344"), "e": ("plaster", "8a92a2"), "s": ("plaster", "8a92a2"), "w": ("plaster", "8a92a2")}, ("plain", "c9ccd4")); s.sheet("wall", (0, 1.45, -2.65), (4.6, 2.6), 0, bright=False); s.box((4.7, 2.7, .06), (0, 1.45, -2.70), tint="1b2130"); s.box((5.4, .20, 1.9), (0, .10, -2.2), "carpet", "39404f")
    s.box((3.4, .05, .72), (0, .95, -1.68), "ply", "3a2a20", bevel=.01); s.box((3.4, .76, .04), (0, .58, -1.36), club=1); s.sheet("crest", (0, .60, -1.335), (.50, .50), 0)
    for k in range(9): x = -.56 + k * .14; s.tube(.008, .22, (x, 1.06, -1.52 + .04 * (k % 2)), tint="17181c", sides=6, pitch=-.45); s.box((.05, .055, .05), (x, 1.165, -1.575 + .04 * (k % 2)), tint=("c3202c", "1d56c9", "e9b31f", "1a1c22", "1f8f58", "e8eaf0", "7a2bbd", "e06a20", "2aa0b0")[k], pitch=-.45, bevel=.008); s.ball(.021, (x, 1.205, -1.60 + .04 * (k % 2)), tint="1a1b1f", sides=8)
    [bottle(s, (x, .975, -1.72)) for x in (-1.1, -.98, 1.05)]; chairs(s, "SchoolChair_01", [(-1.1, -2.2, PI), (0, -2.2, PI), (1.1, -2.2, PI)]) if False else [s.box((.48, .06, .46), (x, .66, -2.15), "leather", "22262f", bevel=.02) or s.box((.48, .55, .06), (x, .98, -2.40), "leather", "22262f", bevel=.02) for x in (-1.1, 0, 1.1)]
    for r in range(3): chairs(s, "SchoolChair_01", [(-2.6 + c * .74 + .1 * (r % 2), .55 + r * .95, 0) for c in range(8)], .9)
    s.prop("vintage_video_camera", (-3.2, 1.45, 1.2), .5, 2.6); s.tube(.03, 1.4, (-3.2, .7, 1.2), tint="17181c", sides=8); s.prop("vintage_video_camera", (3.2, 1.45, .8), -.55, 2.6); s.tube(.03, 1.4, (3.2, .7, .8), tint="17181c", sides=8); strips(s, [(-1.7, .8), (1.7, .8), (-1.7, 2.6), (1.7, 2.6)], (1.5, .3), 2.96, 22); s.area((0, 2.9, .2), (0, 1.2, -2.0), (3.0, .5), 70, "fff6ea"); door(s, (3.4, 0, -3.5), 0, "3a4250")
    s.mark("you", (0, .20, -2.08), PI, .50); s.mark("a", (-1.1, .20, -2.08), PI, .50); s.mark("b", (1.1, .20, -2.08), PI, .50); [s.mark(n, (x, 0, z), 0, .43) for n, x, z in (("c", -1.02, .50), ("d", .36, .50), ("e", 1.2, 1.45), ("f", -1.7, 1.45), ("g", -.3, 1.45), ("h", 2.0, .50))]; s.mark("up.you", (2.6, 0, -1.3), .55); s.mark("up.a", (3.2, 0, -2.1), PI + .55)
    s.live("spot", (-1.0, 2.8, .6), (0, 1.1, -2.1), 3.0, "fff4e4", 7, True, 60); s.live("omni", (1.6, 2.4, -1.2), None, .6, "dfe8ff", 5); s.live("omni", (0, 2.6, 2.4), None, .45, "dfe8ff", 7)


def hotel(s):
    s.level = .60; s.room(5.6, 4.6, 2.6, ("carpet", "6a4a4a"), {"n": ("plaster", "b8a68c"), "e": ("plaster", "cbbda6"), "s": ("plaster", "cbbda6"), "w": ("panel", "e0c8b0")}, holes={"e": [(.5, 3.7, .10, 2.25)]}); window(s, "view", (2.8, 1.175, -.2), (3.2, 2.15), -PI / 2, "f0ece2", 40, "9ab4ff", 3)
    for z in (-1.25, .75): bed(s, (-1.65, 0, z), PI / 2 + PI * 0, "e6e2da", "7a4a2c"); s.box((1.0, .11, .5), (-1.02, .50, z), "carpet", "ffffff", yaw=PI / 2, bevel=.03, club=1)
    s.box((.42, .5, .42), (-2.52, .25, -.25), "dark", "ffffff", bevel=.01); s.tube(.09, .03, (-2.52, .515, -.25), tint="c9a86a"); s.tube(.012, .22, (-2.52, .63, -.25), tint="c9a86a", sides=8); s.tube(.13, .18, (-2.52, .82, -.25), tint="ffdca6", glow=4, top=.09, caps=False); s.bulb((-2.50, .80, -.25), 30, "ffbe7a", .08); s.prop("alarm_clock_01", (-2.42, .50, -.12), PI / 2)
    s.box((1.9, .05, .5), (.4, .74, -2.03), "dark", "ffffff", bevel=.01); [s.box((.05, .72, .46), (x, .36, -2.03), "dark", "ffffff") for x in (-.5, 1.3)]; screen(s, "tv", (.4, 1.35, -2.24), (1.05, .59)); s.prop("vintage_suitcase", (1.95, 0, -1.75), -.4, .8); s.prop("modern_arm_chair_01", (1.75, 0, .95), -PI / 2 - .5, .86); s.tube(.26, .03, (1.95, .55, .12), "dark", "ffffff", sides=24); s.tube(.025, .54, (1.95, .27, .12), tint="22242a"); s.prop("tea_set_01", (1.95, .57, .12), .6, .45)
    [s.box((.08, 2.35, .34), (2.70, 1.2, z), "carpet", "8a5a50", bevel=.03) for z in (-2.0, 1.6)]; s.prop("fancy_picture_frame_01", (-2.78, 1.62, -1.25), PI / 2, 1.1); s.prop("fancy_picture_frame_01", (-2.78, 1.62, .75), PI / 2, 1.1); door(s, (-.6, 0, 2.3), PI, "6a4028"); s.area((0, 2.54, .4), (0, 0, .4), (1.2, 1.0), 26, "ffdcb0"); s.bulb((1.5, 1.6, 1.9), 14, "ffc890", .1)
    s.mark("you", (-1.05, 0, .75), -PI / 2, .53); s.mark("a", (-1.05, 0, -1.25), -PI / 2, .53); s.mark("b", (1.70, 0, .92), PI / 2 - .5, .43); s.mark("up.you", (1.9, 0, -.9), -PI / 2 + .3); s.mark("up.a", (.5, 0, -.2), -PI / 2 - .15); s.mark("up.b", (.35, 0, .9), -.5)
    s.live("spot", (.6, 2.4, 1.3), (-1.0, .8, .1), 1.9, "ffd8a4", 6, True, 82); s.live("omni", (2.5, 1.5, -.2), None, .9, "92aeff", 5); s.live("omni", (-2.3, 1.0, -.25), None, .7, "ffb870", 3)


def board(s):
    s.room(8.0, 5.4, 3.0, ("parquet", "ffffff"), {"n": ("plaster", "dfe2e8"), "e": ("panel", "ffffff"), "s": ("plaster", "dfe2e8"), "w": ("panel", "ffffff")}, holes={"n": [(.5, 7.5, .4, 2.7)]}); window(s, "view", (0, 1.55, -2.7), (7.0, 2.3), 0, "2a2d34", 150, "eaf0ff", 6)
    s.box((3.8, .06, 1.25), (0, .745, -.2), "dark", "ffffff", bevel=.015); [s.box((.7, .70, .12), (x, .36, -.2), "dark", "ffffff") for x in (-1.2, 1.2)]
    for x in (-1.2, 0, 1.2):
        for z, yaw in ((-1.15, PI), (.75, 0)): f = -math.cos(yaw); s.box((.56, .11, .54), (x, .43, z), "leather", "1e2026", bevel=.045); s.box((.54, .74, .10), (x, .86, z - f * .27), "leather", "1e2026", bevel=.045); s.tube(.03, .36, (x, .20, z), tint="aab0b8", sides=10); s.tube(.28, .03, (x, .03, z), tint="aab0b8", sides=5)
    s.box((.23, .012, .32), (0, .782, .12), tint="faf8f2"); s.box((.23, .012, .32), (.28, .782, .08), tint="faf8f2", yaw=.12); s.tube(.006, .15, (.10, .795, .14), tint="1a2a5a", sides=6, roll=PI / 2, yaw=.5); s.box((.26, .03, .36), (-.42, .79, -.45), "leather", "6a3a24", bevel=.008); [bottle(s, (x, .775, -.2)) for x in (-1.5, 1.5)]; [s.tube(.032, .10, (x, .825, z), tint="dfeaf2", sides=12) for x, z in ((-1.35, -.1), (1.35, -.3), (-.75, .15))]
    s.sheet("crest", (3.97, 1.75, -.3), (1.1, 1.1), -PI / 2); s.box((2.6, .5, .42), (3.72, .55, -.3), "dark", "ffffff", yaw=-PI / 2, bevel=.012); [cup(s, (3.72, .80, z), k) for z, k in ((-1.2, 1.3), (-.6, 1.6), (0, 1.45), (.6, 1.25))]; s.prop("potted_plant_01", (-3.4, 0, -1.9), 0, 1.15); s.prop("potted_plant_01", (3.4, 0, -2.0), 1.2, 1.1); s.sheet("poster", (-3.97, 1.7, 0), (1.5, 1.0), PI / 2, bright=False); s.box((.03, 1.08, 1.58), (-3.985, 1.7, 0), tint="101114"); door(s, (2.2, 0, 2.7), PI, "5a3a26")
    strips(s, [(-1.3, -.2), (1.3, -.2)], (1.8, .12), 2.9, 30, "fff3e2")
    s.mark("you", (0, 0, .70), 0, .49); s.mark("a", (0, 0, -1.10), PI, .49); s.mark("b", (1.2, 0, .70), .15, .49); s.mark("c", (-1.2, 0, -1.10), PI - .15, .49); s.mark("d", (1.2, 0, -1.10), PI + .15, .49); s.mark("up.you", (1.95, 0, 1.55), -PI / 2 + .3); s.mark("up.a", (1.05, 0, 1.75), PI / 2 + .1 + PI); s.mark("up.b", (2.9, 0, .9), .9); s.marks["up.a"][3] = round(-PI / 2 - .1, 3)
    s.live("spot", (-1.6, 2.8, -2.4), (.2, .9, .5), 2.6, "eef3ff", 8, True, 75); s.live("omni", (1.4, 2.5, 1.8), None, .7, "fff0dc", 6); s.live("omni", (-2.6, 2.2, .8), None, .45, "fff0dc", 6)


def hospital(s):
    s.room(4.6, 4.4, 2.6, ("laminate", "e6eaee"), {"n": ("plaster", "dfeaf0"), "e": ("plaster", "eef2f4"), "s": ("plaster", "eef2f4"), "w": ("plaster", "bcd6df")}, holes={"e": [(.9, 3.1, .9, 2.1)]}); window(s, "view", (2.3, 1.5, -.2), (2.2, 1.2), -PI / 2, power=70, tint="fff0d8")
    bed(s, (-.6, 0, -1.05), 0, "cfe3f2", "d9dde2", 1.02); s.box((.46, .72, .42), (.42, .36, -1.85), tint="f2f4f6", bevel=.015); s.tube(.04, .20, (.50, .82, -1.85), tint="bcd8e6", sides=14); [s.ball(.045, (.50 + .06 * math.cos(k * 2.1), 1.02 + .03 * (k % 2), -1.85 + .06 * math.sin(k * 2.1)), tint=c, sides=8) for k, c in enumerate(("e85a6a", "f2c53a", "e88ab0", "f4f4f4", "e85a6a"))]
    s.tube(.012, 1.75, (-1.45, .9, -1.6), tint="c3c8cf", sides=8); s.box((.12, .20, .03), (-1.45, 1.70, -1.58), tint="dfeef4"); screen(s, "monitor", (-1.9, 1.55, -2.10), (.42, .30), .35); s.box((1.6, .06, .05), (-.6, 1.32, -2.17), tint="f0f2f4"); s.sheet("drawing", (.75, 1.55, -2.19), (.40, .52), 0, bright=False); s.sheet("drawing2", (1.25, 1.50, -2.19), (.36, .46), 0, bright=False); s.sheet("drawing3", (-1.05, 1.80, -2.19), (.36, .46), 0, bright=False)
    s.prop("modern_arm_chair_01", (.95, 0, -.35), -PI / 2 - .35 + 0, .86); s.prop("modern_arm_chair_01", (1.1, 0, .75), -PI / 2 - .1, .86); s.prop("wheelchair_01", (-1.6, 0, 1.4), 2.3, .85); s.prop("dirty_football", (.2, 0, .55)); door(s, (-.6, 0, 2.2), PI, "9ac0cc"); strips(s, [(-.2, .3)], (1.2, .6), 2.56, 46, "f6faff")
    s.mark("a", (-.6, .02, -1.30), PI, .56); s.mark("you", (.90, 0, -.38), PI / 2 - .35 + .0, .43); s.mark("b", (1.05, 0, .72), PI / 2 - .1, .43); s.mark("up.you", (.55, 0, .35), .45); s.mark("up.b", (-.9, 0, .75), -.25); s.mark("up.a", (-.2, 0, .9), PI + .3 + PI * 0)
    s.live("spot", (1.9, 2.4, .6), (-.4, .8, -1.0), 2.3, "fff6e8", 6, True, 80); s.live("omni", (2.0, 1.6, -.6), None, .8, "fff0d8", 5); s.live("omni", (-1.6, 2.2, 1.0), None, .5, "dfeaff", 5)


def restaurant(s):
    s.level = .54; s.room(7.0, 6.0, 3.0, ("oak", "a89080"), {"n": ("brick", "c9b0a0"), "e": ("plaster", "4a2f2c"), "s": ("plaster", "4a2f2c"), "w": ("panel", "ffffff")}, ("plain", "2a2320"), holes={"n": [(.9, 6.1, .6, 2.4)]}, skirting="2a1a12"); window(s, "view", (0, 1.5, -3.0), (5.2, 1.8), 0, "2a1a12", 40, "ffcf98", 4)
    def lay(x, z, seats):
        s.tube(.52, .035, (x, .745, z), "carpet", "f6f2ea", sides=30); s.tube(.525, .16, (x, .665, z), "carpet", "f6f2ea", sides=30, caps=False); s.tube(.04, .6, (x, .32, z), tint="22201e"); s.tube(.25, .03, (x, .015, z), tint="22201e", sides=18); s.tube(.022, .09, (x, .81, z), tint="f4ead0", sides=10); s.ball(.012, (x, .87, z), tint="ffd080", glow=9, sides=6); s.bulb((x, .92, z), 5, "ffb060", .03); s.prop("wine_bottles_01", (x + .14, .765, z - .12), .5, .5) if False else s.tube(.035, .22, (x + .15, .87, z - .10), tint="1f3a24", sides=12)
        for k in range(4): a = k * PI / 2 + .1; s.tube(.12, .012, (x + math.cos(a) * .33, .77, z + math.sin(a) * .33), tint="fbfbf8", sides=20); s.tube(.026, .10, (x + math.cos(a + .55) * .30, .81, z + math.sin(a + .55) * .30), tint="dfeaf0", sides=10, top=.032)
        chairs(s, "dining_chair_02", [(x + dx, z + dz, yaw) for dx, dz, yaw in seats], .96)
    lay(0, -.3, [(0, .80, 0), (0, -.80, PI), (-.80, 0, -PI / 2), (.80, 0, PI / 2)]); lay(-2.4, -1.7, [(0, .75, 0), (0, -.75, PI)]); lay(2.4, -1.8, [(0, .75, 0), (0, -.75, PI)]); lay(2.3, 1.5, [(-.75, 0, -PI / 2), (.75, 0, PI / 2)])
    s.box((.6, 1.05, 2.6), (-3.1, .52, 1.4), "dark", "ffffff"); s.box((.7, .05, 2.7), (-3.1, 1.07, 1.4), tint="d9d4ca", bevel=.01); [s.box((.02, .30, 2.4), (-3.45, 1.5 + k * .42, 1.4), "dark", "ffffff") for k in range(2)]; [s.tube(.035, .26, (-3.38, 1.50 + (k // 8) * .42, .4 + (k % 8) * .27), tint=("2a4a2c", "6a2a2a", "c9a24a", "2a2a3a")[k % 4], sides=10) for k in range(16)]
    for x, z in ((0, -.3), (-2.4, -1.7), (2.4, -1.8), (2.3, 1.5)): s.tube(.17, .15, (x, 1.98, z), tint="c98a4a", top=.06, sides=20); s.tube(.15, .01, (x, 1.905, z), tint="ffd9a0", glow=8, sides=18); s.tube(.004, 1.0, (x, 2.5, z), tint="111111", sides=5); s.spot((x, 1.88, z), (x, 0, z), 40, "ffc890", 110, .1)
    s.prop("potted_plant_01", (3.1, 0, -2.6), 0, 1.2); s.prop("fancy_picture_frame_01", (3.48, 1.7, .2), -PI / 2, 1.6); s.area((0, 2.9, 1.5), (0, 0, 1), (3, 1.5), 16, "ffd9b0")
    s.mark("you", (0, 0, .45), 0, .47); s.mark("a", (0, 0, -1.05), PI, .47); s.mark("b", (-.76, 0, -.3), -PI / 2, .47); s.mark("c", (.76, 0, -.3), PI / 2, .47); s.mark("x", (.95, 0, 1.0), .6); s.mark("d", (-2.4, 0, -.99), 0, .47); s.mark("e", (-2.4, 0, -2.40), PI, .47); s.mark("up.you", (.8, 0, 1.5), -.7); s.mark("up.a", (.1, 0, 2.2), PI - .7 + 0)
    s.live("spot", (0, 2.6, .2), (0, .8, -.4), 2.0, "ffcf98", 5, True, 80); s.live("omni", (0, 1.05, -.3), None, .7, "ffb060", 2.4); s.live("omni", (1.8, 2.0, 1.8), None, .6, "ffcf9a", 6); s.live("omni", (-1.8, 1.9, -2.6), None, .6, "ffcf98", 5)


def shoot(s):
    s.level = .85; s.room(9, 8, 4.2, ("plain", "e9eaee"), {"n": ("plain", "eceef2"), "e": ("concrete", "8a8f9a"), "s": ("concrete", "6a6f7a"), "w": ("concrete", "8a8f9a")}, ("plain", "3a3d45"), skirting=None)
    for k in range(8): a0, a1 = PI / 2 * k / 8, PI / 2 * (k + 1) / 8; r = 1.3; p = lambda a: (-2.7 - r * math.sin(a), r - r * math.cos(a)); (z0, y0), (z1, y1) = p(a0), p(a1); s.quad([(-4.5, y0, z0), (4.5, y0, z0), (4.5, y1, z1), (-4.5, y1, z1)], tint="eceef2")
    s.quad([(-1.5, .002, 1.2), (1.5, .002, 1.2), (1.5, .002, -2.6), (-1.5, .002, -2.6)], club=1)
    for x, z in ((-2.7, .6), (2.7, .9)): m = math.atan2(-x, -(z + .8)); s.tube(.02, 1.9, (x, .95, z), tint="22242a", sides=8); s.box((1.05, 1.05, .22), (x, 2.1, z), tint="17181c", yaw=m + PI, pitch=.25); d = turn(m + PI, .25) @ np.array([0, 0, .13]); s.box((1.0, 1.0, .02), (x + d[0], 2.1 + d[1], z + d[2]), tint="fffaf0", yaw=m + PI, pitch=.25, glow=8); s.area((x + d[0] * 1.4, 2.1 + d[1] * 1.4, z + d[2] * 1.4), (0, 1.1, -.8), (1, 1), 170, "fff8ee")
    s.tube(.32, .90, (1.5, .45, -.9), tint="f4f5f7", sides=32); s.tube(.33, .03, (1.5, .905, -.9), club=1, sides=32); [s.box((.10, .085, .28), (1.5 + d * .08, .965, -.9), tint="d8ff3a", yaw=.5, bevel=.03) for d in (-1, 1)]; s.prop("vintage_video_camera", (.4, 1.5, 2.6), PI + .1, 3.0); s.tube(.03, 1.45, (.4, .72, 2.6), tint="17181c", sides=8); table(s, (1.6, .75, .6), (-3.6, 0, -1.2), WOOD, yaw=PI / 2); [s.box((.33, .12, .22), (-3.6, .81 + (k % 2) * .125, -1.7 + (k // 2) * .30), tint=("ef5a3c", "ffffff", "22252c", "2f6fd0", "ef5a3c", "d8ff3a")[k], bevel=.008) for k in range(6)]; s.prop("modern_arm_chair_01", (-3.0, 0, 1.8), PI / 2 + .6, .9); s.prop("boombox", (-3.6, .75, -.7), PI / 2, .8); s.area((0, 4.1, -1), (0, 0, -1), (4, 2), 110, "f4f7ff")
    s.mark("you", (0, 0, -1.0), PI); s.mark("a", (-1.5, 0, 1.2), -.65); s.mark("b", (1.4, 0, 1.7), .55); s.mark("up.you", (-.5, 0, 1.0), -PI / 2 + .3); s.mark("up.a", (-1.45, 0, .85), PI / 2 + .1 + PI); s.marks["up.a"][3] = round(-PI / 2 - .2 + PI, 3); s.mark("up.b", (.45, 0, 1.9), .7)
    s.live("spot", (-2.4, 3.2, 1.6), (0, 1.0, -1.0), 3.4, "fff8ee", 8, True, 60); s.live("omni", (2.5, 2.2, 1.0), None, 1.0, "eef3ff", 7); s.live("omni", (0, 2.6, -2.6), None, .7, "ffffff", 5)


def kitroom(s):
    s.room(5.2, 4.6, 2.7, ("screed", "b9bcc2"), {"n": ("white_brick", "ffffff"), "e": ("white_brick", "ffffff"), "s": ("white_brick", "ffffff"), "w": ("white_brick", "ffffff")}, ("concrete", "aeb2ba"), skirting=None)
    for k in range(4): s.box((3.3, .035, .50), (-.7, .35 + k * .55, -2.03), *WOOD); [s.box((.40, .10 + .05 * ((k + j) % 3), .34), (-2.05 + j * .45, .43 + k * .55 + .025 * ((k + j) % 3), -2.02), "carpet", "ffffff", bevel=.03, club=[1, 2, 0][(k * 2 + j) % 3]) for j in range(7) if (k + j) % 5]
    [s.box((.045, 2.3, .50), (x, 1.15, -2.03), *WOOD) for x in (-2.36, -.7, .97)]; [jersey(s, (2.45, 1.55, -1.5 + k * .20), -PI / 2 + .12 * (k % 2), 1 + (k == 4)) for k in range(6)]; s.tube(.014, 1.5, (2.45, 1.95, -1.0), tint="aab0b8", sides=8, pitch=PI / 2)
    for x in (1.35, 1.35): pass
    for z in (.45, 1.20): s.box((.64, .88, .66), (-2.25, .44, z), tint="f2f4f6", bevel=.02); s.tube(.21, .03, (-1.92, .46, z), tint="b9c0c9", sides=26, roll=PI / 2); s.tube(.17, .035, (-1.915, .46, z), tint="2a3442", sides=26, roll=PI / 2); s.box((.02, .10, .54), (-1.925, .80, z), tint="d9dde2")
    table(s, (1.7, .86, .8), (.25, 0, .25), WOOD); s.box((.46, .06, .38), (.0, .89, .22), "carpet", "ffffff", bevel=.02, club=1); s.sheet("shirt", (.62, .872, .25), (.62, .62), 0, -PI / 2); s.box((.14, .10, .24), (-.40, .91, .40), tint="d9dde2", bevel=.03); s.prop("cardboard_box_01", (1.9, 0, 1.6), .5); s.prop("cardboard_box_01", (1.95, .34, 1.55), .9, .85); s.prop("plastic_crate_01", (1.2, 0, 1.75), .2); s.prop("trashbag", (-2.2, 0, 1.95), 0, .8)
    for k in range(5): s.box((.10, .08, .28), (-.55 + k * .14, .04, 2.12), tint=("d8ff3a", "ffffff", "ef5a3c", "22252c", "2ad4ff")[k], bevel=.02)
    s.prop("wall_clock", (.6, 2.2, 2.29), PI); s.sheet("crest", (0, 1.9, 2.285), (.6, .6), PI); door(s, (-1.5, 0, 2.3), PI, "4a5a6a"); strips(s, [(-.8, -.6), (.6, .6)], (1.4, .14), 2.64, 40); s.prop("hanging_industrial_lamp", (.25, 1.42, .25), 0, .9); s.bulb((.25, 1.70, .25), 22, "ffdca8", .1)
    s.mark("a", (.25, 0, -.62), PI); s.mark("you", (.35, 0, 1.12), 0); s.mark("b", (1.45, 0, .3), PI / 2); s.mark("up.you", (-.75, 0, .9), -.8); s.mark("up.a", (-1.4, 0, .1), PI - .6 - .4)
    s.live("spot", (1.2, 2.5, 1.4), (.1, 1.0, -.4), 2.4, "fff4e4", 6, True, 80); s.live("omni", (-1.4, 2.3, .8), None, .7, "eef4ff", 5); s.live("omni", (.25, 1.6, .2), None, .6, "ffd9a0", 3)


def museum(s):
    s.level = .50; s.room(8.4, 6.4, 3.4, ("slabs", "6a6e78"), {"n": ("plaster", "2a2f3a"), "e": ("plaster", "2a2f3a"), "s": ("plaster", "2a2f3a"), "w": ("plain", "ffffff", 1)}, ("plain", "15171c"), skirting="15171c")
    for k, x in enumerate((-2.7, -.9, .9, 2.7)):
        s.box((1.1, .92, .6), (x, .46, -2.75), tint="17191f", bevel=.01); s.box((1.1, .02, .6), (x, .93, -2.75), tint="d9dde4"); s.box((1.1, .05, .6), (x, 2.42, -2.75), tint="17191f"); s.box((1.0, .015, .5), (x, 2.39, -2.75), tint="fff6e4", glow=6); [s.box((.02, 1.46, .02), (x + a * .54, 1.67, -2.75 + b * .29), tint="8d949e") for a in (-1, 1) for b in (-1, 1)]; cup(s, (x, .94, -2.75), (2.3, 2.8, 2.5, 2.1)[k], ("d9b45a", "e0b24a", "c9ccd4", "d9b45a")[k]); s.spot((x, 2.35, -2.70), (x, .9, -2.75), 60, "fff0d0", 70, .05)
    [s.box((.02, 1.25, .95), (4.18, 1.75, z), tint="101216") for z in (-1.6, 0, 1.6)]; [s.sheet(f"poster{'' if k == 0 else k + 1}", (4.165, 1.75, z), (.88, 1.18), -PI / 2, bright=False) for k, z in enumerate((-1.6, 0, 1.6))]; [s.spot((3.2, 3.3, z), (4.2, 1.6, z), 60, "fff0d8", 45) for z in (-1.6, 0, 1.6)]
    s.sheet("crest", (-4.17, 1.9, 0), (1.7, 1.7), PI / 2); s.spot((-2.6, 3.3, 0), (-4.2, 1.8, 0), 130, "ffffff", 50); s.box((1.8, .42, .5), (0, .21, .4), "leather", "2a2d35", bevel=.05); s.box((.9, 1.0, .9), (-2.2, .5, .9), tint="17191f", bevel=.01); s.prop("dirty_football", (-2.2, 1.0, .9), 0, 1.0); s.spot((-2.2, 3.3, .9), (-2.2, 1, .9), 60, "fff0d0", 30); [s.box((.28, .03, .10), (x, 3.36, z), tint="17191f") for x in (-2, 0, 2) for z in (-1, 1)]; s.area((0, 3.3, 1), (0, 0, 0), (3, 2), 30, "cfdcff")
    s.mark("you", (-.35, 0, -1.35), .12); s.mark("a", (.6, 0, -1.15), .35); s.mark("b", (1.7, 0, -.4), .8); s.mark("up.you", (-.35, 0, .40), 0, .43); s.mark("up.a", (.45, 0, .40), 0, .43); s.mark("x", (2.6, 0, 1.0), PI / 2)
    s.live("spot", (-1.2, 3.2, -.2), (.1, 1.2, -1.6), 2.6, "fff0dc", 6, True, 70); s.live("omni", (0, 1.8, -2.3), None, .8, "ffe6b8", 4); s.live("omni", (-2.6, 2.4, 1.6), None, .5, "a8c0ff", 7)


def classroom(s):
    s.room(7.6, 6.2, 3.0, ("laminate", "ffffff"), {"n": ("plaster", "e8e4d6"), "e": ("plaster", "f2eedf"), "s": ("plaster", "f2eedf"), "w": ("plaster", "cfe0d0")}, holes={"e": [(.6, 5.4, .95, 2.5)]}); window(s, "view", (3.8, 1.725, -.1), (4.8, 1.55), -PI / 2, power=140, tint="fff2dc", bars=5)
    s.box((3.6, 1.25, .04), (-.4, 1.65, -3.07), "plain", "1f4a3a"); s.sheet("board", (-.4, 1.65, -3.045), (3.5, 1.17), 0); [s.box((3.7, .05, .06), (-.4, y, -3.06), *WOOD) for y in (1.0, 2.3)]; [s.box((.05, 1.35, .06), (x, 1.65, -3.06), *WOOD) for x in (-2.25, 1.45)]; s.box((1.5, .74, .6), (-1.9, .37, -2.1), *WOOD, bevel=.01); s.prop("food_apple_01", (-1.5, .74, -2.1)); books(s, (-2.5, .74, -2.15), 7, 0, 8)
    for r in range(3):
        for c in range(4): x, z = -2.55 + c * 1.45, -.35 + r * 1.2; s.prop("SchoolDesk_01", (x, 0, z), PI, .82); s.prop("SchoolChair_01", (x, 0, z + .52), PI, .74)
    for k in range(9): s.box((.36, .27, .008), (-3.79 + .005, 1.35 + (k % 3) * .36, -1.6 + (k // 3) * .5), tint=("f2c53a", "e85a6a", "7ab8e0", "8ac48a", "f4f4f4", "e8a05a")[k % 6], yaw=PI / 2, roll=.05 * (k % 3 - 1))
    s.prop("wall_clock", (2.3, 2.4, -3.08), 0); s.prop("potted_plant_02", (3.3, 0, 2.5), 0, 1.0); door(s, (2.9, 0, -3.1), 0, "c98a4a"); s.ball(.16, (-1.35, .92, -2.2), tint="4a8ac0", sides=18); strips(s, [(-1.6, 0), (1.4, 0)], (1.8, .25), 2.95, 26)
    s.mark("you", (.5, 0, -2.0), PI); s.mark("a", (1.35, 0, -1.9), PI - .55 + .8); [s.mark(n, (-2.55 + c * 1.45, 0, .15 + r * 1.2), 0, .37) for n, c, r in (("b", 1, 0), ("c", 2, 0), ("d", 0, 0), ("e", 3, 0), ("f", 1, 1), ("g", 2, 1), ("h", 0, 1), ("i", 3, 1))]; s.mark("up.you", (-.2, 0, -1.6), PI)
    s.live("spot", (2.8, 2.7, -.6), (.2, 1.0, -1.8), 2.8, "fff2dc", 8, True, 80); s.live("omni", (3.0, 1.9, .6), None, .8, "fff2dc", 7); s.live("omni", (-2.0, 2.5, -1.0), None, .5, "eef3ff", 6)


def video(s):
    s.level = .44; s.room(6.4, 5.6, 2.8, ("carpet", "3a4250"), {k: ("plaster", "4a5264") for k in "nesw"}, ("plain", "2a2d36")); s.box((3.3, 1.92, .05), (0, 1.55, -2.74), tint="101216"); s.sheet("screen", (0, 1.55, -2.71), (3.2, 1.80), 0); s.area((0, 1.55, -2.6), (0, .8, 0), (3.1, 1.7), 90, "a8c0ff")
    for r in range(3):
        for c in range(5): x, z = -1.7 + c * .85, .15 + r * .95; s.box((.60, .12, .52), (x, .43, z), "leather", "2b303c", bevel=.045); s.box((.58, .70, .12), (x, .82, z + .27), "leather", "2b303c", pitch=.10, bevel=.05); [s.box((.06, .24, .46), (x + d * .34, .52, z), tint="17191f", bevel=.015) for d in (-1, 1)]; s.box((.5, .36, .4), (x, .19, z), tint="17191f")
    s.box((.6, 1.05, .45), (2.35, .52, -1.7), "dark", "6a7078", bevel=.01); s.prop("classic_laptop", (2.35, 1.05, -1.7), 2.6, .5); s.box((1.3, .9, .03), (-3.18, 1.6, -.6), tint="e9ebee", yaw=PI / 2); s.sheet("tactics", (-3.16, 1.6, -.6), (1.24, .84), PI / 2); s.sheet("crest", (3.18, 1.7, .6), (.8, .8), -PI / 2); s.spot((2.35, 2.7, -1.2), (2.3, 1.0, -1.7), 30, "ffe0b8", 50); s.bulb((-2.6, 2.4, 1.6), 8, "ffcf98", .1); door(s, (1.8, 0, 2.8), PI, "2f3642")
    s.mark("you", (0, 0, .10), 0, .49); s.mark("a", (.85, 0, .10), 0, .49); s.mark("b", (-.85, 0, .10), 0, .49); s.mark("c", (-.85, 0, 1.05), 0, .49); s.mark("d", (.85, 0, 1.05), 0, .49); s.mark("x", (1.95, 0, -1.55), PI + .55); s.mark("up.you", (-.4, 0, -1.2), -PI / 2 + .3); s.mark("up.a", (-1.35, 0, -1.35), PI / 2 + .15 + PI); s.marks["up.a"][3] = round(-PI / 2 - .2 + PI, 3)
    s.live("spot", (0, 1.9, -2.4), (0, .9, .4), 2.4, "a8c0ff", 7, True, 75); s.live("omni", (2.2, 2.3, -.9), None, .8, "ffd8a8", 4); s.live("omni", (-1.6, 2.2, 2.0), None, .4, "ffcf98", 6)


def lounge(s):
    """The players' lounge and canteen of the training centre."""
    s.room(8.0, 6.4, 3.0, ("oak", "ffffff"), {"n": ("plaster", "eef0f3"), "e": ("plaster", "eef0f3"), "s": ("plain", "ffffff", 1), "w": ("plaster", "eef0f3")}, holes={"n": [(.4, 7.6, .3, 2.7)]}); window(s, "view", (0, 1.5, -3.2), (7.2, 2.4), 0, "2a2d34", 190, "f2f6ff", 6)
    def place(x, z): s.box((1.5, .05, .8), (x, .735, z), "ply", "f0dcc0", bevel=.012); s.box((.12, .70, .5), (x, .36, z), tint="e9ebee"); chairs(s, "SchoolChair_01", [(x - .38, z + .62, 0), (x + .38, z + .62, 0), (x - .38, z - .62, PI), (x + .38, z - .62, PI)], .92); [s.tube(.12, .015, (x + dx, .77, z + dz), tint="fbfbf8", sides=20) for dx, dz in ((-.38, .2), (.38, .2), (-.38, -.2), (.38, -.2))]; [s.tube(.032, .10, (x + dx, .81, z + dz), tint="dfeaf0", sides=10) for dx, dz in ((-.15, .22), (.6, .22), (-.6, -.2), (.15, -.2))]
    place(-1.1, -.9); place(1.5, -.9); place(-1.1, 1.3); s.box((2.4, .30, .9), (2.4, .24, 2.35), "leather", "ffffff", bevel=.06, club=1); s.box((2.4, .5, .22), (2.4, .56, 2.75), "leather", "ffffff", bevel=.07, club=1); s.prop("modern_coffee_table_01", (2.4, 0, 1.3), PI / 2, .9); s.prop("gaming_console", (2.4, .36, 1.3), .4, .8); s.box((2.6, .9, .55), (-3.65, .45, 1.6), tint="f2f4f6", yaw=PI / 2, bevel=.01); s.box((2.64, .04, .6), (-3.65, .92, 1.6), "ply", "d9b080", yaw=PI / 2); [s.prop("food_apple_01", (-3.6 + .08 * (k % 2), .94 + .06 * (k // 4), 1.0 + .08 * k), 0, .95) for k in range(6)]; s.prop("carrot_cake", (-3.6, .94, 1.9), 0, 1.1); [s.prop("croissant", (-3.62, .945, 2.2 + k * .10), .4 * k) for k in range(4)]
    screen(s, "tv", (3.97, 1.75, .2), (1.4, .79), -PI / 2); s.sheet("crest", (0, 1.9, 3.18), (1.0, 1.0), PI); s.prop("potted_plant_01", (-3.4, 0, -2.6), 0, 1.15); s.prop("potted_plant_02", (3.5, 0, -2.6), 0, 1.0); strips(s, [(-1.1, .2), (1.5, .2)], (1.6, .18), 2.95, 26)
    s.mark("you", (-1.48, 0, -.32), 0, .43); s.mark("a", (-1.48, 0, -1.48), PI, .43); s.mark("b", (-.72, 0, -.32), 0, .43); s.mark("c", (-.72, 0, -1.48), PI, .43); s.mark("d", (1.88, 0, -.32), 0, .43); s.mark("e", (1.12, 0, -1.48), PI, .43); s.mark("x", (.2, 0, .2), .5); s.mark("up.you", (2.0, 0, 2.25), 0, .40); s.mark("up.a", (2.8, 0, 2.25), 0, .40); s.mark("up.b", (.9, 0, 1.6), -PI / 2 - .5)
    s.live("spot", (-.4, 2.8, -2.9), (-.9, .9, -.6), 2.8, "f4f7ff", 8, True, 80); s.live("omni", (1.6, 2.4, 1.6), None, .7, "fff0dc", 7); s.live("omni", (-2.6, 2.4, 1.0), None, .5, "fff0dc", 6)


def airport(s):
    s.room(11, 8, 4.2, ("slabs", "f4f6f9"), {"n": ("plain", "dfe3e9"), "e": ("plain", "dfe3e9"), "s": ("plain", "c9ced6"), "w": ("plain", "dfe3e9")}, ("plain", "f0f2f5"), holes={"w": [(.4, 7.6, .2, 3.8)], "n": [(3.9, 7.1, 0, 2.5)]}, skirting="aab0b8"); window(s, "view", (-5.5, 2.0, 0), (7.2, 3.6), PI / 2, "8d949e", 330, "eef4ff", 6); s.box((3.2, 2.5, .06), (0, 1.25, -4.05), tint="aebccb"); s.box((.04, 2.5, .10), (0, 1.25, -4.0), tint="6a727e")
    s.box((3.4, .55, .16), (0, 2.95, -3.88), tint="17202e"); s.sheet("sign", (0, 2.95, -3.795), (3.3, .48), 0); s.box((3.0, 1.3, .08), (3.6, 2.6, -3.90), tint="101318"); s.sheet("board", (3.6, 2.6, -3.855), (2.9, 1.2), 0)
    for x in (-1.75, 1.75):
        for z in (-3.0, -1.4, .2, 1.8): s.tube(.03, .95, (x, .47, z), tint="aab0b8", sides=10); s.tube(.15, .03, (x, .015, z), tint="6a727e", sides=16)
        for z in (-2.2, -.6, 1.0): s.box((.012, .06, 1.56), (x, .88, z), club=1)
    s.box((3.0, .08, .55), (3.9, .43, 1.2), "leather", "2a2d35", bevel=.03); s.box((3.0, .42, .08), (3.9, .70, 1.5), "leather", "2a2d35", bevel=.03); s.prop("vintage_suitcase", (.75, 0, -1.7), .3, .85); s.prop("potted_plant_01", (4.8, 0, -3.2), 0, 1.4); s.prop("potted_plant_01", (-4.6, 0, 3.0), 0, 1.4); [s.box((.25, .05, 7.4), (x, 4.17, 0), tint="ffffff", glow=6) for x in (-2.6, 0, 2.6)]; [s.area((x, 4.1, 0), (x, 0, 0), (.25, 7.4), 60, "f6f9ff") for x in (-2.6, 0, 2.6)]
    s.mark("you", (0, 0, -1.9), PI); s.mark("a", (-.85, 0, -2.3), PI + .15); s.mark("b", (.35, 0, .3), .1); s.mark("c", (2.5, 0, -.9), PI / 2 + .1); s.mark("d", (2.6, 0, .4), PI / 2 - .3); s.mark("e", (-2.5, 0, -.6), -PI / 2 - .1); s.mark("f", (-2.6, 0, .7), -PI / 2 + .3); s.mark("up.you", (3.3, 0, 1.12), PI, .47); s.mark("up.a", (4.1, 0, 1.12), PI, .47)
    s.live("spot", (-4.0, 3.6, .8), (0, 1.0, -1.6), 3.4, "f4f8ff", 10, True, 60); s.live("omni", (2.0, 3.2, 1.4), None, .8, "ffffff", 9); s.live("omni", (0, 3.0, -3.0), None, .6, "ffffff", 6)


SETS = {f.__name__: f for f in (dressing, office, kitchen, living, flat, tunnel, bus, gym, physio, barber, podcast, studio, press, hotel, board, hospital, restaurant, shoot, kitroom, museum, classroom, video, lounge, airport)}

LOOSE = ("dirty_football", "painted_wooden_bench", "covered_car", "street_lamp_01", "wooden_picnic_table", "outdoor_table_chair_set_01", "vintage_suitcase", "cardboard_box_01", "carrot_cake", "tea_set_01", "alarm_clock_01", "CoffeeCart_01", "Megaphone_01", "wheelchair_01", "plastic_crate_01", "boombox", "WetFloorSign_01", "metal_trash_can", "vintage_video_camera", "medical_box", "modern_arm_chair_01", "sofa_02")
# Outdoor places are panoramas of polyhaven.com (CC0): file, and how far the picture is turned.
PANORAMAS = {"pitch": "suburban_football_field", "arena": "orlando_stadium", "street": "cobblestone_street_night", "square": "hansaplatz", "roof": "hotel_rooftop_balcony", "quay": "venice_sunset", "beach": "durban_north_beach", "coast": "alkantstrand_breakwater", "plaza": "canary_wharf", "garden": "suburban_garden", "carpark": "rooftop_night", "night": "shanghai_bund"}


def panoramas(folder, wide=3072):
    from PIL import Image
    Image.MAX_IMAGE_PIXELS = None
    for name, file in PANORAMAS.items():
        x = Image.open(Path(folder) / f"{file}.jpg"); x.draft("RGB", (wide * 2, wide)); x = x.convert("RGB").resize((wide, wide // 2), Image.LANCZOS)  # nobody looks straight up or at their own feet
        x.crop((0, int(wide * .10), wide, int(wide * .39))).save(OUT / f"far_{name}.webp", quality=84, method=6)  # the game packs it once more, see tools/set_imports.py


if __name__ == "__main__":
    if sys.argv[1] == "--panoramas": panoramas(sys.argv[2]); sys.exit()
    args = [a for a in sys.argv[1:] if not a.startswith("--")]; models, pictures, names = args[0], args[1], args[2:]; quick = "--quick" in sys.argv; cache = OUT.parent.parent / ".godot/props.pickle"
    if "--threads" in sys.argv: builder.THREADS = int(sys.argv[sys.argv.index("--threads") + 1]); names = [n for n in names if n != str(builder.THREADS)]
    if "--store" in sys.argv:
        import cv2
        OUT.mkdir(exist_ok=True); tiles(pictures); store = Store(models, WISHES); cv2.imwrite(str(OUT / "props.webp"), store.sheet[:, :, ::-1], [cv2.IMWRITE_WEBP_QUALITY, 78]); print("sheet used", store.used, "of", Store.SIDE); store.folder = None; pickle.dump(store, open(cache, "wb"))
    store = pickle.load(open(cache, "rb"))
    if "--loose" in sys.argv: store.loose(LOOSE)
    for name in names:
        plan = SETS[name]; s = Set(name, store, samples=40 if quick else 96, side=512 if quick else 768); plan(s); s.bake()
