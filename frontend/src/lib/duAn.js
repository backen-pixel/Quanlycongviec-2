// Trang Dự án (284, docs/22 P1): chặng, dự báo, % tiến độ, nhóm theo hạn — mọi con số lấy từ ds_du_an, ở đây chỉ gom và đặt nhãn.

export const CHANG_DU_AN = [['crm', 'Chốt'], ['san_xuat', 'Sản xuất'], ['ldvc', 'Giao, lắp'], ['xong', 'Xong']];
export const DU_BAO = { dung: ['Đúng tiến độ', 'xanh'], nguy_co: ['Nguy cơ trễ', 'vang'], tre: ['Trễ hạn', 'do'], chua_han: ['Chưa có hạn', 'xam'] };
export const NHOM_HAN = [['qua', 'Quá hạn'], ['hom_nay', 'Hôm nay'], ['tuan_nay', 'Tuần này'], ['tuan_sau', 'Tuần sau'], ['sau', 'Sau đó'], ['chua', 'Chưa có hạn']];

// CSDL chưa áp 284 thì chưa có `chang`: tạm coi dự án còn mở là đang ở chặng Chốt để trang vẫn dùng được
export const changCua = (p) => p.chang || (p.dang_chay ? 'crm' : 'xong');
export const dangChay = (p) => changCua(p) !== 'xong';

/** % việc đã xong của cả chuỗi (chỉ việc người xem được xem); chưa có việc nào → null, không bịa 0%. */
export const phanTram = (p) => (p.tien_do?.tong ? Math.round((p.tien_do.xong / p.tien_do.tong) * 100) : null);

/** Nhãn trạng thái của một dự án: [chữ, màu của Nhan]. */
export function nhanDuBao(p) {
  if (!dangChay(p)) return ['Đã xong', 'xanh'];
  if (p.du_bao === 'tre') return [`Trễ ${p.so_ngay} ngày`, 'do'];
  if (p.du_bao === 'nguy_co') return [p.so_ngay ? `Nguy cơ · còn ${p.so_ngay} ngày` : 'Nguy cơ · hạn hôm nay', 'vang'];
  return DU_BAO[p.du_bao] || ['Đang chạy', 'lam'];
}

/** Số cho bốn thẻ số + nhãn "Chưa có hạn" — chỉ đếm dự án đang chạy; "chưa có hạn" không tính vào đúng tiến độ. */
export function demDuBao(ds) {
  const d = { dang_chay: 0, dung: 0, nguy_co: 0, tre: 0, chua_han: 0 };
  for (const p of ds) if (dangChay(p)) { d.dang_chay += 1; if (p.du_bao in d) d[p.du_bao] += 1; }
  return d;
}

const soNgay = (iso) => Date.parse(`${iso}T00:00:00Z`) / 864e5;
/** Nhóm của một hạn (yyyy-mm-dd) so với hôm nay; tuần tính từ thứ Hai tới Chủ nhật. */
export function nhomHan(han, homNay) {
  if (!han) return 'chua';
  const n = soNgay(han); const h = soNgay(homNay);
  const cuoiTuan = h + 6 - ((new Date(`${homNay}T00:00:00Z`).getUTCDay() + 6) % 7);
  return n < h ? 'qua' : n === h ? 'hom_nay' : n <= cuoiTuan ? 'tuan_nay' : n <= cuoiTuan + 7 ? 'tuan_sau' : 'sau';
}

/** Gom dự án thành các nhóm [mã, tên, ds] theo `khoa(p)`, giữ đủ mọi nhóm kể cả nhóm trống. */
export const gomNhom = (ds, nhom, khoa) => nhom.map(([ma, ten]) => [ma, ten, ds.filter((p) => khoa(p) === ma)]);
