// Khối Tệp + Việc (060, 061): route gọi đúng hàm SQL, chặn dữ liệu sai ở cửa vào, xoá tệp thì xoá cả đối tượng kho.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const khoi = require('../src/routes/banGhiKhoi');

const ID = '10000000-0000-0000-0000-000000000001';
const VIEC = '20000000-0000-0000-0000-000000000002';

async function mo(t) {
  const goi = [];
  const xoaKho = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => {
    req.db = {
      rpc: async (ten, p) => { goi.push([ten, p]); return { data: ten === 'xoa_tep_ban_ghi' ? `${ID}/x/a.pdf` : ten.startsWith('ds_') ? [] : 'moi' }; },
      storage: { from: (kho) => ({ remove: async (ds) => { xoaKho.push([kho, ds]); return {}; },
        // 488: tệp tên "gia" là tệp đổi đuôi (nội dung chữ); còn lại là PDF / ZIP thật
        download: async (d) => ({ data: new Blob([d.includes('gia') ? 'chu thuong' : d.endsWith('.xlsx') ? 'PK' : '%PDF-1.4']) }) }) },
    };
    next();
  });
  app.use('/b', khoi);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}/b`;
  const gui = (duong, method = 'GET', body) => fetch(url + duong, { method, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });
  return { goi, xoaKho, gui };
}

test('Tệp: liệt kê, ghi, xoá kèm đối tượng kho; id sai → 404', async (t) => {
  const { goi, xoaKho, gui } = await mo(t);
  assert.strictEqual((await gui(`/${ID}/tep`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['ds_tep_ban_ghi', { p_ban_ghi: ID }]);
  assert.strictEqual((await gui(`/${ID}/tep`, 'POST', { duong: `${ID}/x/a.pdf`, ten: ' a.pdf ' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['them_tep_ban_ghi', { p_ban_ghi: ID, p_duong: `${ID}/x/a.pdf`, p_ten: 'a.pdf', p_ghi_chu: null, p_nhom: null, p_viec: null }]);
  // 240: tệp gắn việc
  assert.strictEqual((await gui(`/${ID}/tep`, 'POST', { duong: `${ID}/x/a.pdf`, ten: 'a.pdf', viec_id: VIEC })).status, 201);
  assert.strictEqual(goi.at(-1)[1].p_viec, VIEC);
  // 488: minh chứng kiểm đầu tệp — .xlsx thật qua; .xlsx nội dung chữ bị từ chối, xoá khỏi kho, không ghi dòng; đuôi không kiểm được (csv) qua
  assert.strictEqual((await gui(`/${ID}/tep`, 'POST', { duong: `${ID}/x/bg.xlsx`, ten: 'bg.xlsx', viec_id: VIEC })).status, 201);
  const soGoi = goi.length;
  const r = await gui(`/${ID}/tep`, 'POST', { duong: `${ID}/x/gia.xlsx`, ten: 'gia.xlsx', viec_id: VIEC });
  assert.strictEqual(r.status, 400);
  assert.match((await r.json()).loi, /không đúng định dạng/);
  assert.deepStrictEqual(xoaKho.pop(), ['ban_ghi', [`${ID}/x/gia.xlsx`]]);
  assert.strictEqual(goi.length, soGoi, 'không gọi them_tep_ban_ghi');
  assert.strictEqual((await gui(`/${ID}/tep`, 'POST', { duong: `${ID}/x/gia.csv`, ten: 'gia.csv', viec_id: VIEC })).status, 201);
  assert.strictEqual((await gui(`/${ID}/tep`, 'POST', { duong: `${ID}/x/gia.xlsx`, ten: 'gia.xlsx' })).status, 201, 'tệp không gắn việc: không kiểm');
  assert.strictEqual((await gui(`/${ID}/tep`, 'POST', { duong: 'x', ten: 'a', viec_id: 'x' })).status, 400);
  assert.strictEqual((await gui(`/${ID}/tep`, 'POST', { duong: 'x', ten: 'a', la: 1 })).status, 400);
  // 220: nhóm tệp
  assert.strictEqual((await gui(`/${ID}/tep`, 'POST', { duong: `${ID}/x/a.pdf`, ten: 'a.pdf', nhom: 'hop_dong' })).status, 201);
  assert.strictEqual(goi.at(-1)[1].p_nhom, 'hop_dong');
  assert.strictEqual((await gui(`/${ID}/tep`, 'POST', { duong: 'x', ten: 'a', nhom: 'la' })).status, 400);
  assert.strictEqual((await gui(`/${ID}/tep/${VIEC}`, 'PATCH', { nhom: 'ban_ve' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['sua_tep_ban_ghi', { p_id: VIEC, p_du_lieu: { nhom: 'ban_ve' } }]);
  assert.strictEqual((await gui(`/${ID}/tep/${VIEC}`, 'PATCH', { ghi_chu: null })).status, 200);
  assert.strictEqual((await gui(`/${ID}/tep/${VIEC}`, 'PATCH', {})).status, 400);
  // 273: chia sẻ tệp CRM sang xưởng; thẻ SX đọc tệp đã chia sẻ
  assert.strictEqual((await gui(`/${ID}/tep/${VIEC}/chia-se`, 'PUT', { chia_se: true })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['chia_se_tep', { p_id: VIEC, p_chia_se: true }]);
  assert.strictEqual((await gui(`/${ID}/tep/${VIEC}/chia-se`, 'PUT', { chia_se: 'co' })).status, 400);
  assert.strictEqual((await gui(`/${ID}/tep-crm`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['tep_tu_crm', { p_the: ID }]);
  assert.strictEqual((await gui(`/${ID}/tep/${VIEC}`, 'PATCH', { nhom: 'la' })).status, 400);
  assert.strictEqual((await gui(`/${ID}/tep/${VIEC}`, 'PATCH', { ten: 'x' })).status, 400);
  assert.strictEqual((await gui(`/${ID}/tep/${VIEC}`, 'DELETE')).status, 200);
  assert.deepStrictEqual(xoaKho, [['ban_ghi', [`${ID}/x/a.pdf`]]]);
  assert.strictEqual((await gui('/khong/tep')).status, 404);
});

test('Việc: thêm cần tên, sửa từng phần, checklist hợp lệ, xoá', async (t) => {
  const { goi, gui } = await mo(t);
  assert.strictEqual((await gui(`/${ID}/viec`, 'POST', { han: '2026-12-01' })).status, 400);
  assert.strictEqual((await gui(`/${ID}/viec`, 'POST', { tieu_de: 'Đo', han: '2026-12-01' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['luu_viec_ban_ghi', { p_ban_ghi: ID, p_id: null, p_du_lieu: { tieu_de: 'Đo', han: '2026-12-01' } }]);
  assert.strictEqual((await gui(`/${ID}/viec/${VIEC}`, 'PATCH', { xong: true })).status, 200);
  assert.deepStrictEqual(goi.at(-1)[1].p_du_lieu, { xong: true });
  assert.strictEqual((await gui(`/${ID}/viec/${VIEC}`, 'PATCH', { uu_tien: 'cao' })).status, 200);   // 215
  assert.deepStrictEqual(goi.at(-1)[1].p_du_lieu, { uu_tien: 'cao' });
  const saiUuTien = await gui(`/${ID}/viec/${VIEC}`, 'PATCH', { uu_tien: 'gap' });
  assert.strictEqual(saiUuTien.status, 400);
  assert.strictEqual((await saiUuTien.json()).loi, 'Ưu tiên không hợp lệ');
  assert.strictEqual((await gui(`/${ID}/viec/${VIEC}`, 'PATCH', {})).status, 400);
  assert.strictEqual((await gui(`/${ID}/viec/${VIEC}`, 'PATCH', { checklist: [{ ten: '', xong: false }] })).status, 400);
  assert.strictEqual((await gui(`/${ID}/viec/${VIEC}`, 'DELETE')).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['xoa_viec_ban_ghi', { p_id: VIEC }]);
});

test('Việc 240: giờ hạn, giám sát, minh chứng, người cùng làm, checklist chi tiết, việc chặn, xếp thứ tự', async (t) => {
  const { goi, gui } = await mo(t);
  const body = { han_gio: '17:30', giam_sat_id: ID, can_minh_chung: true, ket_qua: 'Đã đo', danh_gia: 'du', nguoi_cung: [ID],
    khoi_phuc_checklist: true, checklist: [{ ten: 'Đo', xong: false, nguoi_id: ID, ghi_chu: 'gọi trước' }] };
  assert.strictEqual((await gui(`/${ID}/viec/${VIEC}`, 'PATCH', body)).status, 200);
  assert.deepStrictEqual(goi.at(-1)[1].p_du_lieu, body);
  for (const sai of [{ han_gio: '25:00' }, { han_gio: '9:00' }, { danh_gia: 'tot' }, { nguoi_cung: ['x'] }, { khoi_phuc_checklist: false },
    { checklist: [{ ten: 'a', xong: false, nguoi_id: 'x' }] }, { giam_sat_id: 'x' }]) {
    assert.strictEqual((await gui(`/${ID}/viec/${VIEC}`, 'PATCH', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await gui(`/${ID}/viec-chan?buoc_id=${VIEC}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['viec_chan', { p_ban_ghi: ID, p_buoc: VIEC }]);
  assert.strictEqual((await gui(`/${ID}/viec-chan`)).status, 400);
  assert.strictEqual((await gui(`/${ID}/viec-thu-tu`, 'PUT', { ids: [VIEC, ID] })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['xep_viec', { p_ban_ghi: ID, p_ids: [VIEC, ID] }]);
  assert.strictEqual((await gui(`/${ID}/viec-thu-tu`, 'PUT', { ids: [] })).status, 400);
  assert.strictEqual((await gui(`/${ID}/viec-thu-tu`, 'PUT', { ids: ['x'] })).status, 400);
});

test('Việc 242: câu trả lời form, mục checklist có ưu tiên + tệp', async (t) => {
  const { goi, gui } = await mo(t);
  const body = { form_du_lieu: { dia_chi: '12 Lê Lợi', loai: { chon: 'khac', khac: 'Xưởng' }, anh: [VIEC] },
    checklist: [{ ten: 'Đo', xong: false, uu_tien: 'cao', tep: [VIEC] }] };
  assert.strictEqual((await gui(`/${ID}/viec/${VIEC}`, 'PATCH', body)).status, 200);
  assert.deepStrictEqual(goi.at(-1)[1].p_du_lieu, body);
  for (const sai of [{ form_du_lieu: ['x'] }, { form_du_lieu: 'x' }, { checklist: [{ ten: 'a', xong: false, uu_tien: 'gap' }] },
    { checklist: [{ ten: 'a', xong: false, tep: ['x'] }] }]) {
    assert.strictEqual((await gui(`/${ID}/viec/${VIEC}`, 'PATCH', sai)).status, 400, JSON.stringify(sai));
  }
});

test('Bình luận 243: gửi kèm trả lời / riêng tư, cảm xúc, đã xem; chặn dữ liệu sai', async (t) => {
  const { goi, gui } = await mo(t);
  assert.strictEqual((await gui(`/${ID}/binh-luan/gui`, 'POST', { noi_dung: ' Chào ', tra_loi_id: VIEC, rieng: true })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['binh_luan_ban_ghi', { p_id: ID, p_noi_dung: 'Chào', p_nhac: [], p_loai: 'ghi_chu', p_ket_qua: null, p_tep: [],
    p_tat_ca: false, p_tra_loi: VIEC, p_rieng: true }]);
  assert.strictEqual((await gui(`/${ID}/binh-luan/gui`, 'POST', { noi_dung: 'a' })).status, 201);
  assert.strictEqual(goi.at(-1)[1].p_tra_loi, null);
  assert.strictEqual(goi.at(-1)[1].p_rieng, false);
  for (const sai of [{ noi_dung: ' ' }, { noi_dung: 'a', tra_loi_id: 'x' }, { noi_dung: 'a', rieng: 'co' }, { noi_dung: 'a', la: 1 }]) {
    assert.strictEqual((await gui(`/${ID}/binh-luan/gui`, 'POST', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await gui(`/${ID}/binh-luan/${VIEC}/cam-xuc`, 'POST', { cam_xuc: 'tim' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['cam_xuc_binh_luan', { p_bl: VIEC, p_cam_xuc: 'tim' }]);
  assert.strictEqual((await gui(`/${ID}/binh-luan/${VIEC}/cam-xuc`, 'POST', { cam_xuc: 'gian' })).status, 400);
  assert.strictEqual((await gui(`/${ID}/binh-luan/x/cam-xuc`, 'POST', { cam_xuc: 'tim' })).status, 404);
  assert.strictEqual((await gui(`/${ID}/binh-luan/da-xem`, 'POST')).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['da_xem_binh_luan', { p_ban_ghi: ID }]);
  assert.strictEqual((await gui('/x/binh-luan/da-xem', 'POST')).status, 404);
});
