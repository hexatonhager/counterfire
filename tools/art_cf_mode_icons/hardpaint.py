"""Tiny sharp painter: hard-edged shapes, true alpha, PNG out. No PIL needed."""
import zlib, struct


def _chunk(t, d):
    return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)


def write_png(path, w, h, rows):
    raw = b"".join(b"\x00" + bytes(r) for r in rows)
    png = b"\x89PNG\r\n\x1a\n"
    png += _chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
    png += _chunk(b"IDAT", zlib.compress(raw, 9))
    png += _chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


class C:
    def __init__(self, w, h, bg=None):
        self.w, self.h = w, h
        self.px = [[None] * w for _ in range(h)]
        if bg:
            for y in range(h):
                for x in range(w):
                    self.px[y][x] = bg

    # ---- geometry masks (sets of (x,y)) ----
    def m_ellipse(self, cx, cy, rx, ry):
        out = set()
        if rx <= 0 or ry <= 0:
            return out
        y0, y1 = int(cy - ry), int(cy + ry)
        for y in range(y0, y1 + 1):
            dy = (y + 0.5 - cy) / ry
            if abs(dy) > 1:
                continue
            k = 1 - dy * dy
            if k <= 0:
                continue
            dx = rx * (k ** 0.5)
            for x in range(int(cx - dx), int(cx + dx) + 1):
                if ((x + 0.5 - cx) / rx) ** 2 + dy * dy <= 1.0:
                    out.add((x, y))
        return out

    def m_rect(self, x0, y0, x1, y1):
        out = set()
        for y in range(int(y0), int(y1)):
            for x in range(int(x0), int(x1)):
                out.add((x, y))
        return out

    def m_rrect(self, x0, y0, x1, y1, r):
        out = self.m_rect(x0 + r, y0, x1 - r, y1)
        out |= self.m_rect(x0, y0 + r, x1, y1 - r)
        out |= self.m_ellipse(x0 + r, y0 + r, r, r)
        out |= self.m_ellipse(x1 - r, y0 + r, r, r)
        out |= self.m_ellipse(x0 + r, y1 - r, r, r)
        out |= self.m_ellipse(x1 - r, y1 - r, r, r)
        return out

    def m_capsule(self, x0, y0, x1, y1, r):
        out = set()
        dx, dy = x1 - x0, y1 - y0
        L = (dx * dx + dy * dy) ** 0.5 or 1.0
        ux, uy = dx / L, dy / L
        steps = int(L * 2) + 1
        for i in range(steps + 1):
            t = i / steps
            out |= self.m_ellipse(x0 + dx * t, y0 + dy * t, r, r)
        return out

    def m_poly(self, pts):
        out = set()
        ys = [p[1] for p in pts]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            yc = y + 0.5
            xs = []
            n = len(pts)
            for i in range(n):
                x0, y0 = pts[i]
                x1, y1 = pts[(i + 1) % n]
                if (y0 <= yc < y1) or (y1 <= yc < y0):
                    xs.append(x0 + (yc - y0) * (x1 - x0) / (y1 - y0))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(xs[i] + 0.5), int(xs[i + 1] + 0.5)):
                    out.add((x, y))
        return out

    # ---- painting ----
    def fill(self, mask, col):
        for (x, y) in mask:
            if 0 <= x < self.w and 0 <= y < self.h:
                self.px[y][x] = col

    def fill_px(self, pts, col):
        for (x, y) in pts:
            if 0 <= x < self.w and 0 <= y < self.h:
                self.px[y][x] = col

    def shift(self, mask, dx, dy):
        return {(x + dx, y + dy) for (x, y) in mask}

    def part(self, mask, base, hi=None, lo=None, hx=-0.16, hy=-0.24, lx=0.14, ly=0.22):
        """Three-tone fill inside one mask."""
        self.fill(mask, base)
        if hi:
            self.fill(mask & self.offset_ell(mask, hx, hy, 0.86, 0.78), hi)
        if lo:
            self.fill(mask & self.offset_ell(mask, lx, ly, 0.80, 0.72), lo)

    def offset_ell(self, mask, fx, fy, rx, ry):
        xs = [p[0] for p in mask]
        ys = [p[1] for p in mask]
        if not xs:
            return set()
        cx = (min(xs) + max(xs)) / 2 + fx * (max(xs) - min(xs))
        cy = (min(ys) + max(ys)) / 2 + fy * (max(ys) - min(ys))
        return self.m_ellipse(cx, cy, max(rx * (max(xs) - min(xs)) / 2, 2), max(ry * (max(ys) - min(ys)) / 2, 2))

    def crescent(self, cx, cy, rx, ry, dx, dy, f=0.86):
        """Arc of a shape on one side: ellipse minus the same ellipse pushed by (dx,dy)."""
        return self.m_ellipse(cx, cy, rx, ry) - self.m_ellipse(cx + dx, cy + dy, rx * f, ry * f)

    def outline(self, width, col, mask=None):
        if mask is None:
            mask = {(x, y) for y in range(self.h) for x in range(self.w) if self.px[y][x] is not None}
        for i in range(width):
            ring = set()
            for (x, y) in mask:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    p = (x + dx, y + dy)
                    if p not in mask:
                        ring.add(p)
            self.fill(ring, col)
            mask = mask | ring
        return mask

    def shadow(self, mask, dx, dy, col):
        self.fill(self.shift(mask, dx, dy) - mask, col)

    def rows(self):
        out = []
        for y in range(self.h):
            r = bytearray()
            for x in range(self.w):
                c = self.px[y][x]
                if c is None:
                    r += b"\x00\x00\x00\x00"
                else:
                    r += bytes(c)
            out.append(r)
        return out

    def save(self, path):
        write_png(path, self.w, self.h, self.rows())
