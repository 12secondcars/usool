import json, glob, os, re, sys, collections
S, P = sys.argv[1], sys.argv[2]
TABLE = {30:('display',1.15), 26:('titleL',1.15), 22:('titleM',1.25), 19:('titleS',1.25), 18:('headline',1.25), 16:('bodyL',1.6), 15:('body',1.55),
         14:('bodyS',1.55), 13.5:('bodyXS',1.5), 13:('caption',1.5), 12.5:('captionS',1.45), 12:('micro/kicker',1.45)}
AR = {26:1.9, 27:1.9, 28:1.9, 24:1.6, 20:1.6, 21:1.6, 22:1.6}
# 1) declarations in source: style attributes and JS style objects
decl = collections.Counter(); decl_frames = collections.defaultdict(set); amb = collections.Counter()
for f in sorted(glob.glob(os.path.join(P, '*.dc.html'))):
    h = open(f, encoding='utf-8').read(); fr = os.path.basename(f)[:-8]
    for m in re.finditer(r'style="([^"]*line-height[^"]*)"', h):
        st = m.group(1)
        fs = re.search(r'font-size:\s*([\d.]+)px', st); lh = re.search(r'line-height:\s*([\d.]+)(px)?', st)
        fam = 'ar' if 'Amiri' in st else 'latin'
        if not lh: continue
        lhv = float(lh.group(1)) / (float(fs.group(1)) if (lh.group(2) and fs) else 1)
        key = (fam, float(fs.group(1)) if fs else None, round(lhv, 3)); decl[key] += 1; decl_frames[key].add(fr)
    for m in re.finditer(r'\{[^{}]*lineHeight:\s*\'?([\d.]+)\'?[^{}]*\}', h):
        st = m.group(0); fs = re.search(r'fontSize:\s*\'?([\d.]+)', st)
        fam = 'ar' if 'Amiri' in st else 'latin'
        key = (fam, float(fs.group(1)) if fs else None, round(float(m.group(1)), 3)); decl[key] += 1; decl_frames[key].add(fr)
tot = sum(v for k, v in decl.items() if k[0] == 'latin'); agree = dis = nosize = notok = 0
rows = []
for (fam, fs, lh), n in sorted(decl.items(), key=lambda kv: (kv[0][0], kv[0][1] or 0, kv[0][2])):
    if fam != 'latin': continue
    if fs is None: status = 'size inherited (not in the same style)'; nosize += n
    elif fs not in TABLE: status = 'no table style at this size'; notok += n
    elif abs(TABLE[fs][1] - lh) < 0.001: status = f'= table ({TABLE[fs][0]} {TABLE[fs][1]})'; agree += n
    else: status = f'DIFFERS from table ({TABLE[fs][0]} {TABLE[fs][1]})'; dis += n
    rows.append((fs, lh, n, len(decl_frames[(fam, fs, lh)]), status, sorted(decl_frames[(fam, fs, lh)])[:6]))
print('LATIN line-height declarations in the 64 frame sources:', tot)
for r in rows: print(f"  {str(r[0]):>5} px  lh {r[1]:<6} x{r[2]:<4} in {r[3]:>2} frames  {r[4]:45} e.g. {', '.join(r[5])}")
print(f'  summary: agree {agree}, differ {dis}, size without a table style {notok}, font-size inherited {nosize}')
print('\nARABIC line-height declarations:')
for (fam, fs, lh), n in sorted(decl.items(), key=lambda kv: (kv[0][1] or 0, kv[0][2])):
    if fam == 'ar': print(f"  {fs} px  lh {lh}  x{n} in {len(decl_frames[(fam, fs, lh)])} frames  e.g. {', '.join(sorted(decl_frames[(fam, fs, lh)])[:6])}")
# 2) rendered elements (probe), incl. inherited line-heights
el = collections.Counter(); elfr = collections.defaultdict(set); tot_el = 0; decl_el = 0; ar_el = []
for j in sorted(glob.glob(os.path.join(S, 'all', '*.json'))):
    fr = os.path.basename(j)[:-5]
    for e in json.load(open(j)):
        if 'Amiri' in e['ff']:
            ar_el.append((fr, e['fs'], e['lh'], e['lines'], e['h'], e['text'][:30])); continue
        if 'Plus' not in e['ff']: continue
        tot_el += 1
        if e['lhDeclared']:
            decl_el += 1; lh = round(float(e['lh'][:-2]) / e['fs'], 3); el[(e['fs'], lh)] += 1; elfr[(e['fs'], lh)].add(fr)
print(f'\nRENDERED Latin text elements across frames: {tot_el}; with a declared (non-normal) line height: {decl_el} ({100*decl_el/tot_el:.0f}%)')
a = d = nt = 0
for (fs, lh), n in sorted(el.items()):
    if fs not in TABLE: nt += n; st = 'no table style'
    elif abs(TABLE[fs][1] - lh) < 0.002: a += n; st = '='
    else: d += n; st = f'DIFFERS ({TABLE[fs][0]} {TABLE[fs][1]})'
    print(f'  {fs:>5} px lh {lh:<6} x{n:<4} {len(elfr[(fs, lh)]):>2} frames  {st}')
print(f'  elements: agree {a}, differ {d}, size without a table style {nt}')
json.dump(ar_el, open(os.path.join(S, 'arabic_elements.json'), 'w'), ensure_ascii=False)
