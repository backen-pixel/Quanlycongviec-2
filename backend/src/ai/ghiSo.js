/**
 * Ghi sổ sử dụng AI (T-447 / 355). ai_ghi_su_dung chỉ service_role gọi được: số token là do backend đo, không do client báo.
 * nhan_vien_id và cong_ty_id PHẢI lấy từ kết quả ai_bat_dau đã chạy bằng token người dùng (không từ body request).
 * Dùng khoá service nên lượt AI dài, JWT hết hạn giữa chừng vẫn ghi được. Lỗi không nuốt: log có nhãn, người dùng vẫn nhận kết quả.
 */
const nho = { quanTri: () => require('../config/supabase').supabaseQuanTri() };

async function ghi({ congTyId, nhanVienId, moHinh, vao = 0, ra = 0, cacheDoc = 0, cacheGhi = 0, congCu = [], cauHoi, loi = null, nhan = 'AI ghi sổ' }) {
  let qt;
  try { qt = nho.quanTri(); } catch (e) {
    console.warn(`${nhan}: bỏ qua ghi sổ (${e.message}) — lượt này KHÔNG tính vào hạn mức`);
    return false;
  }
  try {
    const { error } = await qt.rpc('ai_ghi_su_dung', {
      p_cong_ty: congTyId, p_nhan_vien: nhanVienId, p_mo_hinh: moHinh, p_vao: vao, p_ra: ra, p_cache_doc: cacheDoc, p_cache_ghi: cacheGhi,
      p_cong_cu: congCu, p_cau_hoi: cauHoi, p_loi: loi,
    });
    if (error) { console.error(`${nhan}: ghi sổ lỗi —`, error.message); return false; }
    return true;
  } catch (e) {
    console.error(`${nhan}: ghi sổ lỗi —`, e.message);
    return false;
  }
}

module.exports = { ghi, nho };
