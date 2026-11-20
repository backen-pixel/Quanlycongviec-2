// T-454 K4 — Bước 1 Móng — ADR-QLCV2-02 §5.1: đổi ma trận quyền phải kèm lý do, truyền xuống hàm SQL; đọc lịch sử phiên bản.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const phanQuyen = require('../src/routes/phanQuyen');
const { doiLoi } = require('../src/helpers/loiSupabase');

const HST = '30000000-0000-0000-0000-000000000001';
const PB = '40000000-0000-0000-0000-000000000001';
const R = '67b00000-0000-4000-8000-000000000001';   // K7b: cửa ghi chuẩn đòi request_id + version

async function moMay(t, rpc) {
  const goi = [];
  const db = { rpc: async (ten, tham) => { goi.push([ten, tham]); return rpc(ten, tham); }, from: () => ({ select: () => ({ eq: () => ({ eq: () => ({ maybeSingle: async () => ({ data: null }) }) }) }) }) };
  const app = express();
  app.use(express.json());
  app.use((req, _res, next) => { req.db = db; next(); });
  app.use('/api/phan-quyen', phanQuyen);
  const may = app.listen(0);
  t.after(() => may.close());
  return { url: `http://127.0.0.1:${may.address().port}/api/phan-quyen`, goi };
}
const gui = (url, method, body) => fetch(url, { method, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });

test('PUT quyen: thiếu / ngắn lý do → 400, không gọi hàm SQL', async (t) => {
  const { url, goi } = await moMay(t, async () => ({ data: null }));
  for (const body of [{ quyen: {} }, { quyen: {}, ly_do: 'abc' }, { quyen: {}, ly_do: '    ' }]) {
    const r = await gui(`${url}/${HST}/nhan_su/quyen`, 'PUT', body);
    assert.strictEqual(r.status, 400);
    assert.match((await r.json()).loi, /lý do/);
  }
  assert.strictEqual(goi.length, 0);
});

test('PUT quyen: có lý do → truyền p_ly_do xuống dat_quyen_vai_tro', async (t) => {
  const { url, goi } = await moMay(t, async () => ({ data: null }));
  const r = await gui(`${url}/${HST}/nhan_su/quyen`, 'PUT', { quyen: { 'nhan_vien.xem': 'cong_ty' }, ly_do: '  Mở quyền xem cho nhân sự  ', request_id: R, version: 3 });
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(goi, [['dat_quyen_vai_tro', { p_request_id: R, p_hst: HST, p_version: 3, p_ma: 'nhan_su', p_quyen: { 'nhan_vien.xem': 'cong_ty' }, p_ly_do: 'Mở quyền xem cho nhân sự' }]]);
});

test('PATCH / DELETE / POST vai trò: bắt lý do và truyền xuống', async (t) => {
  const { url, goi } = await moMay(t, async () => ({ data: null }));
  assert.strictEqual((await gui(`${url}/${HST}/ke_toan`, 'PATCH', { ten: 'Kế toán' })).status, 400);
  assert.strictEqual((await gui(`${url}/${HST}/ke_toan`, 'DELETE')).status, 400);
  assert.strictEqual((await gui(`${url}/${HST}`, 'POST', { ma: 'ke_toan', ten: 'Kế toán' })).status, 400);
  assert.strictEqual(goi.length, 0);
  assert.strictEqual((await gui(`${url}/${HST}/ke_toan`, 'PATCH', { ten: 'Kế toán', ly_do: 'Đổi tên cho đúng', request_id: R, version: 1 })).status, 200);
  assert.strictEqual((await gui(`${url}/${HST}/ke_toan`, 'DELETE', { ly_do: 'Không còn dùng nữa', request_id: R, version: 1 })).status, 200);
  assert.strictEqual((await gui(`${url}/${HST}`, 'POST', { ma: 'ke_toan', ten: 'Kế toán', ly_do: 'Thêm vai trò mới', request_id: R, version: 1 })).status, 201);
  assert.deepStrictEqual(goi.map((g) => [g[0], g[1].p_ly_do]), [['luu_vai_tro', 'Đổi tên cho đúng'], ['xoa_vai_tro', 'Không còn dùng nữa'], ['luu_vai_tro', 'Thêm vai trò mới']]);
});

test('GET lich-su / phien-ban: gọi hàm đọc, gộp tổng; lỗi 42501 → 403', async (t) => {
  const { url, goi } = await moMay(t, async (ten) => (ten === 'lich_su_ma_tran'
    ? { data: [{ id: PB, so_phien_ban: 2, ly_do: 'x', tong: 2 }, { id: PB, so_phien_ban: 1, ly_do: 'y', tong: 2 }] }
    : { data: null, error: { code: '42501', message: 'Chỉ quản trị hệ sinh thái mới quản lý được vai trò' } }));
  const r = await gui(`${url}/${HST}/lich-su?trang=2&so_dong=5`, 'GET');
  assert.strictEqual(r.status, 200);
  const j = await r.json();
  assert.strictEqual(j.tong, 2);
  assert.strictEqual(j.phien_ban.length, 2);
  assert.ok(!('tong' in j.phien_ban[0]));
  assert.deepStrictEqual(goi[0], ['lich_su_ma_tran', { p_hst: HST, p_trang: 2, p_so_dong: 5 }]);
  assert.strictEqual((await gui(`${url}/${HST}/lich-su?so_dong=0`, 'GET')).status, 400);
  assert.strictEqual((await gui(`${url}/phien-ban/${PB}`, 'GET')).status, 403);
});

test('doiLoi: 22023 (thiếu lý do từ hàm SQL) → 400 giữ câu tiếng Việt', () => {
  assert.deepStrictEqual(doiLoi({ code: '22023', message: 'Đổi ma trận quyền phải ghi lý do (từ 5 ký tự)' }), { status: 400, loi: 'Đổi ma trận quyền phải ghi lý do (từ 5 ký tự)', ma: 'DAU_VAO_SAI' });
});
