// Pipeline theo công ty / khu vực (110): route gửi đúng RPC, dữ liệu sai → 400; chọn pipeline công ty dùng không trộn công ty khác.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const banGhi = require('../src/routes/banGhi');
const caiDat = require('../src/routes/caiDatModule');

const CT = '10000000-0000-0000-0000-000000000001';
const CT2 = '10000000-0000-0000-0000-000000000002';
const MD = '30000000-0000-0000-0000-000000000003';
const ID = '40000000-0000-0000-0000-000000000004';
const KV = '50000000-0000-0000-0000-000000000005';

function mo(t) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: ID }; } }; next(); });
  app.use('/c', caiDat);
  const may = app.listen(0);
  t.after(() => may.close());
  const goc = `http://127.0.0.1:${may.address().port}`;
  const gui = (pt, duong, body) => fetch(goc + duong, { method: pt, headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
  return { goi, gui };
}

test('tạo pipeline: gọi tao_pipeline; thiếu công ty → 400', async (t) => {
  const { goi, gui } = mo(t);
  const r = await gui('POST', '/c/pipeline', { module_id: MD, cong_ty_id: CT, khu_vuc_id: KV });
  assert.strictEqual(r.status, 201);
  assert.deepStrictEqual(goi.at(-1), ['tao_pipeline', { p_module: MD, p_cong_ty: CT, p_khu_vuc: KV, p_ten: null, p_phan_loai: null }]);
  assert.strictEqual((await gui('POST', '/c/pipeline', { module_id: MD })).status, 400);
  // 292: pipeline theo phân loại
  assert.strictEqual((await gui('POST', '/c/pipeline', { module_id: MD, cong_ty_id: CT, phan_loai: ' Tủ bếp ' })).status, 201);
  assert.strictEqual(goi.at(-1)[1].p_phan_loai, 'Tủ bếp');
  assert.strictEqual((await gui('POST', '/c/pipeline', { module_id: MD, cong_ty_id: CT, phan_loai: '' })).status, 400);
});

test('sửa pipeline: gọi luu_pipeline; mã chuẩn sai → 400', async (t) => {
  const { goi, gui } = mo(t);
  const buoc = [{ ten: 'Tiếp nhận', loai: 'bat_dau', nhom: 'lead', ma_chuan: 'tiep_nhan' }];
  assert.strictEqual((await gui('PUT', `/c/pipeline/${ID}`, { ten: 'Q2', buoc })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_pipeline', { p_pipeline: ID, p_ten: 'Q2', p_buoc: buoc }]);
  assert.strictEqual((await gui('PUT', `/c/pipeline/${ID}`, { buoc: [{ ...buoc[0], ma_chuan: 'Tiếp nhận' }] })).status, 400);
  assert.strictEqual((await gui('PUT', '/c/pipeline/x', { buoc })).status, 404);
});

test('pipeline công ty dùng: chung trước, pipeline riêng công ty thay mặc định, bỏ pipeline công ty khác', () => {
  const md = { id: 'md', ten: 'Mặc định', cong_ty_id: null, khu_vuc_id: null, dang_hoat_dong: true };
  const q2 = { id: 'q2', ten: 'Q2', cong_ty_id: CT, khu_vuc_id: KV, dang_hoat_dong: true };
  const khac = { id: 'khac', ten: 'Khác', cong_ty_id: CT2, khu_vuc_id: null, dang_hoat_dong: true };
  assert.deepStrictEqual(banGhi.pipelineCuaCongTy([q2, md, khac], CT).map((p) => p.id), ['md', 'q2']);
  assert.deepStrictEqual(banGhi.pipelineCuaCongTy([q2, md, khac], CT2).map((p) => p.id), ['khac']);
  const chungCt = { id: 'ct', ten: 'Chung A', cong_ty_id: CT, khu_vuc_id: null, dang_hoat_dong: true };
  assert.deepStrictEqual(banGhi.pipelineCuaCongTy([md, q2, chungCt], CT).map((p) => p.id), ['ct', 'q2']);
});
