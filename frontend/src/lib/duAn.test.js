// Chạy: node --test frontend/src/lib/duAn.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { CHANG_DU_AN, LOC_TRONG, NHOM_HAN, chang7Cua, changCua, dangChay, demChang, demDuBao, duongMo, gomNhom, khopDanhSach, khopNen, nhanCanXuLy,
  nhanDuBao, ngayDauNhom, nhomHan, phanTram, phanTramHoanThanh, CACH_TINH_HOAN_THANH, soNgayCho, dangO, viecTiepTheo, nguoiGiu } from './duAn.js';

// 287: bảy chặng. Mốc giờ ghi theo giờ máy (không có Z) để test không phụ thuộc múi giờ.
const ds7 = [
  { id: 'a', so: 1, tieu_de: 'Bếp chị Hà', chang7: 'cho_ban_giao', chang: 'xong', du_bao: null, cho_tu_luc: '2026-11-27T09:00:00', phu_trach: 'Lan', the: [] },
  { id: 'b', so: 2, tieu_de: 'Tủ anh Nam', chang7: 'san_xuat', chang: 'san_xuat', du_bao: 'tre', so_ngay: 2, xuong: 'Xưởng A', phu_trach: 'Lan', ngay_lap: '2026-12-05', the: [{ tieu_de: 'Lệnh 12' }] },
  { id: 'c', so: 3, tieu_de: 'Kệ cô Mai', chang7: 'san_xuat', chang: 'ldvc', du_bao: 'dung', so_ngay: 9, xuong: 'Xưởng B', doi_lap: 'Đội 1', phu_trach: 'Hùng', ngay_lap: '2026-12-20', the: [] },
  { id: 'd', so: 4, tieu_de: 'Bếp cũ', chang7: 'xong', chang: 'xong', du_bao: null, cho_tu_luc: '2026-11-10T10:00:00', xuong: 'Xưởng A', the: [] },
  { id: 'e', so: 5, tieu_de: 'Bếp tháng trước', chang7: 'xong', chang: 'xong', du_bao: null, cho_tu_luc: '2026-10-20T10:00:00', the: [] },
];

test('7 chặng: đếm theo chặng + số trễ; chặng Xong chỉ đếm tháng này; chờ bàn giao vẫn là đang chạy', () => {
  const d = demChang(ds7, '2026-11-30');
  assert.deepEqual([d.cho_ban_giao, d.san_xuat, d.xong, d.cho_giao], [{ so: 1, tre: 0 }, { so: 2, tre: 1 }, { so: 1, tre: 0 }, { so: 0, tre: 0 }]);
  assert.equal(dangChay(ds7[0]), true);
  assert.equal(demDuBao(ds7).dang_chay, 3);
  assert.equal(nhanDuBao(ds7[0])[0], 'Chốt bản vẽ');
  assert.equal(soNgayCho(ds7[0], '2026-11-30'), 3);
  assert.equal(soNgayCho(ds7[1], '2026-11-30'), null);
  assert.equal(chang7Cua({ chang: 'ldvc' }), 'giao_lap');   // chưa có chang7: suy từ chặng cũ
});

test('bộ lọc chung: nền (xưởng, đội lắp, phụ trách, ngày lắp, tìm) và danh sách (chặng, dự báo, gồm đã xong)', () => {
  const nen = (loc, tim) => ds7.filter((p) => khopNen(p, { ...LOC_TRONG, ...loc }, tim)).map((p) => p.id).join('');
  assert.equal(nen({}), 'abcde');
  assert.equal(nen({ xuong: 'Xưởng A' }), 'bd');
  assert.equal(nen({ doi_lap: 'Đội 1' }), 'c');
  assert.equal(nen({ phu_trach: 'Lan' }), 'ab');
  assert.equal(nen({ lap_tu: '2026-12-01', lap_den: '2026-12-10' }), 'b');   // dự án chưa có ngày lắp không khớp khoảng ngày
  assert.equal(nen({}, ' lệnh 12 '), 'b');
  assert.equal(nen({}, 'xưởng b'), 'c');
  // kéo thả kiểu xem Hạn: ngày đầu mỗi cột (16/12/2026 là thứ Tư) — khớp nhomHan
  assert.deepEqual(['hom_nay', 'tuan_nay', 'tuan_sau', 'sau', 'qua', 'chua'].map((m) => ngayDauNhom(m, '2026-12-16')),
    ['2026-12-16', '2026-12-17', '2026-12-21', '2026-12-28', null, null]);
  assert.deepEqual(['hom_nay', 'tuan_nay', 'tuan_sau', 'sau'].map((m) => nhomHan(ngayDauNhom(m, '2026-12-16'), '2026-12-16')), ['hom_nay', 'tuan_nay', 'tuan_sau', 'sau']);
  assert.equal(ngayDauNhom('tuan_nay', '2026-12-20'), null, 'Chủ nhật: tuần này không còn ngày sau');
  // bộ lọc thêm 16/12: phát sinh mở, khoảng hạn đang chạy, loại "cần xử lý" (theo tập deal có dòng loại đó)
  const ds2 = [{ id: 'x', phat_sinh_mo: 2, han_dang_chay: '2026-12-18' }, { id: 'y', phat_sinh_mo: 0, han_dang_chay: '2026-12-25' }, { id: 'z' }];
  const nen2 = (loc, idCan) => ds2.filter((p) => khopNen(p, { ...LOC_TRONG, ...loc }, '', idCan)).map((p) => p.id).join('');
  assert.equal(nen2({ ps_mo: true }), 'x');
  assert.equal(nen2({ han_tu: '2026-12-20' }), 'y');
  assert.equal(nen2({ han_den: '2026-12-20' }), 'x');   // chưa có hạn không khớp khoảng hạn
  assert.equal(nen2({ can: 'tre' }, new Set(['y', 'z'])), 'yz');
  assert.equal(nen2({ can: 'tre' }), '');
  const dsach = (loc, caXong) => ds7.filter((p) => khopDanhSach(p, { ...LOC_TRONG, ...loc }, '2026-11-30', caXong)).map((p) => p.id).join('');
  assert.equal(dsach({}), 'abc');
  assert.equal(dsach({ xong: true }), 'abcde');
  assert.equal(dsach({}, true), 'abcde');
  assert.equal(dsach({ chang: 'san_xuat' }), 'bc');
  assert.equal(dsach({ chang: 'san_xuat', du_bao: 'tre' }), 'b');
  assert.equal(dsach({ chang: 'xong' }), 'd');   // khớp số "Xong tháng này" trên dải
  assert.equal(dsach({ du_bao: 'dung' }), 'c');
});

test('cần xử lý: nhãn từng loại và nơi mở', () => {
  const r = (loai, so_ngay, them) => ({ loai, so_ngay, deal_id: 'D', the_id: 'T', phan: 'san_xuat', mo_duoc: true, ...them });
  assert.deepEqual(['tre', 'phat_sinh_qua_han', 'chot_chua_ban_giao', 'xuong_chua_nhan', 'sx_xong_chua_co_doi_lap', 'nguy_co'].map((l) => nhanCanXuLy(r(l, 2))[0]),
    ['Trễ 2 ngày', 'Phát sinh quá hạn 2 ngày', 'Chốt 2 ngày, chưa bàn giao', 'Xưởng chưa nhận 2 ngày', 'Sản xuất xong 2 ngày, chưa có đội lắp', 'Còn 2 ngày tới hạn']);
  assert.equal(nhanCanXuLy(r('nguy_co', 0))[0], 'Hạn hôm nay');
  assert.equal(duongMo(r('tre', 2)), '/modules/san_xuat?record=T');
  assert.equal(duongMo(r('tre', 2, { mo_duoc: false })), '/projects/D');           // thẻ công ty khác chỉ có tóm tắt → mở trang dự án
  assert.equal(duongMo(r('chot_chua_ban_giao', 3, { the_id: 'D', phan: 'crm' })), '/projects/D');
});

const ds = [
  { id: 1, chang: 'san_xuat', du_bao: 'tre', so_ngay: 2, han_dang_chay: '2026-11-28', tien_do: { xong: 3, tong: 5 } },
  { id: 2, chang: 'san_xuat', du_bao: 'nguy_co', so_ngay: 3, han_dang_chay: '2026-12-03', tien_do: { xong: 0, tong: 0 } },
  { id: 3, chang: 'ldvc', du_bao: 'dung', so_ngay: 10, han_dang_chay: '2026-12-10' },
  { id: 4, chang: 'san_xuat', du_bao: 'chua_han', so_ngay: null, han_dang_chay: null },
  { id: 5, chang: 'xong', du_bao: null },
  { id: 6, chang: 'ldvc', du_bao: 'nguy_co', so_ngay: 0, han_dang_chay: '2026-11-30' },
];

test('đếm dự báo: chỉ dự án đang chạy, chưa có hạn không tính là đúng tiến độ', () => {
  assert.deepEqual(demDuBao(ds), { dang_chay: 5, dung: 1, nguy_co: 2, tre: 1, chua_han: 1 });
});

test('% tiến độ: việc xong / tổng; chưa có việc thì không có số', () => {
  assert.equal(phanTram(ds[0]), 60);
  assert.equal(phanTram(ds[1]), null);
  assert.equal(phanTram(ds[2]), null);
});

test('nhãn dự báo', () => {
  assert.deepEqual(ds.map((p) => nhanDuBao(p)[0]),
    ['Trễ 2 ngày', 'Nguy cơ · còn 3 ngày', 'Đúng tiến độ', 'Chưa có hạn', 'Đã xong', 'Nguy cơ · hạn hôm nay']);
  assert.equal(nhanDuBao(ds[0])[1], 'do');
});

test('nhóm theo hạn: tuần từ thứ Hai tới Chủ nhật (30/11/2026 là thứ Hai)', () => {
  const nay = '2026-11-30';
  assert.deepEqual(['2026-11-29', nay, '2026-12-01', '2026-12-06', '2026-12-07', '2026-12-13', '2026-12-14', null].map((h) => nhomHan(h, nay)),
    ['qua', 'hom_nay', 'tuan_nay', 'tuan_nay', 'tuan_sau', 'tuan_sau', 'sau', 'chua']);
  assert.equal(nhomHan('2026-12-07', '2026-12-06'), 'tuan_sau');   // Chủ nhật: tuần này đã hết
});

test('gom nhóm: Kanban theo chặng và theo hạn, giữ cả nhóm trống', () => {
  assert.deepEqual(gomNhom(ds, CHANG_DU_AN, changCua).map(([ma, , x]) => [ma, x.map((p) => p.id)]),
    [['crm', []], ['san_xuat', [1, 2, 4]], ['ldvc', [3, 6]], ['xong', [5]]]);
  assert.deepEqual(gomNhom(ds.filter((p) => p.chang !== 'xong'), NHOM_HAN, (p) => nhomHan(p.han_dang_chay, '2026-11-30')).map(([, , x]) => x.length), [1, 1, 1, 1, 0, 1]);
});

test('CSDL chưa có khoá mới: dự án còn mở vào chặng Chốt, đã đóng vào Xong', () => {
  assert.equal(changCua({ dang_chay: true }), 'crm');
  assert.equal(changCua({ dang_chay: false }), 'xong');
  assert.equal(nhanDuBao({ dang_chay: true })[0], 'Đang chạy');
});

test('dự án đang ở đâu: phần của ERP + giai đoạn (cột đang đứng của thẻ thuộc phần đó, thẻ còn mở trước)', () => {
  const the = [{ module_ma: 'san_xuat', buoc: 'Đã xong', ket_thuc_luc: '2027-01-01' }, { module_ma: 'san_xuat', buoc: 'Gia công', ket_thuc_luc: null },
    { module_ma: 'ldvc', buoc: 'Đang vận chuyển', ket_thuc_luc: null }];
  const o = (chang7, them = {}) => { const { phan, tenPhan, giaiDoan, tenChang, viTri } = dangO({ chang7, buoc: 'Đã ký hợp đồng', the, ...them }); return [phan, tenPhan, giaiDoan, tenChang, viTri]; };
  assert.deepEqual(o('cho_ban_giao'), ['crm', 'CRM', 'Đã ký hợp đồng', 'Chốt bản vẽ', 0], 'CRM: cột của chính deal');
  assert.deepEqual(o('cho_xuong_nhan'), ['san_xuat', 'Sản xuất', 'Gia công', 'Chờ xưởng nhận', 1], 'lấy thẻ SX còn mở, không lấy thẻ đã kết thúc');
  assert.deepEqual(o('giao_lap'), ['ldvc', 'Lắp đặt', 'Đang vận chuyển', 'Đang lắp', 4]);
  assert.deepEqual(o('cho_thu_tien'), ['ke_toan', 'Công nợ (thu tiền)', 'Chờ thu tiền', 'Chờ thu tiền', 5], 'Công nợ không có thẻ: ghi tên chặng');
  assert.deepEqual(o('san_xuat', { the: [] }), ['san_xuat', 'Sản xuất', 'Đang sản xuất', 'Đang sản xuất', 2], 'thẻ xưởng không xem được: ghi tên chặng');
  assert.equal(dangO({ chang: 'ldvc', dang_chay: true, the }).phan, 'ldvc', 'CSDL cũ chưa có chang7 vẫn suy được');
});
test('việc tiếp theo của Sale: tên việc theo chặng, dòng cần xử lý chỉ quyết màu; phát sinh quá hạn ghi tên việc', () => {
  assert.deepEqual(viecTiepTheo({ chang7: 'san_xuat' }, { loai: 'tre', so_ngay: 3 }), { chu: 'Lập kế hoạch giao, lắp', mau: 'do' });
  assert.deepEqual(viecTiepTheo({ chang7: 'san_xuat' }, { loai: 'phat_sinh_qua_han', so_ngay: 2, viec: 'Thay kính vỡ' }), { chu: 'Thay kính vỡ', mau: 'do' });
  assert.deepEqual(viecTiepTheo({ chang7: 'giao_lap' }), { chu: 'Nghiệm thu lắp đặt', mau: 'xam' });
  assert.deepEqual(viecTiepTheo({ chang7: 'cho_ban_giao' }), { chu: 'Bàn giao xưởng', mau: 'vang' });
  assert.deepEqual(viecTiepTheo({ chang7: 'cho_xuong_nhan', don_cho: true }), { chu: 'Chờ xưởng tạo lệnh sản xuất', mau: 'xam' }, '648');
  assert.deepEqual(viecTiepTheo({ chang7: 'cho_giao' }), { chu: 'Chọn đơn vị lắp', mau: 'vang' });
  assert.deepEqual(viecTiepTheo({ chang7: 'cho_giao', doi_lap: 'Đội 1' }), { chu: 'Xác nhận ngày lắp với khách', mau: 'xam' });
  assert.deepEqual(viecTiepTheo({ chang7: 'san_xuat', doi_lap: 'Đội 1' }), { chu: 'Theo dõi xưởng làm xong', mau: 'xam' });
  assert.equal(viecTiepTheo({ chang7: 'xong' }), null);
});

test('5.6 % hoàn thành theo chặng: trọng số cộng 100, mỗi chặng = tổng các chặng trước', () => {
  assert.deepEqual(['cho_ban_giao', 'cho_xuong_nhan', 'san_xuat', 'cho_giao', 'giao_lap', 'cho_thu_tien', 'xong'].map(phanTramHoanThanh), [40, 50, 50, 60, 70, 80, 100]);   // C3 16/12: theo số chặng trục chính
  assert.equal(phanTramHoanThanh('khac'), null);
  assert.match(CACH_TINH_HOAN_THANH, /mỗi chặng 10%/);
});

test('người giữ: phụ trách thẻ còn mở của phần đang đứng; không có thì phụ trách deal', () => {
  const the = [{ module_ma: 'san_xuat', phu_trach: 'Xưởng cũ', ket_thuc_luc: '2026-11-01' }, { module_ma: 'san_xuat', phu_trach: 'Anh Tuấn' }, { module_ma: 'ldvc', phu_trach: 'Đội 2' }];
  assert.equal(nguoiGiu({ chang7: 'san_xuat', phu_trach: 'Minh Anh', the }), 'Anh Tuấn');
  assert.equal(nguoiGiu({ chang7: 'giao_lap', phu_trach: 'Minh Anh', the }), 'Đội 2');
  assert.equal(nguoiGiu({ chang7: 'cho_ban_giao', phu_trach: 'Minh Anh', the }), 'Minh Anh');
  assert.equal(nguoiGiu({ chang7: 'cho_xuong_nhan', phu_trach: 'Minh Anh', the: [{ module_ma: 'san_xuat' }] }), 'Minh Anh');
  assert.equal(nguoiGiu({ chang7: 'cho_thu_tien' }), null);
});
