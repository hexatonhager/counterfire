import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hardpaint import C

OL = (18, 21, 24, 255)
FAT = (92, 99, 70, 255)
FAT_HI = (114, 122, 86, 255)
FAT_LO = (62, 68, 47, 255)
VEST = (180, 160, 126, 255)
VEST_HI = (208, 190, 156, 255)
VEST_LO = (134, 116, 89, 255)
POUCH = (116, 102, 77, 255)
POUCH_HI = (154, 137, 105, 255)
HELM = (106, 113, 78, 255)
HELM_HI = (142, 150, 106, 255)
HELM_LO = (58, 63, 43, 255)
BOOT = (36, 38, 32, 255)
BOOT_HI = (54, 57, 48, 255)
GUN = (34, 38, 43, 255)
GUN_HI = (70, 77, 85, 255)
ACCENT = (143, 174, 90, 255)
SHADOW = (10, 12, 10, 70)


def stand(leader=False, team=False):
    c = C(256, 256)
    legs_l = c.m_capsule(118, 196, 113, 214, 11)
    legs_r = c.m_capsule(138, 196, 143, 214, 11)
    legs = legs_l | legs_r
    boots = c.m_ellipse(112, 223, 13, 10) | c.m_ellipse(144, 223, 13, 10)
    torso = c.m_poly([(99, 149), (157, 149), (154, 195), (138, 204), (118, 204), (102, 195)])
    arms = c.m_capsule(104, 152, 116, 141, 7) | c.m_capsule(152, 152, 141, 143, 7)
    rifle = (c.m_rect(131, 70, 138, 148) | c.m_rect(129, 94, 140, 126) |
             c.m_rect(127, 62, 142, 72))
    helmet = c.m_ellipse(127, 127, 25, 21)

    body = legs | boots | torso | arms | rifle | helmet
    c.shadow(body - rifle, 8, 10, SHADOW)

    # legs
    c.part(legs, FAT, FAT_HI, FAT_LO)
    c.fill(c.m_rect(125, 196, 131, 216) - boots, FAT_LO)
    c.part(boots, BOOT, BOOT_HI, None)
    c.fill(c.crescent(112, 222, 13, 9, 4, 5) & boots, BOOT_HI)
    # torso plate
    c.part(torso, VEST, None, None)
    c.fill(c.crescent(128, 176, 29, 27, 10, 12) & torso, VEST_HI)
    c.fill(c.crescent(128, 176, 29, 27, -9, -11) & torso, VEST_LO)
    c.fill(c.m_rect(100, 189, 156, 196) & torso, POUCH)
    c.fill(c.m_rect(107, 160, 122, 184) & torso, POUCH)
    c.fill(c.m_rect(134, 160, 149, 184) & torso, POUCH)
    c.fill(c.m_rect(107, 160, 122, 164) & torso, POUCH_HI)
    c.fill(c.m_rect(134, 160, 149, 164) & torso, POUCH_HI)
    c.fill(c.m_rect(125, 158, 129, 190) & torso, VEST_LO)
    # helmet shadow on the chest
    c.fill(c.m_ellipse(127, 151, 23, 7) & torso, POUCH)
    # arms
    c.part(arms, FAT, None, FAT_LO)
    c.fill(c.crescent(110, 147, 9, 9, -3, -4) & arms, FAT_HI)
    # rifle
    c.part(rifle, GUN, None, None)
    c.fill(c.m_rect(129, 70, 132, 148) & rifle, GUN_HI)
    c.fill(c.m_rect(127, 62, 142, 67), (24, 27, 30, 255))
    # helmet
    c.fill(helmet, HELM)
    ring = helmet - c.m_ellipse(127, 127, 21, 17)
    c.fill(ring, HELM_LO)
    c.fill(c.crescent(125, 124, 23, 19, 12, 13) & helmet, HELM_HI)
    c.fill(c.crescent(127, 118, 25, 21, 0, 9) & helmet, HELM_LO)
    # front brim (facing north = up)
    c.fill(c.m_ellipse(127, 110, 22, 7) & helmet - c.m_ellipse(127, 112, 17, 6), (72, 78, 54, 255))
    c.fill(c.m_rect(124, 108, 131, 115) & helmet, HELM_HI)
    if team:
        c.fill(c.m_ellipse(127, 112, 25, 10) & helmet, (96, 102, 68, 255))
        c.fill(c.m_rect(101, 126, 153, 131) & helmet, (54, 58, 40, 255))
    if leader:
        c.fill(c.m_rect(125, 100, 130, 112), (44, 47, 36, 255))
        c.fill(c.m_rect(140, 118, 144, 128) & helmet, (44, 47, 36, 255))
    c.fill(c.m_rect(100, 151, 109, 162) & torso, ACCENT)
    c.outline(2, OL)
    return c




def prone():
    c = C(256, 256)
    legs = c.m_capsule(114, 196, 112, 236, 8) | c.m_capsule(132, 196, 134, 236, 8)
    boots = c.m_ellipse(111, 242, 10, 7) | c.m_ellipse(135, 242, 10, 7)
    torso = c.m_poly([(106, 124), (138, 124), (137, 200), (107, 200)])
    shoulders = c.m_ellipse(122, 130, 22, 13)
    arm = c.m_capsule(107, 136, 138, 146, 7) | c.m_capsule(138, 146, 143, 128, 6)
    hands = c.m_ellipse(142, 126, 8, 7)
    rifle = c.m_rect(145, 70, 152, 172) | c.m_rect(143, 96, 154, 136) | c.m_rect(141, 62, 156, 72)
    helmet = c.m_ellipse(121, 104, 20, 17)

    body = legs | boots | torso | shoulders | arm | hands | rifle | helmet
    c.shadow(body - rifle, 8, 9, SHADOW)

    diff = FAT_LO

    def rim(mask, base, hi, lo, w=7):
        xs = [p[0] for p in mask]
        x0, x1 = min(xs), max(xs)
        c.fill(mask, base)
        c.fill(mask & c.m_rect(x0, 0, x0 + w, 256), hi)
        c.fill(mask & c.m_rect(x1 - w, 0, x1 + 1, 256), lo)

    rim(legs, FAT, FAT_HI, FAT_LO, 5)
    c.fill(c.m_rect(126, 196, 130, 237) - boots, FAT_LO)
    rim(boots, BOOT, BOOT_HI, (28, 30, 26, 255), 4)
    rim(torso, VEST, VEST_HI, VEST_LO, 8)
    c.fill(c.m_rect(108, 190, 136, 198) & torso, POUCH)
    c.fill(c.m_rect(110, 156, 122, 178) & torso, POUCH)
    c.fill(c.m_rect(110, 156, 122, 160) & torso, POUCH_HI)
    rim(shoulders, FAT, FAT_HI, FAT_LO, 6)
    c.fill(c.m_ellipse(121, 126, 19, 6) & (torso | shoulders), POUCH)
    rim(arm, FAT, FAT_HI, FAT_LO, 4)
    rim(hands, (46, 48, 40, 255), (62, 65, 54, 255), (34, 35, 28, 255), 3)
    rim(rifle, GUN, GUN_HI, (24, 27, 30, 255), 3)
    c.fill(c.m_rect(141, 62, 156, 67), (22, 25, 28, 255))
    rim(helmet, HELM, HELM_HI, HELM_LO, 7)
    c.fill(c.m_ellipse(121, 88, 17, 6) & helmet - c.m_ellipse(121, 90, 12, 5), (70, 76, 52, 255))
    c.outline(2, OL)
    return c
