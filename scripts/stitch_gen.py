"""Sinh (lại) màn hình Stitch từ docs/02-stitch-brief-nhan-vien.md.
python -I scripts/stitch_gen.py 2-ho-so 3-them-sua      (không truyền gì = sinh cả 4)
Prompt = khối "Bộ nhận diện chung" + khối của màn đó. Id màn mới ghi vào design/stitch/ids.json -> screens.
Không dùng edit_screens: nó chỉ trả lệnh sửa DOM cho giao diện web Stitch, không lưu thành màn.
"""
import json, re, sys
sys.stdout.reconfigure(encoding='utf-8')
MAN = ['1-danh-sach', '2-ho-so', '3-them-sua', '4-dang-nhap']
chon = sys.argv[1:] or MAN
sys.argv = ['x', 'list']
src = open('scripts/stitch.py', encoding='utf-8').read().split("if sys.argv[1] == 'list':")[0]; g = {}; exec(src, g)
IDS_F = 'design/stitch/ids.json'
ids = json.load(open(IDS_F, encoding='utf-8'))
PID, DS = ids['projectId'], ids['designSystem']

blocks = re.findall(r'```\n(.*?)```', open('docs/02-stitch-brief-nhan-vien.md', encoding='utf-8').read(), re.S)
chung, man = blocks[0].strip(), dict(zip(MAN, (b.strip() for b in blocks[1:5])))

def canvas():
    p, _ = g['rpc']('tools/call', {'name': 'get_project', 'arguments': {'name': f'projects/{PID}'}}, g['sid'])
    pc = p['result'].get('structuredContent') or json.loads(p['result']['content'][0]['text'])
    return {s['sourceScreen'].split('/')[-1] for s in pc.get('screenInstances', []) if s.get('sourceScreen')}

for ten in chon:
    truoc = canvas()
    try:
        r, _ = g['rpc']('tools/call', {'name': 'generate_screen_from_text', 'arguments': {
            'projectId': PID, 'designSystem': DS, 'deviceType': 'DESKTOP', 'modelId': 'GEMINI_3_8_FLASH',
            'prompt': chung + '\n\n' + man[ten] + '\nHãy tạo màn hình ngay, không hỏi lại.'}}, g['sid'])
        json.dump(r, open(f'design/stitch/_raw_gen_{ten}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        sc = r.get('result', {}).get('structuredContent') or {}
        moi = [s['id'] for c in sc.get('outputComponents', []) for s in (c.get('design') or {}).get('screens', [])]
    except Exception as e:  # Stitch hay ngắt kết nối nhưng vẫn sinh xong phía server
        print(ten, 'ngat ket noi, do canvas:', e, flush=True)
        moi = sorted(canvas() - truoc)
    if not moi:
        print(ten, 'KHONG ra man nao', flush=True); continue
    ids['screens'][ten] = moi[0]
    json.dump(ids, open(IDS_F, 'w', encoding='utf-8'), indent=1)
    print(ten, '->', moi[0], flush=True)
