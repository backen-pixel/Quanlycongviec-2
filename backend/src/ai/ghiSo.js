/**
 * Ghi sổ sử dụng AI (T-447 / 355). ai_ghi_su_dung chỉ service_role gọi được: số token là do backend đo, không do client báo.
 * nhan_vien_id và cong_ty_id PHẢI lấy từ kết quả ai_bat_dau đã chạy bằng token người dùng (không từ body request).
 * Dùng khoá service nên lượt AI dài, JWT hết hạn giữa chừng vẫn ghi được. Lỗi không nuốt: log có nhãn, người dùng vẫn nhận kết quả.
 *
 * Đóng hướng "mở khi lỗi" (355-1): sanSang() — thiếu khoá service thì route AI trả 503 TRƯỚC khi gọi mô hình;
 * kiemTruoc(nhanVienId) — lượt trước của người đó ghi sổ lỗi (đã tốn tiền, vẫn trả kết quả) thì lượt kế tiếp phải ghi bù được dòng sổ cũ
 * mới chạy tiếp (bộ nhớ của tiến trình; khởi động lại thì mất, khi đó khoá service vẫn được kiểm ở sanSang).
 * Trần mỗi lượt khớp ai_ghi_su_dung (355.sql): kẹp trước khi gọi để không mất dòng sổ khi vượt trần (355-2).
 */
const nho = { quanTri: () => require('../config/supabase').supabaseQuanTri() };

const TRAN_VAO = 1_000_000;
const TRAN_RA = 100_000;
const TOI_DA_CHO_GHI = 5; // số dòng sổ chờ ghi bù tối đa cho mỗi người
const choGhi = new Map(); // nhanVienId → [tham số rpc]

const LOI_THIEU_KHOA = 'Trợ lý AI tạm dừng: máy chủ chưa cấu hình ghi sổ';
const LOI_CHO_GHI = 'Trợ lý AI tạm dừng: chưa ghi được sổ sử dụng của lượt trước, thử lại sau ít phút';

/** null nếu ghi sổ dùng được; ngược lại thông điệp 503 (gọi TRƯỚC khi tốn tiền gọi mô hình). */
function sanSang() {
  try { nho.quanTri(); return null; } catch (e) { console.warn(`AI: thiếu khoá ghi sổ (${e.message})`); return LOI_THIEU_KHOA; }
}

async function goiRpc(qt, tham) {
  try {
    const { error } = await qt.rpc('ai_ghi_su_dung', tham);
    return error ? error.message : null;
  } catch (e) { return e.message; }
}

/** Kiểm trước mỗi lượt của một người: khoá service có, và các dòng sổ lượt trước (nếu lỗi) ghi bù được. null = cho chạy. */
async function kiemTruoc(nhanVienId) {
  const thieu = sanSang();
  if (thieu) return thieu;
  const dong = choGhi.get(nhanVienId);
  if (!dong?.length) return null;
  const qt = nho.quanTri();
  const con = [];
  for (const tham of dong) {
    const loi = await goiRpc(qt, tham);
    if (loi) { console.error('AI: ghi bù sổ lỗi —', loi); con.push(tham); }
  }
  if (con.length) { choGhi.set(nhanVienId, con); return LOI_CHO_GHI; }
  choGhi.delete(nhanVienId);
  return null;
}

async function ghi({ congTyId, nhanVienId, moHinh, vao = 0, ra = 0, cacheDoc = 0, cacheGhi = 0, congCu = [], cauHoi, loi = null, nhan = 'AI ghi sổ' }) {
  let qt;
  try { qt = nho.quanTri(); } catch (e) {
    console.warn(`${nhan}: bỏ qua ghi sổ (${e.message}) — lượt này KHÔNG tính vào hạn mức`);
    return false;
  }
  const vaoKep = Math.min(vao, TRAN_VAO); const raKep = Math.min(ra, TRAN_RA);
  if (vaoKep !== vao || raKep !== ra) console.warn(`${nhan}: số token vượt trần một lượt, ghi ở mức trần — vào ${vao}→${vaoKep}, ra ${ra}→${raKep}`);
  const tham = {
    p_cong_ty: congTyId, p_nhan_vien: nhanVienId, p_mo_hinh: moHinh, p_vao: vaoKep, p_ra: raKep, p_cache_doc: cacheDoc, p_cache_ghi: cacheGhi,
    p_cong_cu: congCu, p_cau_hoi: cauHoi, p_loi: loi,
  };
  const e = await goiRpc(qt, tham);
  if (!e) return true;
  console.error(`${nhan}: ghi sổ lỗi —`, e);
  if (nhanVienId) choGhi.set(nhanVienId, [...(choGhi.get(nhanVienId) || []), tham].slice(-TOI_DA_CHO_GHI)); // chặn lượt kế tiếp tới khi ghi bù được
  return false;
}

module.exports = { ghi, nho, sanSang, kiemTruoc, choGhi };
