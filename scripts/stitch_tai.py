"""Tải HTML + ảnh màn hình Stitch về máy.
python -I scripts/stitch_tai.py                         → các màn trong design/stitch/ids.json (tên cố định)
python -I scripts/stitch_tai.py <projectId> <thư mục>   → MỌI màn của project đó + design system (DESIGN.md)
"""
import base64, json, re, sys, unicodedata, urllib.request
sys.stdout.reconfigure(encoding='utf-8')
args = sys.argv[1:]
sys.argv = ['x', 'list']
src = open('scripts/stitch.py', encoding='utf-8').read().split("if sys.argv[1] == 'list':")[0]
g = {}; exec(src, g)
rpc, sid, HDR = g['rpc'], g['sid'], g['HDR']

def call(name, a):
    r, _ = rpc('tools/call', {'name': name, 'arguments': a}, sid)
    res = r.get('result', {})
    return res.get('structuredContent') or (json.loads(res['content'][0]['text']) if res.get('content') else {})

def slug(s):
    s = unicodedata.normalize('NFKD', s.replace('đ', 'd').replace('Đ', 'D')).encode('ascii', 'ignore').decode()
    return re.sub(r'[^a-z0-9]+', '-', s.lower()).strip('-')[:50]

def tai(pid, sid_, out, ten):
    s = call('get_screen', {'name': f'projects/{pid}/screens/{sid_}'})
    for key, ext in (('htmlCode', 'html'), ('screenshot', 'png')):
        url = (s.get(key) or {}).get('downloadUrl')
        if not url:
            print(ten, key, 'chua co'); continue
        with urllib.request.urlopen(urllib.request.Request(url, headers=HDR), timeout=120) as r:
            raw = r.read()
        # file Stitch: JSON {dataString}; ảnh base64, HTML chữ thường
        try:
            d = json.loads(raw.decode('utf-8'))['dataString']
            raw = base64.b64decode(d) if ext == 'png' else d.encode('utf-8')
        except (UnicodeDecodeError, ValueError, KeyError):
            pass  # đã là file thô
        open(f'{out}/{ten}.{ext}', 'wb').write(raw)
    print(ten, '|', s.get('title'))

if args:
    pid, out = args
    import os; os.makedirs(out, exist_ok=True)
    ds = call('list_design_systems', {'projectId': pid}).get('designSystems', [])
    if ds:
        m = json.loads(ds[0]['designSystem'].get('manifestJson') or '{}')
        open(f'{out}/DESIGN.md', 'w', encoding='utf-8').write(m.get('designMd', ''))
    for s in call('list_screens', {'projectId': pid}).get('screens', []):
        sid_ = s['name'].split('/')[-1]
        tai(pid, sid_, out, f"{slug(s.get('title') or sid_)}-{sid_[:4]}")
else:
    ids = json.load(open('design/stitch/ids.json', encoding='utf-8'))
    for ten, sid_ in ids['screens'].items():
        tai(ids['projectId'], sid_, 'design/stitch', ten)
