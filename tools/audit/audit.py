import os, re, json, collections, glob, sys

ROOT = '/home/claude/aud/x/ws'
INI = '/mnt/user-data/outputs/cmc3/servertest.ini'
PACK = '/home/claude/pzrepo/mods/MultipleTraduccionES/Contents/mods/TraduccionServerFiuRyES/common/media/lua/shared/Translate/ES/'
VAN = '/home/claude/aud/x/game/media'
GAMEVER = (42, 23)

ini = open(INI, encoding='utf-8').read()
W = re.search(r'^WorkshopItems=(.*)$', ini, re.M).group(1).strip().split(';')
MODS = {m.strip().lstrip('\\') for m in re.search(r'^Mods=(.*)$', ini, re.M).group(1).strip().split(';') if m.strip()}

# mod folder -> id (from modinfo.tsv); new items: single folder assumed active
fold_id = {}
for l in open('/home/claude/aud/x/modinfo.tsv', encoding='utf-8-sig').read().splitlines():
    p = l.split('\t')
    if len(p) < 3: continue
    rel = p[1].replace('\\', '/').split('/')
    if len(rel) >= 3: fold_id.setdefault((p[0], rel[2]), p[2].strip())
fold_id[('3399320470', 'Serving plates Build42')] = 'ServingPlates42'
fold_id[('3642084851', 'MinimalSidebar')] = 'MinimalSidebar'
fold_id[('3760545452', 'NeatUI_XPDrop')] = 'NeatUI_XPDrop'
fold_id[('3650035249', 'CAExtendedCategories')] = 'CAExtendedCategories'


def vk(v):
    return tuple(int(x) for x in v.split('.'))


def rd(p):
    raw = open(p, 'rb').read()
    for enc in ('utf-8-sig', 'cp1252'):
        try:
            return raw.decode(enc)
        except Exception:
            pass
    return raw.decode('latin-1')


# active roots: list of (wid, folder, base path of the active media trees)
active = []
for wid in W:
    md = os.path.join(ROOT, wid, 'mods')
    if not os.path.isdir(md): continue
    for f in os.listdir(md):
        mid = fold_id.get((wid, f))
        if mid is not None and mid not in MODS: continue
        base = os.path.join(md, f)
        subs = os.listdir(base)
        vers = [v for v in subs if re.match(r'^42(\.\d+)*$', v)]
        ok = [v for v in vers if vk(v) <= GAMEVER]
        roots = []
        if 'common' in subs: roots.append(os.path.join(base, 'common'))
        if ok: roots.append(os.path.join(base, max(ok, key=vk)))
        if not vers and 'media' in subs: roots.append(base)
        active.append((wid, f, roots))

def walk(roots, sub):
    for r in roots:
        d = os.path.join(r, 'media', sub)
        if not os.path.isdir(d):
            d2 = os.path.join(r, 'Media', sub)
            if os.path.isdir(d2): d = d2
            else: continue
        for dp, ds, fs in os.walk(d):
            for fn in fs: yield os.path.join(dp, fn)

def jload(p):
    try: return json.loads(rd(p))
    except Exception: return None

# translations
EN = {}; ES = {}; src = {}
for wid, f, roots in active:
    for p in walk(roots, 'lua'):
        if '/translate/' not in p.replace('\\','/').lower(): continue
        parts = p.replace('\\', '/').split('/')
        lang = parts[-2]
        if lang not in ('EN', 'ES') or not p.endswith('.json'): continue
        d = jload(p)
        if not isinstance(d, dict): continue
        cat = os.path.basename(p)[:-5]
        for k, v in d.items():
            if not isinstance(v, str): continue
            if lang == 'EN': EN[(cat, k)] = v; src[(cat, k)] = (wid, f)
            else: ES[(cat, k)] = v
for p in glob.glob(PACK + '*.json'):
    d = json.load(open(p, encoding='utf-8')); cat = os.path.basename(p)[:-5]
    for k, v in d.items(): ES[(cat, k)] = v
VEN = {}; VES = {}
for lang, D in (('EN', VEN), ('ES', VES)):
    for p in glob.glob(VAN + '/lua/shared/Translate/' + lang + '/*.json'):
        d = jload(p); cat = os.path.basename(p)[:-5]
        if isinstance(d, dict):
            for k, v in d.items():
                if isinstance(v, str): D[(cat, k)] = v
flatES = {k for c, k in ES} | {k for c, k in VES}
flatALL = flatES | {k for c, k in EN} | {k for c, k in VEN}

miss = []
for (c, k), v in EN.items():
    if k in flatES: continue
    if not v.strip() or v.strip() == 'zDoNotPickMe': continue
    if k.startswith(('HEADER_', '_')) or 'comment' in k.lower(): continue
    if c == 'Mod': continue
    miss.append((src[(c, k)], c, k, v))

# items from scripts
item_re = re.compile(r'\bitem\s+([A-Za-z0-9_\-\.]+)\s*\{(.*?)\n\s*\}', re.S)
mod_re = re.compile(r'\bmodule\s+([A-Za-z0-9_]+)\s*\{')
def parse_items(text):
    out = []
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.S)
    mods = [(m.start(), m.group(1)) for m in mod_re.finditer(text)]
    for m in item_re.finditer(text):
        mod = 'Base'
        for pos, name in mods:
            if pos < m.start(): mod = name
        body = m.group(2)
        g = lambda key: (re.search(r'^\s*' + key + r'\s*=\s*([^,\n]*)', body, re.M | re.I) or [None, None])[1]
        out.append((mod, m.group(1), (g('DisplayName') or '').strip(), (g('Icon') or '').strip(),
                    (g('IconsForTexture') or '').strip(), bool(re.search(r'OBSOLETE\s*=\s*true', body, re.I))))
    return out

items = []
for wid, f, roots in active:
    for p in walk(roots, 'scripts'):
        if p.endswith('.txt'):
            for it in parse_items(rd(p)): items.append((wid, f) + it)

vanilla_items = []
for p in glob.glob(VAN + '/scripts/**/*.txt', recursive=True):
    vanilla_items += parse_items(rd(p))
van_icons = {it[3] for it in vanilla_items if it[3]}
for it in vanilla_items:
    for x in it[4].split(';'):
        if x.strip(): van_icons.add(x.strip())

# textures
tex = set(); packs = set()
for l in rd('/home/claude/aud/x/textures_list.txt').splitlines():
    if not l.startswith('ws/'): continue
    rel = l[3:].strip()
    wid = rel.split('/')[0]
    if wid not in W: continue
    n = os.path.basename(rel)
    if rel.lower().endswith('.pack'): packs.add((wid, rel.split('/')[2])); continue
    tex.add(os.path.splitext(n)[0].lower())

untrans = []; noicon = []
for wid, f, mod, name, dn, icon, ift, obs in items:
    if obs: continue
    full = mod + '.' + name
    if full not in flatES and ('ItemName_' + full) not in flatES:
        untrans.append((wid, f, full, dn))
    icons = [icon] if icon else []
    icons += [x.strip() for x in ift.split(';') if x.strip()]
    for ic in icons:
        ic2 = ic.split('/')[-1]
        if ic2.lower().startswith('item_'): ic2 = ic2[5:]
        if ic2 in van_icons or ('item_' + ic2.lower()) in tex or ic2.lower() in tex: continue
        noicon.append((wid, f, full, ic, (wid, f) in packs))

# getText keys in active lua with no text anywhere
gt = collections.defaultdict(set)
call = re.compile(r'getText(?:OrNull)?\(\s*"([A-Za-z0-9_\.\-]+)"\s*[,)]')
for wid, f, roots in active:
    for p in walk(roots, 'lua'):
        if not p.endswith('.lua'): continue
        for ln in rd(p).splitlines():
            s = ln.strip()
            if s.startswith('--'): continue
            for m in call.finditer(s):
                k = m.group(1)
                if k not in flatALL and 'getTextOrNull("' + k not in s: gt[k].add((wid, f))

json.dump({'miss': miss, 'untrans': untrans, 'noicon': noicon, 'gettext': {k: sorted(v) for k, v in gt.items()}},
          open('/home/claude/aud/result.json', 'w'), ensure_ascii=False, indent=1)
print('active mods', len(active), 'items', len(items))
print('EN keys sin ES', len(miss), collections.Counter(s[1] for s, *_ in miss).most_common(15))
print('objetos sin traducir', len(untrans), collections.Counter(x[1] for x in untrans).most_common(15))
print('iconos no encontrados', len(noicon), collections.Counter((x[1], x[4]) for x in noicon).most_common(20))
print('getText sin texto', len(gt))
