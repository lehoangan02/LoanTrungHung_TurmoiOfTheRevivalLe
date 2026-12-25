# Sun and moon for the battle dates, from Meeus' low-precision formulas (good to a few minutes for the sun,
# ten to twenty minutes for the moon). Times are local solar (longitude/15) and UTC+7.
import math
R = math.radians; D = math.degrees
def jd(y, m, d, h=0.0):
    if m <= 2: y -= 1; m += 12
    a = y // 100; b = 2 - a + a // 4
    return int(365.25 * (y + 4716)) + int(30.6001 * (m + 1)) + d + b - 1524.5 + h / 24
def deltaT_days(y):  # rough: about 2 min in 1592, about 16 s in the 1780s
    return (120 if y < 1650 else 16) / 86400
def sun(j):
    n = j - 2451545.0
    L = (280.460 + 0.9856474 * n) % 360; g = R((357.528 + 0.9856003 * n) % 360)
    lam = L + 1.915 * math.sin(g) + 0.020 * math.sin(2 * g)
    eps = R(23.439 - 0.0000004 * n); lam = R(lam)
    return D(lam) % 360, math.atan2(math.cos(eps) * math.sin(lam), math.cos(lam)), math.asin(math.sin(eps) * math.sin(lam))
def moon(j):
    T = (j - 2451545.0) / 36525
    Lp = 218.3164477 + 481267.88123421 * T; d = 297.8501921 + 445267.1114034 * T
    M = 357.5291092 + 35999.0502909 * T; Mp = 134.9633964 + 477198.8675055 * T; F = 93.2720950 + 483202.0175233 * T
    d, M, Mp, F = map(R, (d % 360, M % 360, Mp % 360, F % 360))
    lon = Lp + (6288774 * math.sin(Mp) + 1274027 * math.sin(2*d - Mp) + 658314 * math.sin(2*d) + 213618 * math.sin(2*Mp)
        - 185116 * math.sin(M) - 114332 * math.sin(2*F) + 58793 * math.sin(2*d - 2*Mp) + 57066 * math.sin(2*d - M - Mp)
        + 53322 * math.sin(2*d + Mp) + 45758 * math.sin(2*d - M) - 40923 * math.sin(M - Mp) - 34720 * math.sin(d) - 30383 * math.sin(M + Mp)) / 1e6
    lat = (5128122 * math.sin(F) + 280602 * math.sin(Mp + F) + 277693 * math.sin(Mp - F) + 173237 * math.sin(2*d - F)) / 1e6
    eps = R(23.4393 - 0.013 * T); l, b = R(lon % 360), R(lat)
    ra = math.atan2(math.sin(l) * math.cos(eps) - math.tan(b) * math.sin(eps), math.cos(l))
    dec = math.asin(math.sin(b) * math.cos(eps) + math.cos(b) * math.sin(eps) * math.sin(l))
    return lon % 360, ra, dec
def alt(j, ra, dec, lat, lon):
    gmst = (280.46061837 + 360.98564736629 * (j - 2451545.0)) % 360
    H = R(gmst + lon) - ra
    return D(math.asin(math.sin(R(lat)) * math.sin(dec) + math.cos(R(lat)) * math.cos(dec) * math.cos(H)))
def events(name, y, m, d, lat, lon):
    base = jd(y, m, d, -7.0)  # local midnight, UTC+7
    dt = deltaT_days(y); out = {}
    prev_s = prev_m = None
    for i in range(0, 24 * 60 + 1):
        j = base + i / 1440
        _, r, dc = sun(j + dt); s = alt(j, r, dc, lat, lon)
        _, r, dc = moon(j + dt); mo = alt(j, r, dc, lat, lon)
        if prev_s is not None:
            for lim, a, b in ((-0.833, "sunrise", "sunset"), (-6, "first light (civil dawn)", "civil dusk"), (-12, "nautical dawn", "nautical dusk")):
                if prev_s < lim <= s: out.setdefault(a, i)
                if prev_s >= lim > s: out.setdefault(b, i)
            if prev_m < 0.125 <= mo: out.setdefault("moonrise", i)
            if prev_m >= 0.125 > mo: out.setdefault("moonset", i)
        prev_s, prev_m = s, mo
    j0 = base + 0.25 + dt
    el = (moon(j0)[0] - sun(j0)[0]) % 360
    ill = (1 - math.cos(R(el))) / 2
    print(f"\n{name}: {y}-{m:02d}-{d:02d} (Gregorian), moon age about {el/360*29.53:.1f} days, {ill*100:.0f}% lit at 6:00")
    solar = lon / 15 - 7
    for k in ("nautical dawn", "first light (civil dawn)", "sunrise", "sunset", "civil dusk", "nautical dusk", "moonrise", "moonset"):
        if k in out:
            t = out[k]; ls = (t + solar * 60) % 1440
            print(f"  {k:26s} {t//60:02d}:{t%60:02d} UTC+7   {int(ls)//60:02d}:{int(ls)%60:02d} local mean solar")
def newmoons(y1, y2):
    j = jd(y1, 12, 1); end = jd(y2, 4, 1); prev = None
    while j < end:
        e = (moon(j + deltaT_days(y2))[0] - sun(j + deltaT_days(y2))[0]) % 360
        if prev is not None and prev > 300 and e < 60:
            z = j + 7/24 + 0.5; Z = int(z); a = Z
            al = int((Z - 1867216.25) / 36524.25); a = Z + 1 + al - al // 4
            b = a + 1524; c = int((b - 122.1) / 365.25); dd = int(365.25 * c); ee = int((b - dd) / 30.6001)
            day = b - dd - int(30.6001 * ee); mo = ee - 1 if ee < 14 else ee - 13; yr = c - 4716 if mo > 2 else c - 4715
            hh = ((z - Z) * 24)
            print(f"  new moon about {yr}-{mo:02d}-{day:02d} {hh:04.1f}h UTC+7, sun longitude {sun(j)[0]:.1f}")
        prev = e; j += 1/48
print("New moons, to check the lunar dates (Tet is the 2nd new moon after the winter solstice, sun near 300-330 deg)")
for a, b in ((1591, 1592), (1784, 1785), (1788, 1789)): print(f"{a}-{b}"); newmoons(a, b)
HN = (20.99, 105.85); NH = (20.92, 105.85); RG = (10.34, 106.27)
events("Phan Thuong, 27th of the 12th month", 1592, 2, 10, 21.08, 105.62)
events("Thang Long, 6th of the 1st month", 1592, 2, 18, *HN)
events("Rach Gam - Xoai Mut, evening before", 1785, 1, 19, *RG)
events("Rach Gam - Xoai Mut, dawn attack", 1785, 1, 20, *RG)
events("Ha Hoi, 3rd of the 1st month", 1789, 1, 28, 20.87, 105.87)
events("Khuong Thuong night, 4th", 1789, 1, 29, *HN)
events("Ngoc Hoi dawn, 5th", 1789, 1, 30, *NH)
