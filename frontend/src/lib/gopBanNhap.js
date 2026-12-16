// Gộp bản nháp của người dùng vào bản MỚI của máy chủ sau khi gặp 409 (LECH_PHIEN_BAN) và bấm "Tải lại".
// Hàm thuần (không React): test bằng `node --test`. Dùng cho ma trận quyền của vai trò và quyền riêng của nhân viên,
// vì backend (dat_quyen_vai_tro, dat_quyen_rieng) THAY CẢ BỘ — gửi bản nháp cũ kèm version mới sẽ xoá thay đổi của người kia.
//
// Ba bản đều là { khoá: giá trị }; khoá vắng mặt (không có trong đối tượng) là một trạng thái riêng (khác null, khác chuỗi rỗng).
//   gocCu  : bản máy chủ lúc người dùng bắt đầu sửa
//   nhap   : bản người dùng đang sửa
//   gocMoi : bản máy chủ vừa tải lại
// Quy tắc: ô người dùng KHÔNG sửa → theo máy chủ (giữ nguyên thay đổi của người kia). Ô người dùng sửa → giữ của người dùng,
// TRỪ khi người kia cũng đổi ô đó ra giá trị khác: đó là xung đột, mặc định theo MÁY CHỦ (không đè lặng lẽ) và báo để người dùng chọn.

const gt = (o, k) => (Object.prototype.hasOwnProperty.call(o, k) ? o[k] : undefined);

/** @returns {{ nhap: object, xungDot: {khoa: string, toi: any, mayChu: any}[], nguoiKhacDoi: string[] }} */
export function gopBanNhap(gocCu, nhap, gocMoi) {
  const ketQua = { ...gocMoi };
  const xungDot = []; const nguoiKhacDoi = [];
  const khoa = new Set([...Object.keys(gocCu), ...Object.keys(nhap), ...Object.keys(gocMoi)]);
  for (const k of khoa) {
    const cu = gt(gocCu, k); const toi = gt(nhap, k); const moi = gt(gocMoi, k);
    if (toi === cu) { if (moi !== cu) nguoiKhacDoi.push(k); continue; }   // tôi không sửa ô này
    if (moi === cu || moi === toi) {                                       // người kia không đổi (hoặc đổi cùng ý) → áp ô của tôi
      if (toi === undefined) delete ketQua[k]; else ketQua[k] = toi;
    } else xungDot.push({ khoa: k, toi, mayChu: moi });                    // cả hai đổi khác nhau: giữ máy chủ, báo
  }
  return { nhap: ketQua, xungDot, nguoiKhacDoi };
}
