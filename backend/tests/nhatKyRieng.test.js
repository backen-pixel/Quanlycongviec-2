// 586: GET /nhat-ky/tien và /nhat-ky/ca-nhan (chỉ quản trị HST, phân trang, 400 tham số sai); /ban-ghi/:id/khach trả trung_voi_doi_tac_id + an_danh_luc.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const nhatKy = require('../src/routes/nhatKy');
const banGhi = require('../src/routes/banGhi');

const NV = '20000000-0000-0000-0000-0000000058a1';
const BG = '90000000-0000-0000-0000-0000000058a1';
const DONG = [{ id: 2, nhan_vien_id: NV, nguoi_nv: NV, cot: 'so_tai_khoan', truoc: '****1234', sau: '****5678', luc: '2026-11-20T00:00:00Z' }];

async function moMay(t, { quanTri = true } = {}) {
  const ghi = { goi: [], range: null, eq: [], cot: null };
  const app = express();
  app.use((req, _r, next) => {
    req.db = {
      rpc: async (ten) => { ghi.goi.push(ten); return { data: quanTri ? ['h1'] : [], error: null }; },
      from: (bang) => {
        const q = {
          select: (cot) => { (ghi.tat ||= []).push(cot); if (!ghi.bang) { ghi.cot = cot; ghi.bang = bang; } return q; },
          eq: (k, v) => { ghi.eq.push([k, v]); return q; },
          in: async () => ({ data: [{ id: NV, ho_ten: 'An', ma_nv: 'NV1' }], error: null }),
          order: () => q,
          range: async (a, b) => { ghi.range = [a, b]; return { data: DONG, count: 41, error: null }; },
          maybeSingle: async () => (bang === 'ban_ghi' ? { data: { doi_tac_id: NV }, error: null } : { data: { id: NV, trung_voi_doi_tac_id: NV, an_danh_luc: null }, error: null }),
        };
        return q;
      },
    };
    next();
  });
  app.use('/', nhatKy);
  app.use('/b', banGhi);
  const may = app.listen(0);
  t.after(() => may.close());
  return { url: `http://127.0.0.1:${may.address().port}`, ghi };
}

for (const [duong, bang] of [['tien', 'nhat_ky_tien'], ['ca-nhan', 'nhat_ky_ca_nhan']]) {
  test(`GET /nhat-ky/${duong}: quản trị HST đọc được, phân trang + lọc người`, async (t) => {
    const { url, ghi } = await moMay(t);
    const r = await fetch(`${url}/nhat-ky/${duong}?nhan_vien_id=${NV}&trang=3&so_dong=10`);
    assert.strictEqual(r.status, 200);
    const j = await r.json();
    assert.strictEqual(j.tong, 41); assert.strictEqual(j.trang, 3); assert.strictEqual(j.so_dong, 10);
    assert.strictEqual(j.du_lieu[0].doi_tuong, 'An (NV1)');
    assert.deepStrictEqual(ghi.range, [20, 29]);
    assert.strictEqual(ghi.bang, bang);
    assert.deepStrictEqual(ghi.eq, [['nhan_vien_id', NV]]);
    if (duong === 'tien') assert.strictEqual(j.du_lieu[0].truoc, '****1234');   // giữ nguyên bản đã che, không mở thêm
  });
  test(`GET /nhat-ky/${duong}: người thường → 403 và KHÔNG đọc bảng`, async (t) => {
    const { url, ghi } = await moMay(t, { quanTri: false });
    const r = await fetch(`${url}/nhat-ky/${duong}`);
    assert.strictEqual(r.status, 403);
    assert.strictEqual((await r.json()).loi, 'Chỉ quản trị hệ sinh thái');
    assert.strictEqual(ghi.bang, undefined);
  });
  test(`GET /nhat-ky/${duong}: tham số sai → 400`, async (t) => {
    const { url } = await moMay(t);
    for (const qs of ['nhan_vien_id=rac', 'so_dong=7', 'trang=0', 'trang=abc']) assert.strictEqual((await fetch(`${url}/nhat-ky/${duong}?${qs}`)).status, 400, qs);
  });
}

test('GET /ban-ghi/:id/khach: select có trung_voi_doi_tac_id + an_danh_luc', async (t) => {
  const { url, ghi } = await moMay(t);
  const r = await fetch(`${url}/b/${BG}/khach`);
  assert.strictEqual(r.status, 200);
  assert.match(ghi.tat.at(-1), /trung_voi_doi_tac_id/);
  assert.match(ghi.tat.at(-1), /an_danh_luc/);
  assert.ok(!/doi_tac\(/.test(ghi.tat.at(-1)), 'không join đọc khách kia');
});
