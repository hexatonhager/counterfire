"""Tiny pure-python PNG reader/writer (RGBA8) for the art jobs.

No PIL in this environment, so this does the few things we need:
read a PNG, write a PNG, nearest-neighbour scale, paste.
"""
import struct, zlib


def read_png(path):
    data = open(path, 'rb').read()
    assert data[:8] == b'\x89PNG\r\n\x1a\n', path
    pos = 8
    idat = b''
    w = h = bit = ctype = None
    while pos < len(data):
        ln = struct.unpack('>I', data[pos:pos + 4])[0]
        typ = data[pos + 4:pos + 8]
        body = data[pos + 8:pos + 8 + ln]
        pos += 12 + ln
        if typ == b'IHDR':
            w, h, bit, ctype, comp, filt, inter = struct.unpack('>IIBBBBB', body)
            assert bit == 8 and comp == 0 and filt == 0 and inter == 0, (path, bit, ctype)
        elif typ == b'IDAT':
            idat += body
        elif typ == b'IEND':
            break
    raw = zlib.decompress(idat)
    ch = {0: 1, 2: 3, 4: 2, 6: 4}[ctype]
    stride = w * ch
    out = bytearray(w * h * 4)
    prev = bytearray(stride)
    p = 0
    for y in range(h):
        f = raw[p]; p += 1
        line = bytearray(raw[p:p + stride]); p += stride
        if f == 1:
            for i in range(ch, stride):
                line[i] = (line[i] + line[i - ch]) & 0xFF
        elif f == 2:
            for i in range(stride):
                line[i] = (line[i] + prev[i]) & 0xFF
        elif f == 3:
            for i in range(stride):
                a = line[i - ch] if i >= ch else 0
                line[i] = (line[i] + ((a + prev[i]) >> 1)) & 0xFF
        elif f == 4:
            for i in range(stride):
                a = line[i - ch] if i >= ch else 0
                b = prev[i]
                c = prev[i - ch] if i >= ch else 0
                pa = abs(b - c); pb = abs(a - c); pc = abs(a + b - 2 * c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                line[i] = (line[i] + pr) & 0xFF
        prev = line
        row = bytearray(w * 4)
        for x in range(w):
            s = x * ch
            d = x * 4
            if ch == 4:
                row[d:d + 4] = line[s:s + 4]
            elif ch == 3:
                row[d] = line[s]; row[d + 1] = line[s + 1]; row[d + 2] = line[s + 2]; row[d + 3] = 255
            elif ch == 1:
                v = line[s]
                row[d] = row[d + 1] = row[d + 2] = v; row[d + 3] = 255
            else:
                v = line[s]
                row[d] = row[d + 1] = row[d + 2] = v; row[d + 3] = line[s + 1]
        out[y * w * 4:(y + 1) * w * 4] = row
    return w, h, out


def write_png(path, w, h, px):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw += px[y * w * 4:(y + 1) * w * 4]

    def chunk(typ, body):
        return struct.pack('>I', len(body)) + typ + body + struct.pack('>I', zlib.crc32(typ + body) & 0xFFFFFFFF)

    out = b'\x89PNG\r\n\x1a\n'
    out += chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
    out += chunk(b'IDAT', zlib.compress(bytes(raw), 9))
    out += chunk(b'IEND', b'')
    open(path, 'wb').write(out)


def new(w, h, rgba=(0, 0, 0, 0)):
    return bytearray(bytes(rgba) * (w * h))


def scale(w, h, px, k):
    """Nearest-neighbour integer scale, keeps hard pixels."""
    if k == 1:
        return w, h, bytearray(px)
    nw, nh = w * k, h * k
    out = bytearray(nw * nh * 4)
    for y in range(nh):
        sy = (y // k) * w * 4
        for x in range(nw):
            sx = sy + (x // k) * 4
            d = (y * nw + x) * 4
            out[d:d + 4] = px[sx:sx + 4]
    return nw, nh, out


def _alpha(px, i):
    return px[i + 3]


def over(dst, dw, dh, src, sw, sh, ox, oy):
    """Alpha-composite src over dst at ox,oy (source over)."""
    for y in range(sh):
        dy = oy + y
        if dy < 0 or dy >= dh:
            continue
        for x in range(sw):
            dx = ox + x
            if dx < 0 or dx >= dw:
                continue
            s = (y * sw + x) * 4
            a = src[s + 3]
            if a == 0:
                continue
            d = (dy * dw + dx) * 4
            if a == 255:
                dst[d:d + 4] = src[s:s + 4]
                continue
            for c in range(3):
                dst[d + c] = (src[s + c] * a + dst[d + c] * (255 - a)) // 255
            dst[d + 3] = min(255, a + dst[d + 3] * (255 - a) // 255)


def fill_rect(px, w, h, x0, y0, rw, rh, rgba):
    r, g, b, a = rgba
    for y in range(max(0, y0), min(h, y0 + rh)):
        for x in range(max(0, x0), min(w, x0 + rw)):
            i = (y * w + x) * 4
            px[i] = r; px[i + 1] = g; px[i + 2] = b; px[i + 3] = a


def tile_from(path, w, h, origin=(0, 0)):
    """Cut a tile out of a terrain sheet and return a w x h ground."""
    tw, th, tpx = read_png(path)
    out = new(w, h)
    ox, oy = origin
    for y in range(h):
        sy = (oy + y) % th
        for x in range(w):
            sx = (ox + x) % tw
            s = (sy * tw + sx) * 4
            d = (y * w + x) * 4
            out[d:d + 4] = tpx[s:s + 4]
    return out


def tile_wrap(path, w, h):
    return tile_from(path, w, h, (0, 0))
