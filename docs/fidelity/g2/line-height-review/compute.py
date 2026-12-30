import math, json, sys
S = sys.argv[1]
STY = {'display':(30,1.15),'titleL':(26,1.15),'titleM':(22,1.25),'titleS':(19,1.25),'headline':(18,1.25),'bodyL':(16,1.6),
       'body':(15,1.55),'bodyS':(14,1.55),'bodyXS':(13.5,1.5),'caption':(13,1.5),'captionS':(12.5,1.45),'micro':(12,1.45),'kicker':(12,1.45)}
c3 = lambda x: math.ceil(x * 3 - 1e-6) / 3
def N_ios(s): return c3(1.038 * s) + c3(0.222 * s)          # measured: old single-line heights, gallery within 0.33 pt
def N_css(s): return (round(1.038 * s * 2) + round(0.222 * s * 2)) / 2   # measured in Chrome at 2x (matches every probe)
RULES = ['css', 'old', 'new', 'A', 'B']
def text_h(rule, el, mode):
    name, s_css, lh_css, n, style = el
    s_tok, lh_tok = STY[style]
    if rule == 'css':
        return n * (lh_css * s_css if lh_css else N_css(s_css))
    s = s_tok if mode == 'ship' else s_css
    lh = lh_tok if (mode == 'ship' or not lh_css) else lh_css
    N, L = N_ios(s), lh * s
    if rule == 'old': return n * N + (n - 1) * (lh - 1) * s
    if rule == 'new': return n * L
    if rule == 'A':   return n * N + (n - 1) * max(0.0, L - N)
    if rule == 'B':   return n * L if lh_css else n * N
# layout DSL: ('T', el) | ('F', h) | ('V', gap, [..]) | ('H', [..]) | ('P', pad, node) | ('MIN', h, node)
def H(rule, node, mode):
    k = node[0]
    if k == 'T': return text_h(rule, node[1], mode)
    if k == 'F': return node[1]
    if k == 'V': return sum(H(rule, c, mode) for c in node[2]) + node[1] * (len(node[2]) - 1)
    if k == 'H': return max(H(rule, c, mode) for c in node[1])
    if k == 'P': return node[1] + H(rule, node[2], mode)
    if k == 'MIN': return max(node[1], H(rule, node[2], mode))
def texts(node):
    k = node[0]
    if k == 'T': return [node[1]]
    if k in ('V',): return [t for c in node[2] for t in texts(c)]
    if k == 'H': return [t for c in node[1] for t in texts(c)]
    if k in ('P', 'MIN'): return texts(node[2])
    return []
T = lambda *a: ('T', a)
V = lambda gap, *c: ('V', gap, list(c))
Hs = lambda *c: ('H', list(c))
F = lambda h: ('F', h)
P = lambda p, n: ('P', p, n)
COMP = [
 ('StepCard / Wudu step 4 "Nose"', 'Wudu.dc.html', 'StepCard', 111.6,
  V(8, Hs(F(36), V(0, T('title "Nose"', 18, None, 1, 'headline'), T('count "3 times"', 12.5, None, 1, 'captionS')), P(8, T('tag "Recommended"', 12, None, 1, 'micro'))),
       T('step text', 14, 1.55, 3, 'bodyS'))),
 ('PhraseBlock / Wudu dua (Arabic excluded, unchanged by every rule)', 'Wudu.dc.html', 'PhraseBlock', None,
  V(0, V(8, T('transliteration', 13.5, 1.55, 3, 'bodyXS'), T('English', 13.5, 1.55, 4, 'bodyXS')), F(22), T('source line', 12, None, 1, 'micro'))),
 ('ChecklistCard / Wudu "Before you start"', 'Wudu.dc.html', 'ChecklistCard', None,
  V(10, T('title', 14, None, 1, 'bodyS'), V(6, T('item 1', 13.5, 1.5, 3, 'bodyXS'), T('item 2', 13.5, 1.5, 2, 'bodyXS'), T('item 3', 13.5, 1.5, 3, 'bodyXS'), T('item 4', 13.5, 1.5, 2, 'bodyXS')))),
 ('SectionHeading / Wudu "Recommended: When you finish"', 'Wudu.dc.html', 'SectionHeading', None,
  V(2, T('kicker', 12, None, 1, 'kicker'), T('h2 (20 px; Swift titleS 19)', 20, None, 1, 'titleS'))),
 ('SectionHeading / Wudu "The essentials: What makes wudu valid..." (2 lines)', 'Wudu.dc.html', 'SectionHeading', None,
  V(2, T('kicker', 12, None, 1, 'kicker'), T('h2 2 lines', 20, None, 2, 'titleS'))),
 ('SchoolDiffCard / Wudu "What wudu requires"', 'Wudu.dc.html', 'SchoolDiffCard', None,
  V(12, V(2, T('kicker', 12, None, 1, 'kicker'), T('heading', 18, None, 1, 'headline')),
        V(8, T('topic (15 px; Swift bodyS 14)', 15, None, 1, 'bodyS'),
             Hs(P(8, T('chip', 12, None, 1, 'micro')), P(2, T('Hanafi row', 13.5, 1.5, 5, 'bodyXS'))),
             Hs(P(8, T('chip', 12, None, 1, 'micro')), P(2, T('Maliki row', 13.5, 1.5, 3, 'bodyXS'))),
             Hs(P(8, T('chip', 12, None, 1, 'micro')), P(2, T('Shafii row', 13.5, 1.5, 3, 'bodyXS'))),
             Hs(P(8, T('chip', 12, None, 1, 'micro')), P(2, T('Hanbali row', 13.5, 1.5, 4, 'bodyXS')))))),
 ('NextPrayerCard (inferred styles) / Home black card, text part', 'Home.dc.html', '(not built)', None,
  V(12, V(2, T('kicker "Next prayer"', 12, None, 1, 'kicker'), T('"ʿAsr · 2:24 PM" 30 px', 30, None, 1, 'display')), T('description', 13, 1.5, 3, 'caption'))),
 ('ContinueCard (inferred styles) / Home', 'Home.dc.html', '(not built)', None,
  V(10, Hs(T('kicker', 12, None, 1, 'kicker'), P(8, T('tag', 12, None, 1, 'micro'))), T('title', 18, None, 1, 'headline'), T('meta', 13, None, 1, 'caption'), F(6))),
 ('PrayerTimeCard (inferred styles) / Times Fajr row, text part', 'Times.dc.html', '(not built)', None,
  V(8, Hs(V(1, T('name 17 px', 17, None, 1, 'headline'), T('units', 12.5, None, 1, 'captionS')), T('time', 15, None, 1, 'body')), T('window 12 px @1.45', 12, 1.45, 2, 'micro'))),
 ('Stage row (inferred styles) / Path stage 1 header + about', 'Path.dc.html', '(not built)', None,
  V(0, Hs(F(40), V(3, T('dim kicker', 12, None, 1, 'kicker'), T('title', 16, None, 1, 'bodyL'), T('done', 12, None, 1, 'micro'))), F(24), T('about', 13, 1.5, 2, 'caption'))),
 ('OptionCard / Main welcome option (text stack only)', 'Main.dc.html', 'OptionCard', None,
  V(2, T('label', 15, None, 1, 'body'), T('sub', 12.5, None, 1, 'captionS'))),
 ('Welcome heading + intro / Main', 'Main.dc.html', '(screen)', None,
  V(0, T('h1 30 px @1.15, 2 lines', 30, 1.15, 2, 'display'), T('intro 15 px @1.55', 15, 1.55, 3, 'body'))),
 ('Lesson title + intro / Wudu', 'Wudu.dc.html', '(screen)', None,
  V(10, T('h1 28 px @1.15', 28, 1.15, 1, 'titleL'), T('intro 14.5 px @1.55', 14.5, 1.55, 3, 'bodyS'))),
 ('Quiz result / Quiz', 'Quiz.dc.html', '(not built)', None,
  V(0, T('score 28 px normal', 28, None, 1, 'titleL'), T('message 15 px @1.55', 15, 1.55, 3, 'body'))),
]
summary = {m: {r: [] for r in RULES[1:]} for m in ('ship', 'mech')}
elem_err = {m: {r: {} for r in RULES[1:]} for m in ('ship', 'mech')}
rows_out = []
for title, frame, comp, check, node in COMP:
    print(f'\n### {title}  [{frame}; Swift: {comp}]')
    print(f"{'element':40} {'px':>5} {'frame lh':>9} {'n':>2} {'Swift style':>12} | {'CSS':>7} {'old':>7} {'new':>7} {'A':>7} {'B':>7}")
    for el in texts(node):
        name, s_css, lh_css, n, style = el
        vals = [text_h(r, el, 'ship') for r in RULES]
        print(f"{name[:40]:40} {s_css:5} {('%.2f' % lh_css) if lh_css else 'normal':>9} {n:2} {style + ' ' + str(STY[style][0]) + '/' + str(STY[style][1]):>12} | " + ' '.join(f'{v:7.2f}' for v in vals))
        for m in ('ship', 'mech'):
            c = text_h('css', el, m)
            for r in RULES[1:]:
                key = ('declared ' if lh_css else 'normal ') + f'{s_css}px'
                elem_err[m][r].setdefault(key, []).append(text_h(r, el, m) - c)
    tot = {m: {r: H(r, node, m) for r in RULES} for m in ('ship', 'mech')}
    css = tot['ship']['css']
    if check: print(f'   (Chrome-measured stack for this group: {check})')
    print(f"{'STACK as shipped (Swift sizes and tokens)':62} | " + ' '.join(f"{tot['ship'][r]:7.2f}" for r in RULES))
    print(f"{'  error vs CSS':62} | {'':7} " + ' '.join(f"{tot['ship'][r]-css:+7.2f}" for r in RULES[1:]))
    print(f"{'STACK mechanism only (frame sizes, frame lh where declared)':62} | " + ' '.join(f"{tot['mech'][r]:7.2f}" for r in RULES))
    print(f"{'  error vs CSS':62} | {'':7} " + ' '.join(f"{tot['mech'][r]-css:+7.2f}" for r in RULES[1:]))
    for m in ('ship', 'mech'):
        for r in RULES[1:]: summary[m][r].append(tot[m][r] - css)
print('\n### SUMMARY over', len(COMP), 'groups (error = rule - CSS, points)')
for m, label in (('ship', 'as shipped (Swift sizes + table tokens)'), ('mech', 'mechanism only (frame sizes + frame lh)')):
    print(label)
    for r in RULES[1:]:
        e = summary[m][r]
        print(f"  {r:4} mean |err| {sum(abs(x) for x in e)/len(e):5.2f}  worst {max(e, key=abs):+6.2f}  mean signed {sum(e)/len(e):+5.2f}  sum|err| {sum(abs(x) for x in e):6.2f}")
print('\n### Error by element kind (mechanism only, mean signed error per element, pt)')
keys = sorted(elem_err['mech']['old'].keys(), key=lambda k: (k.split()[0], float(k.split()[1][:-2])))
print(f"{'kind':20} {'count':>5} " + ' '.join(f'{r:>7}' for r in RULES[1:]))
for k in keys:
    print(f"{k:20} {len(elem_err['mech']['old'][k]):5} " + ' '.join(f"{sum(elem_err['mech'][r][k])/len(elem_err['mech'][r][k]):+7.2f}" for r in RULES[1:]))
