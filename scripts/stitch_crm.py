"""Sinh / tải màn Stitch CRM theo design/stitch-crm/prompts.md.
python -I scripts/stitch_crm.py gen <tên…>   sinh song song (mỗi màn một phiên MCP), id ghi vào ids.json
python -I scripts/stitch_crm.py tai [tên…]   tải png + html các màn trong ids.json (không truyền = tất cả)
"""
import base64, json, re, sys, threading, urllib.request
sys.stdout.reconfigure(encoding='utf-8')
cmd, ten_ds = sys.argv[1], sys.argv[2:]
sys.argv = ['x', 'list']
SRC = open('scripts/stitch.py', encoding='utf-8').read().split("if sys.argv[1] == 'list':")[0]
IDS_F, D = 'design/stitch-crm/ids.json', 'design/stitch-crm'
ids = json.load(open(IDS_F, encoding='utf-8'))
khoa = threading.Lock()

def phien():
    g = {}; exec(SRC, g)
    return g

def call(g, name, a):
    r, _ = g['rpc']('tools/call', {'name': name, 'arguments': a}, g['sid'])
    res = r.get('result', {})
    return res.get('structuredContent') or (json.loads(res['content'][0]['text']) if res.get('content') else {})

def gen(ten, prompt):
    try:
        sc = call(phien(), 'generate_screen_from_text', {
            'projectId': ids['projectId'], 'designSystem': ids['designSystem'],
            'deviceType': 'MOBILE' if ten.endswith('-375') else 'DESKTOP', 'prompt': prompt})
        moi = [s['id'] for c in sc.get('outputComponents', []) for s in (c.get('design') or {}).get('screens', [])]
    except Exception as e:  # Stitch hay ngắt nhưng vẫn sinh xong; đối chiếu canvas theo tiêu đề sau
        print(ten, 'loi/ngat:', e, flush=True); return
    if not moi:
        print(ten, 'KHONG ra man', json.dumps(sc, ensure_ascii=False)[:300], flush=True); return
    with khoa:  # đọc lại file: tiến trình khác có thể vừa ghi
        moi_nhat = json.load(open(IDS_F, encoding='utf-8'))
        moi_nhat['screens'][ten] = moi[0]
        json.dump(moi_nhat, open(IDS_F, 'w', encoding='utf-8'), indent=1, ensure_ascii=False)
    print(ten, '->', moi[0], flush=True)

def tai(g, ten, sid_):
    s = call(g, 'get_screen', {'name': f"projects/{ids['projectId']}/screens/{sid_}"})
    for key, ext in (('htmlCode', 'html'), ('screenshot', 'png')):
        url = (s.get(key) or {}).get('downloadUrl')
        if not url:
            print(ten, key, 'chua co'); continue
        with urllib.request.urlopen(urllib.request.Request(url, headers=g['HDR']), timeout=120) as r:
            raw = r.read()
        try:
            d = json.loads(raw.decode('utf-8'))['dataString']
            raw = base64.b64decode(d) if ext == 'png' else d.encode('utf-8')
        except (UnicodeDecodeError, ValueError, KeyError):
            pass
        open(f'{D}/{ten}.{ext}', 'wb').write(raw)
    print(ten, '|', s.get('title'), flush=True)

if cmd == 'gen':
    md = open(f'{D}/prompts.md', encoding='utf-8').read()
    khoi = dict(re.findall(r'^## (\S+)\n```\n(.*?)```', md, re.S | re.M))
    nen = khoi.pop('nen').strip()
    if nen and not ten_ds:
        raise SystemExit('Cần tên màn: ' + ' '.join(khoi))
    th = [threading.Thread(target=gen, args=(t, nen + '\n\n' + khoi[t].strip())) for t in ten_ds]
    for t in th: t.start()
    for t in th: t.join()
else:
    g = phien()
    for ten, sid_ in ids['screens'].items():
        if not ten_ds or ten in ten_ds:
            tai(g, ten, sid_)
