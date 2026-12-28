import re, glob, json, sys
files = glob.glob('SCRIPTS/PL18/app/*.lua') + ['SCRIPTS/PL18/ui.lua','SCRIPTS/PL18/apps.lua','SCRIPTS/PL18/lib.lua','SCRIPTS/PL18/mswcore.lua','SCRIPTS/PL18/ops.lua','SCRIPTS/PL18/tel.lua','WIDGETS/PL18Main/main.lua','WIDGETS/PL18Left/main.lua','WIDGETS/PL18Gauge/main.lua','WIDGETS/PL18Timer/main.lua']
lit = re.compile(r'"((?:[^"\\]|\\.)*)"')
out = set()
skip_ctx = re.compile(r'(CF\.(g?get|g?set)|getValue|getFieldInfo|M\.src|M\.sw|M\.chOf|mixFind|mixFindAny|loadScript|A\.load|A\.say|A\.sfx|playFile|name = "[A-Z_0-9]*"|io\.open|\.\. "_)')
for f in files:
    for line in open(f, encoding='utf-8'):
        s = line.strip()
        if s.startswith('--'): continue
        for m in lit.finditer(line):
            t = m.group(1)
            if len(t) < 2 or not re.search(r'[A-Za-z]{2}', t): continue
            if re.fullmatch(r'[a-z_0-9]+', t): continue           # keys / module names
            if re.fullmatch(r'[A-Z0-9_]{2,6}', t) and t not in ('OK','ON','OFF'): continue  # tags
            if '%' in t and re.search(r'%[0-9.]*[dsf]', t): continue  # format strings
            pre = line[:m.start()]
            if re.search(r'(CF\.(g?get|g?set)|getValue|getFieldInfo|M\.src|M\.sw|loadScript|A\.load|A\.say|A\.sfx|playFile|io\.open|getSwitchIndex|string\.(find|match|gsub|gmatch)|:match|:find|:gsub)\s*\($', pre.rstrip()[-60:]+''): continue
            if re.search(r'(CF\.(g?get|g?set)|A\.load|A\.say|A\.sfx|getValue|M\.src|M\.sw|loadScript)\([^)]*$', pre): continue
            if t.startswith('/') or t.endswith('.lua') or t.endswith('.wav') or t.endswith('.png'): continue
            out.add(t)
json.dump(sorted(out), open('/tmp/strings.json','w'), ensure_ascii=False, indent=0)
print(len(out))
