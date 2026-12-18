import re,os,json,collections,sys
sys.path.insert(0,'.')
exec(open('audit.py').read().split('# translations')[0])   # get active, walk
B=open('x/ws/3830018449/mods/BetterContextMenuIcons/42/media/lua/client/BetterContextMenuIcons.lua').read()
bkeys=set(re.findall(r'\b((?:ContextMenu|IGUI|UI|Tooltip)_[A-Za-z0-9_]+)\b',B))
E=open('/home/claude/pzrepo/mods/BetterContextMenuIconsExtension/Contents/mods/BetterContextMenuIconsExtension/common/media/lua/client/BCMIExtension/BCMIExtension.lua').read()
ekeys=set(re.findall(r'^\s*\[?"?([A-Za-z][A-Za-z0-9_]+)"?\]?\s*=\s*\{',E,re.M))
covered=bkeys|ekeys
call=re.compile(r':(addOption|addOptionOnTop|insertOptionAfter|insertOptionBefore|addGetUpOption)\(\s*getText\(\s*"([A-Za-z0-9_]+)"')
res=collections.defaultdict(set)
def scan(tag,paths):
    for p in paths:
        if not p.endswith('.lua'): continue
        s=open(p,encoding='utf-8',errors='replace').read()
        for m in call.finditer(s):
            k=m.group(2)
            if k not in covered: res[tag].add(k)
import glob
scan('VANILLA',glob.glob('x/game/media/lua/**/*.lua',recursive=True))
for wid,f,roots in active: scan(f,list(walk(roots,'lua')))
json.dump({k:sorted(v) for k,v in res.items()},open('noicon_static.json','w'),indent=1)
tot=0
for k,v in sorted(res.items(),key=lambda x:-len(x[1])): print(len(v),k); tot+=len(v)
print('total',tot)
