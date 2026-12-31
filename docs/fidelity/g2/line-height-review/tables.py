import struct, sys, os
def tables(p):
    d = open(p,'rb').read()
    n = struct.unpack('>H', d[4:6])[0]
    t = {}
    for i in range(n):
        tag, cs, off, ln = struct.unpack('>4sIII', d[12+16*i:28+16*i])
        t[tag.decode()] = d[off:off+ln]
    return t
for f in sys.argv[2:]:
    t = tables(os.path.join(sys.argv[1], f))
    hh = t['hhea']; asc, desc, gap = struct.unpack('>hhh', hh[4:10])
    o = t['OS/2']
    fsSel = struct.unpack('>H', o[62:64])[0]
    tA, tD, tG, wA, wD = struct.unpack('>hhhHH', o[68:78])
    upm = struct.unpack('>H', t['head'][18:20])[0]
    print(f"{f}: upm {upm} hhea {asc}/{desc}/{gap}  typo {tA}/{tD}/{tG}  win {wA}/{wD}  USE_TYPO_METRICS={(fsSel>>7)&1}")
for f in sys.argv[2:]:
    o = tables(os.path.join(sys.argv[1], f))['OS/2']
    ver = struct.unpack('>H', o[0:2])[0]
    if ver >= 2:
        xh, ch = struct.unpack('>hh', o[86:90]); print(f, 'OS/2 v', ver, 'xHeight', xh, 'capHeight', ch)
