"""Gọi Stitch MCP qua HTTP (JSON-RPC) bằng key trong ~/.claude.json — không in key.
python -I scripts/stitch.py list
python -I scripts/stitch.py call <tool> '<json args>'
"""
import json, os, sys, urllib.request

cfg = json.load(open(os.path.expanduser('~/.claude.json'), encoding='utf-8'))
srv = cfg['projects']['C:/Projects/Quanlycongviec-2']['mcpServers']['stitch']
URL, HDR = srv['url'], srv.get('headers', {})

def rpc(method, params=None, sid=None, _id=[0]):
    _id[0] += 1
    body = {'jsonrpc': '2.0', 'id': _id[0], 'method': method}
    if params is not None:
        body['params'] = params
    h = {**HDR, 'Content-Type': 'application/json', 'Accept': 'application/json, text/event-stream'}
    if sid:
        h['Mcp-Session-Id'] = sid
    req = urllib.request.Request(URL, json.dumps(body).encode(), h)
    with urllib.request.urlopen(req, timeout=600) as r:
        sid = r.headers.get('Mcp-Session-Id') or sid
        raw = r.read().decode('utf-8')
    if raw.lstrip().startswith('{'):
        return json.loads(raw), sid
    # text/event-stream: lấy dòng data cuối có kết quả
    out = [json.loads(l[5:]) for l in raw.splitlines() if l.startswith('data:') and l[5:].strip()]
    return (out[-1] if out else {}), sid

init, sid = rpc('initialize', {'protocolVersion': '2025-03-26', 'capabilities': {},
                               'clientInfo': {'name': 'cli', 'version': '1'}})
try:
    rpc('notifications/initialized', sid=sid)
except Exception:
    pass

if sys.argv[1] == 'list':
    res, _ = rpc('tools/list', {}, sid)
    for t in res.get('result', {}).get('tools', []):
        props = t.get('inputSchema', {}).get('properties', {})
        req = t.get('inputSchema', {}).get('required', [])
        print(f"- {t['name']}({', '.join(k + ('*' if k in req else '') for k in props)})")
        print('    ' + (t.get('description') or '').strip().replace('\n', ' ')[:300])
else:
    res, _ = rpc('tools/call', {'name': sys.argv[2], 'arguments': json.loads(sys.argv[3] if len(sys.argv) > 3 else '{}')}, sid)
    sys.stdout.reconfigure(encoding='utf-8')
    print(json.dumps(res, ensure_ascii=False, indent=1))
