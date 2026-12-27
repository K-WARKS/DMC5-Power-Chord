"""Two clip pages of the list of skills: Gunslinger's with Wild Stomp and Twosome Stomp on it, the abilities' with Free Ride (src/skill_list.lua): with clips of their own (tools/build_clip.py) and the picture of the EX taunt ("?") until there are some of their own.
usage: python3 tools/build_menu.py <folder with skillmovieholder_d_abilities.pfb.16 and _d_gunslinger.pfb.16> <private folder with natives/>   (the two: kit/outpg.tar, .zst). The class Page is Blake-Warks' build/build_menu.py."""
import os, struct, sys, uuid
TAUNT = '5f4aeb9c-dde7-4e73-8955-1ea505b51d0c'            # EX Provocation (SkillName_D_tagE_0140)
OURS = ('377e78b6-498e-4e4d-b4d6-76d82392b0fb', '3595a726-0ea9-4814-a6ab-f49eef5c64f7', 'b5d97f75-aae5-4d44-9e1e-dac2742132ac')      # the ids of our names, as in src/skill_list.lua
CLIPS = ('PC_WildStomp', 'PC_TwosomeStomp', 'PC_FreeRide'); CLIP = '@UI/GUI/ui2000/movie/Shop_Dante/PC/%s.mov'
al = lambda p, a: (p + a - 1) // a * a
def text(d, p): p = al(p, 4); n, = struct.unpack_from('<I', d, p); return d[p + 4:p + 4 + 2 * n].decode('utf-16le').rstrip('\0'), p + 4 + 2 * n
def put(d, s): d += b'\0' * (al(len(d), 4) - len(d)); d += struct.pack('<I', len(s) + 1) + (s + '\0').encode('utf-16le')
class Page:
    """a prefab with one GameObject, its Transform and the SkillMovieDataHolder: instances 1, 2, then one ResourceList per skill, then the holder"""
    def __init__(s, d):
        s.d = d; _, s.ro, b = struct.unpack_from('<3Q', d, 16)          # where the paths begin, and the RSZ block
        assert d[b:b + 4] == b'RSZ\0'; s.ver, s.nobj, s.ninst, s.nud, _ = struct.unpack_from('<5I', d, b + 4); io, do, uo = struct.unpack_from('<3Q', d, b + 24); assert s.nud == 0
        s.objects = struct.unpack_from('<%di' % s.nobj, d, b + 48); s.infos = [d[b + io + 8 * i:b + io + 8 * i + 8] for i in range(s.ninst)]; s.entries = []
        n = s.ninst - 4; target = (s.infos[3]); assert all(x == target for x in s.infos[3:3 + n]); first = b + do
        # the first entry begins with the length of its movie's path, right behind the Transform
        path = '@UI/GUI/'.encode('utf-16le'); p = d.index(path, first) - 4; s.head = d[first:p]; s.start = first
        for _ in range(n):
            movie, p = text(d, p); picture, p = text(d, p); p = al(p, 8); g = d[p:p + 16]; name, p = text(d, p + 16); s.entries.append((movie, picture, g, name))
        s.v0 = d[p]; q = al(p + 1, 4); assert struct.unpack_from('<I', d, q)[0] == n; s.tail = d[q + 4 + 4 * n:]
    def build(s, entries):                               # only the data of the RSZ block is aligned, by its place in the file
        out = bytearray(s.d[:s.ro])
        for m, t, _, _ in entries:
            for x in (m, t): out += (x + '\0').encode('utf-16le')
        struct.pack_into('<I', out, 8, 2 * len(entries)); b = len(out); n = len(entries); struct.pack_into('<Q', out, 32, b)
        r = bytearray(b'RSZ\0' + struct.pack('<5I', s.ver, s.nobj, n + 4, 0, 0)) + b'\0' * 24 + struct.pack('<%di' % s.nobj, *(x if x < 3 else n + 3 for x in s.objects))
        io = len(r); r += b''.join(s.infos[:3] + [s.infos[3]] * n + [s.infos[-1]]); r += b'\0' * (al(b + len(r), 16) - b - len(r)); do = len(r); struct.pack_into('<3Q', r, 24, io, do, do); out += r; out += s.head
        for m, t, g, name in entries: put(out, m); put(out, t); out += b'\0' * (al(len(out), 8) - len(out)); out += g; put(out, name)
        out.append(s.v0); out += b'\0' * (al(len(out), 4) - len(out)); out += struct.pack('<I%di' % n, n, *range(3, n + 3)); return bytes(out) + s.tail
skill = lambda e: str(uuid.UUID(bytes_le=e[2]))            # the id of its name
if __name__ == '__main__':
    src, out = sys.argv[1:3]; page = lambda n: Page(open(os.path.join(src, 'skillmovieholder_d_%s.pfb.16' % n), 'rb').read()); abilities, guns = page('abilities'), page('gunslinger')
    for p in (abilities, guns): assert p.build(p.entries) == p.d, 'not as the game writes it'
    movie, picture = next(e[:2] for e in abilities.entries if skill(e) == TAUNT); folder = os.path.join(out, 'natives/x64/prefab/menu/thumbnail/dante'); os.makedirs(folder, exist_ok=True)
    for name, p, ids, clips in (('gunslinger', guns, OURS[:2], CLIPS[:2]), ('abilities', abilities, OURS[2:], CLIPS[2:])):
        d = p.build(p.entries + [(CLIP % c, picture, uuid.UUID(i).bytes_le, i) for i, c in zip(ids, clips)]); open(os.path.join(folder, 'pc_skillmovieholder_d_%s.pfb.16' % name), 'wb').write(d); back = Page(d)
        assert len(back.entries) == len(p.entries) + len(ids) and back.build(back.entries) == d; print(name, len(back.entries), 'entries', len(d), 'bytes')
