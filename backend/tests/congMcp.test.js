// Cổng MCP: danh mục công cụ, chọn công ty, ghi sổ mỗi lượt gọi, 401 có chỉ đường OAuth, metadata tài nguyên.
const test = require('node:test');
const assert = require('node:assert');
const app = require('../src/server');
const { goiCongCu, CONG_CU } = require('../src/mcp/congMcp');
const { claims } = require('../src/middleware/auth');
const ghiSo = require('../src/ai/ghiSo');

function dbGia({ congTy, aiBatDauLoi } = {}) {
  const goi = [];
  const chuoi = { select: () => chuoi, eq: () => chuoi, order: async () => ({ data: congTy }) };
  return {
    goi,
    from: () => chuoi,
    rpc: async (ten, p) => {
      goi.push([ten, p]);
      if (ten === 'ai_bat_dau') return aiBatDauLoi ? { error: { message: aiBatDauLoi } } : { data: { nhan_vien_id: 'nv1', cong_ty: 'Phúc Đạt' } };
      if (ten === 'so_du_phep') return { data: { con_lai: 7 } };
      if (ten === 'ds_cho_duyet') return { data: [
        { id: 'r1', cong_ty_id: 'c1', tieu_de: 'Gọi lại anh Nam 0903 123 456' },
        { id: 'r2', cong_ty_id: 'c2', tieu_de: 'Việc của công ty khác' },
      ] };
      return { data: null };
    },
  };
}
const HAI_CONG_TY = [
  { id: 'c1', ma: 'PD', ten: 'Công ty Nhôm Kính Phúc Đạt', ai_bat: true },
  { id: 'c2', ma: 'VPT', ten: 'Công ty TNHH Bếp Vạn Phú Thành', ai_bat: true },
];

test('danh mục: chỉ đọc, có ds_cong_ty + chi_tiet_viec, bỏ viec_dang_mo, công cụ theo công ty nhận tham số cong_ty', () => {
  const ten = CONG_CU.map((c) => c.name);
  assert.ok(ten.includes('ds_cong_ty') && ten.includes('chi_tiet_viec') && ten.includes('tim_nhan_vien'));
  assert.ok(!ten.includes('viec_dang_mo'));
  for (const c of CONG_CU) {
    assert.strictEqual(c.input_schema.additionalProperties, false, c.name);
    if (!['ds_cong_ty', 'chi_tiet_viec'].includes(c.name)) assert.ok(c.input_schema.properties.cong_ty, c.name);
  }
});

const sổ = [];
ghiSo.nho.quanTri = () => ({ rpc: async (t, p) => { sổ.push([t, p]); return { data: null }; } });

test('thuộc nhiều công ty mà không nêu → báo chọn; nêu tên không dấu vẫn khớp; ghi sổ mcp + id ứng dụng', async () => {
  let db = dbGia({ congTy: HAI_CONG_TY });
  const k1 = await goiCongCu({ db, mayKhach: 'abcdef12-3456' }, 'phep_cua_toi', {});
  assert.match(k1.loi, /nhiều công ty bật AI.*Phúc Đạt.*Vạn Phú Thành/);

  db = dbGia({ congTy: HAI_CONG_TY });
  const k2 = await goiCongCu({ db, mayKhach: 'abcdef12-3456' }, 'phep_cua_toi', { cong_ty: 'van phu thanh' });
  assert.strictEqual(k2.text, '{"con_lai":7}');
  assert.deepStrictEqual(db.goi.find(([t]) => t === 'ai_bat_dau')[1], { p_cong_ty: 'c2' });
  assert.ok(!db.goi.some(([t]) => t === 'ai_ghi_su_dung'), 'không ghi sổ bằng token người dùng (583)');
  const so = sổ.find(([t]) => t === 'ai_ghi_su_dung')[1];
  assert.deepStrictEqual([so.p_cong_ty, so.p_nhan_vien], ['c2', 'nv1'], 'người + công ty lấy từ ai_bat_dau');
  assert.strictEqual(so.p_mo_hinh, 'mcp:abcdef12');
  assert.deepStrictEqual(so.p_cong_cu, ['phep_cua_toi']);
  assert.strictEqual(so.p_vao + so.p_ra, 0);
});

test('việc chờ duyệt: chỉ công ty đã chọn (công ty kia có thể tắt AI), SĐT trong tiêu đề bị che', async () => {
  const k = await goiCongCu({ db: dbGia({ congTy: HAI_CONG_TY }) }, 'viec_cho_toi_duyet', { cong_ty: 'phuc dat' });
  assert.match(k.text, /"r1"/);
  assert.doesNotMatch(k.text, /"r2"|công ty khác/);
  assert.match(k.text, /\[SĐT\]/);
  assert.doesNotMatch(k.text, /0903/);
});

test('công ty tắt AI / hết hạn mức → trả lỗi của DB, không chạy công cụ; tham số sai bị chặn', async () => {
  const db = dbGia({ congTy: HAI_CONG_TY.slice(0, 1), aiBatDauLoi: 'Công ty chưa bật trợ lý AI' });
  const k = await goiCongCu({ db }, 'phep_cua_toi', {});
  assert.strictEqual(k.loi, 'Công ty chưa bật trợ lý AI');
  assert.ok(!db.goi.some(([t]) => t === 'so_du_phep'));
  assert.match((await goiCongCu({ db }, 'lich_vang', { tu: '1/11/2026', den: 'x' })).loi, /Tham số không hợp lệ/);
  assert.match((await goiCongCu({ db }, 'xoa_het', {})).loi, /Không có công cụ/);
});

test('claims đọc client_id của token OAuth', () => {
  const tok = (p) => `x.${Buffer.from(JSON.stringify(p)).toString('base64url')}.y`;
  assert.strictEqual(claims(tok({ sub: 'u', client_id: 'c-1' })).client_id, 'c-1');
  assert.strictEqual(claims(tok({ sub: 'u' })).client_id, undefined);
  assert.deepStrictEqual(claims('rac'), {});
});

test('HTTP: token ứng dụng ngoài (có client_id) bị chặn 403 ở API web — kể cả API đồng ý OAuth và đổi mật khẩu', async (t) => {
  const may = app.listen(0);
  t.after(() => may.close());
  const goc = `http://127.0.0.1:${may.address().port}`;
  const tok = `x.${Buffer.from(JSON.stringify({ sub: 'u', role: 'authenticated', client_id: 'c0ffee00-0000-0000-0000-000000000001' })).toString('base64url')}.y`;
  for (const [method, duong] of [['GET', '/api/oauth/ket-noi'], ['POST', '/api/oauth/uy-quyen/abc'], ['POST', '/api/auth/doi-mat-khau'], ['GET', '/api/nhan-vien']]) {
    const r = await fetch(`${goc}${duong}`, { method, headers: { Authorization: `Bearer ${tok}`, 'Content-Type': 'application/json' }, body: method === 'POST' ? '{}' : undefined });
    assert.strictEqual(r.status, 403, `${method} ${duong}`);
  }
  const r = await fetch(`${goc}/api/auth/dat-lai-mat-khau`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ token: tok, password: 'MatKhau@Moi123' }) });
  assert.strictEqual(r.status, 403, 'POST /api/auth/dat-lai-mat-khau (token trong body)');
});

test('HTTP: /mcp chưa đăng nhập → 401 + WWW-Authenticate chỉ tới metadata; metadata trỏ máy chủ uỷ quyền Supabase', async (t) => {
  const may = app.listen(0);
  t.after(() => may.close());
  const goc = `http://127.0.0.1:${may.address().port}`;
  const r = await fetch(`${goc}/mcp`, { method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json, text/event-stream' },
    body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'tools/list' }) });
  assert.strictEqual(r.status, 401);
  assert.match(r.headers.get('www-authenticate'), /^Bearer resource_metadata=".+\/\.well-known\/oauth-protected-resource\/mcp"$/);
  const m = await (await fetch(`${goc}/.well-known/oauth-protected-resource/mcp`)).json();
  assert.strictEqual(m.resource, `${goc}/mcp`);
  assert.match(m.authorization_servers[0], /\/auth\/v1$/);
  assert.strictEqual((await fetch(`${goc}/mcp`)).status, 405);
});

test('583-1: MCP thiếu khoá ghi sổ hoặc lượt trước ghi lỗi → không chạy công cụ, trả lỗi (không có lượt ngoài hạn mức)', async () => {
  const quanTriCu = ghiSo.nho.quanTri;
  try {
    ghiSo.nho.quanTri = () => { throw new Error('Thiếu SUPABASE_SECRET_KEY'); };
    const db = dbGia({ congTy: HAI_CONG_TY });
    const log = console.warn; console.warn = () => {};
    let k; try { k = await goiCongCu({ db }, 'phep_cua_toi', { cong_ty: 'phuc dat' }); } finally { console.warn = log; }
    assert.match(k.loi, /chưa cấu hình ghi sổ/);
    assert.ok(!db.goi.some(([t]) => t === 'so_du_phep'), 'công cụ không được chạy');
  } finally { ghiSo.nho.quanTri = quanTriCu; }
});
