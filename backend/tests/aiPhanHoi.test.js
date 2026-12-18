// 644 / docs/modules/ai-phan-hoi.md: route phản hồi trợ lý AI — ghi qua ai_phan_hoi_ghi bằng token người dùng, che SĐT; cửa đọc đếm và lọc.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');

const CT = '00000000-0000-4000-8000-000000000001';

async function dung(t, db) {
  const app = express(); app.use(express.json());
  app.use((req, res, next) => { req.db = db; next(); });
  app.use('/ai', require('../src/routes/ai'));
  const may = app.listen(0); t.after(() => may.close());
  const goc = `http://127.0.0.1:${may.address().port}/ai`;
  return {
    post: (body) => fetch(`${goc}/phan-hoi`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }),
    get: (q = `?cong_ty_id=${CT}`) => fetch(`${goc}/phan-hoi${q}`),
  };
}

test('[PH-X6] POST /phan-hoi: gọi ai_phan_hoi_ghi, che SĐT trong câu hỏi và lý do, cắt 300, không nhận người từ body', async (t) => {
  const goi = [];
  const { post } = await dung(t, { rpc: async (ten, p) => (goi.push([ten, p]), { error: null }) });
  const r = await post({ cong_ty_id: CT, loai: 'che', cau_hoi: `Gọi chị Lan 0912345678 ${'x'.repeat(400)}`, ly_do: 'sai số 0987 654 321', cong_cu: ['du_an'],
    nhan_vien_id: 'nguoi-khac' });
  assert.strictEqual(r.status, 204);
  const [ten, p] = goi[0];
  assert.strictEqual(ten, 'ai_phan_hoi_ghi');
  assert.deepStrictEqual(Object.keys(p).sort(), ['p_cau_hoi', 'p_cong_cu', 'p_cong_ty', 'p_loai', 'p_ly_do'], 'không có tham số người');
  assert.ok(p.p_cau_hoi.startsWith('Gọi chị Lan [SĐT]') && p.p_cau_hoi.length === 300, p.p_cau_hoi);
  assert.strictEqual(p.p_ly_do, 'sai số [SĐT]');
  assert.deepStrictEqual([p.p_cong_ty, p.p_loai, p.p_cong_cu], [CT, 'che', ['du_an']]);
});

test('[PH-X6] POST /phan-hoi: đầu vào sai → 400 không gọi CSDL; hàm SQL từ chối → mã lỗi của nó', async (t) => {
  let n = 0;
  const { post } = await dung(t, { rpc: async () => { n += 1; return { error: { code: '42501', message: 'Không thuộc công ty này' } }; } });
  for (const b of [{ cong_ty_id: CT, loai: 'xoa', cau_hoi: 'x' }, { cong_ty_id: CT, loai: 'che', cau_hoi: '  ' }, { cong_ty_id: 'abc', loai: 'che', cau_hoi: 'x' },
    { cong_ty_id: CT, loai: 'che', cau_hoi: 'x', ly_do: 'y'.repeat(301) }]) {
    assert.strictEqual((await post(b)).status, 400, JSON.stringify(b).slice(0, 60));
  }
  assert.strictEqual(n, 0);
  const r = await post({ cong_ty_id: CT, loai: 'khen', cau_hoi: 'Hôm nay tôi cần làm gì?' });
  assert.strictEqual(r.status, 403);
  assert.strictEqual((await r.json()).loi, 'Không thuộc công ty này');
});

// client Supabase giả: ghi lại chuỗi lọc, trả dữ liệu theo bảng
function dbDoc(bang, nhatKy) {
  return { from: (ten) => {
    const q = { ten, loc: [] };
    const chuoi = new Proxy({}, { get: (_o, k) => (k === 'then'
      ? (ok) => { nhatKy.push(q); return ok({ data: [...bang[ten]], error: null }); }
      : (...a) => { q.loc.push([k, ...a]); return chuoi; }) });
    return chuoi;
  } };
}

test('[PH-X7] GET /phan-hoi: đếm theo loại, chỉ liệt kê chê và không thấy nút, kèm lượt lỗi; lọc đúng công ty; không trả tên người', async (t) => {
  const nhatKy = [];
  const bang = {
    ai_phan_hoi: [
      { id: 'a', luc: '2026-12-18T02:00:00Z', loai: 'che', cau_hoi: 'Dự án nào đang trễ?', ly_do: 'thiếu đơn #12', cong_cu: ['du_an'] },
      { id: 'b', luc: '2026-12-18T01:00:00Z', loai: 'khen', cau_hoi: 'Hôm nay tôi cần làm gì?', ly_do: null, cong_cu: [] },
      { id: 'c', luc: '2026-12-17T01:00:00Z', loai: 'khong_thay_nut', cau_hoi: 'Gửi đơn xin nghỉ phép', ly_do: 'gui-don-nghi @ /leave', cong_cu: [] },
    ],
    ai_su_dung: [{ id: 'l1', luc: '2026-12-18T03:00:00Z', cau_hoi: 'câu lỗi', loi: 'Lỗi dịch vụ AI (529).' }],
  };
  const { get } = await dung(t, dbDoc(bang, nhatKy));
  const r = await get();
  assert.strictEqual(r.status, 200);
  const d = await r.json();
  assert.deepStrictEqual(d.dem, { khen: 1, che: 1, khong_thay_nut: 1 });
  assert.deepStrictEqual(d.can_xem.map((x) => x.id), ['a', 'c']);
  assert.deepStrictEqual(d.luot_loi.map((x) => x.id), ['l1']);
  assert.strictEqual(d.da_cat, false);
  for (const q of nhatKy) {
    assert.ok(q.loc.some(([k, cot, gt]) => k === 'eq' && cot === 'cong_ty_id' && gt === CT), `${q.ten}: phải lọc công ty đang chọn`);
    assert.ok(!q.loc.find(([k]) => k === 'select')[1].includes('nhan_vien'), `${q.ten}: không đọc người`);
  }
  assert.strictEqual((await get('')).status, 400, 'thiếu công ty');
});

test('[PH-X7] GET /phan-hoi: quá trần thì báo đã cắt', async (t) => {
  const nhieu = Array.from({ length: 501 }, (_, i) => ({ id: `k${i}`, luc: '2026-12-18T00:00:00Z', loai: 'khen', cau_hoi: 'x', ly_do: null, cong_cu: [] }));
  const { get } = await dung(t, dbDoc({ ai_phan_hoi: nhieu, ai_su_dung: [] }, []));
  const d = await (await get()).json();
  assert.strictEqual(d.da_cat, true);
  assert.strictEqual(d.dem.khen, 500);
});
