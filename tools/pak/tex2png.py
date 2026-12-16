import struct, sys, texture2ddecoder as t2d
from PIL import Image
def tex2img(b):
    w, h = struct.unpack_from('<HH', b, 8); fmt = struct.unpack_from('<I', b, 0x10)[0]
    off, pitch, size = struct.unpack_from('<QII', b, 0x20)
    d = b[off:off + size]
    if fmt in (98, 99): px = t2d.decode_bc7(d, w, h)
    elif fmt in (77, 78): px = t2d.decode_bc3(d, w, h)
    elif fmt in (71, 72): px = t2d.decode_bc1(d, w, h)
    elif fmt in (74, 75): px = t2d.decode_bc2(d, w, h)
    elif fmt == 80: px = t2d.decode_bc4(d, w, h)
    elif fmt == 83: px = t2d.decode_bc5(d, w, h)
    elif fmt in (28, 29):
        return Image.frombytes('RGBA', (w, h), d[:w*h*4]), fmt
    else: return None, fmt
    return Image.frombytes('RGBA', (w, h), px, 'raw', 'BGRA'), fmt
