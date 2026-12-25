from puppet import *

# letters that art.py gets later: the shirt's dark side and the feet, both from Soldier-24-sprite-sheet.png
art.RGB.setdefault("F", (0x76, 0x3e, 0x2f))
art.RGB.setdefault("Q", (0xa9, 0x8a, 0x6e))

W, H, G = 32, 40, 38   # cell and the row of the soles' outline

HAT = [
"........KKK......",
".......KRRRK.....",
"......KKKKKKK....",
"....KKEEEENNNK...",
"..KKEEEENNNNNNK..",
".KEEEEEEEENNNNNK.",
"KEEEEENNNNNNNNNNK",
".KKKKKKKKKKKKKKK.",
"....KKKSSSKKSK...",
"....KKKSSSSSSK...",
"....KKSSSSSSSK...",
"......KSSSSSSK...",
".......KKKKKK....",
]
TORSO = [
"..KKPRRRRPK.",
".KRRPPRRPPRK",
".KRRRPPPPRRK",
".KRRRRPPRRRK",
".KFRRPPPPRRK",
".KFRPPRRPPRK",
".KFRPRRRRPRK",
".KFFRRRRRRRK",
".KKKKKKKKKKK",
".KBBBBBBBBBK",
"..KKKKKKKKK.",
]

FEET = {  # filled pixels measured from the ankle; +x is forward, +y is down
    "flat":  [(0, 1), (1, 1), (0, 2), (1, 2), (2, 2), (3, 2), (4, 2)],
    "heel":  [(0, 1), (1, 1), (0, 2), (1, 2), (2, 1), (2, 2), (3, 1), (4, 0), (3, 0)],
    "toe":   [(0, 0), (0, 1), (1, 1), (1, 2), (2, 2), (3, 2), (2, 1)],
    "back":  [(0, 0), (-1, 0), (-1, 1), (0, 1), (0, 2), (1, 2), (-1, 2)],
    "lift":  [(0, 1), (1, 1), (0, 2), (1, 2), (2, 2), (3, 2)],
    "up":    [(0, 1), (1, 1), (1, 2), (2, 1), (2, 2), (3, 1), (3, 0), (4, 0)],
}


def leg(c, hip, ankle, foot, cloth, dark, skin, bend=1, a=5.6, b=5.6, w=(4, 3)):
    knee = ik(hip, ankle, a, b, bend)
    c.part({(r(ankle[0]) + x, r(ankle[1]) + y): skin for x, y in FEET[foot]})
    c.part(limb([hip, knee, ankle], w, cloth, dark))


def arm(c, shoulder, elbow, hand, cloth, dark, skin="S", w=3):
    mid = ((elbow[0] + hand[0]) / 2, (elbow[1] + hand[1]) / 2)
    c.part(limb([mid, hand], (2,), skin))
    c.part(limb([shoulder, elbow, mid], (w, w), cloth, dark))


# one leg over the 8 frames: ankle x from the hips, height above the ground, foot
WALK = [(6, 0, "heel"), (3, 0, "flat"), (0, 0, "flat"), (-3, 0, "flat"), (-6, 1, "toe"), (-5, 4, "back"), (0, 3, "lift"), (5, 2, "up")]
BOB = [1, 2, 1, 0]
# near arm: elbow and hand from the shoulder, at the same moment (opposite to the near leg)
ARM = [((-3, 4), (-5, 8)), ((-3, 4), (-4, 8)), ((-1, 5), (-1, 9)), ((0, 5), (2, 9)), ((1, 5), (5, 7)), ((1, 5), (5, 8)), ((0, 5), (2, 9)), ((-1, 5), (-1, 9))]


def walk(head, torso, legs, arms, extra=None):
    out = []
    for i in range(8):
        c = Canvas(W, H)
        dy = BOB[i % 4]
        cx = 15
        near, far = WALK[i], WALK[(i + 4) % 8]
        anear, afar = ARM[i], ARM[(i + 4) % 8]
        if extra:
            extra(c, i, dy, "behind")
        sh = (cx + 3, 17 + dy)
        arm(c, sh, (sh[0] + afar[0][0], sh[1] + afar[0][1]), (sh[0] + afar[1][0], sh[1] + afar[1][1]), *arms["far"])
        leg(c, (cx + 1, 25 + dy), (cx + 1 + far[0], G - 3 - far[1]), far[2], *legs["far"])
        leg(c, (cx - 1, 25 + dy), (cx - 1 + near[0], G - 3 - near[1]), near[2], *legs["near"])
        c.stamp(torso, cx - 6, 13 + dy)
        c.stamp(head, cx - 9, 1 + dy)
        if extra:
            extra(c, i, dy, "front")
        sh = (cx - 3, 17 + dy)
        arm(c, sh, (sh[0] + anear[0][0], sh[1] + anear[0][1]), (sh[0] + anear[1][0], sh[1] + anear[1][1]), *arms["near"])
        out.append(c.rows())
    return out


TAYSON_LEGS = {"near": ("L", "G", "Q"), "far": ("G", "T", "N")}
TAYSON_ARMS = {"near": ("R", "F", "S"), "far": ("F", "F", "O")}

if __name__ == "__main__":
    f = walk(HAT, TORSO, TAYSON_LEGS, TAYSON_ARMS)
    print(sheet(f, OUT + "ts_walk.png", 7, G))
    world(f, OUT + "ts_world.png", 3, 5)
