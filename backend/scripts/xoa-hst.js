/**
 * XOÁ HẲN các hệ sinh thái có mã trong MA_XOA và toàn bộ dữ liệu bên dưới. KHÔNG hoàn tác được.
 * Dùng khi dựng lại dữ liệu nền: node scripts/xoa-hst.js
 * Chỉ đụng đúng các mã liệt kê dưới đây; HST khác không bị động tới.
 * Tài khoản Supabase Auth KHÔNG bị xoá — chỉ hồ sơ nhân viên gắn với nó.
 */
const { supabaseQuanTri } = require('../src/config/supabase');

const db = supabaseQuanTri();
// Chỉ HST thử. Không thêm HST thật (vd PD — Phúc Đạt): script xoá cứng, không transaction, không hoàn tác.
const MA_XOA = ['MAU', 'DT'];

async function ids(bang, col, vals, cot = 'id') {
  if (!vals.length) return [];
  const { data, error } = await db.from(bang).select(cot).in(col, vals);
  if (error) throw new Error(`${bang}: ${error.message}`);
  return data.map((r) => r[cot]);
}

async function main() {
  const { data: hs, error } = await db.from('he_sinh_thai').select('id, ma, ten').in('ma', MA_XOA);
  if (error) throw new Error(`he_sinh_thai: ${error.message}`);
  if (!hs.length) { console.log('Không có HST nào trong', MA_XOA.join(', ')); return; }

  const H = hs.map((x) => x.id);
  const CT = await ids('cong_ty', 'he_sinh_thai_id', H);
  const NV = await ids('nhan_vien', 'he_sinh_thai_id', H);
  const BG = await ids('ban_ghi', 'he_sinh_thai_id', H);
  const HT = await ids('hoi_thoai', 'he_sinh_thai_id', H);
  console.log(`Xoá ${hs.map((x) => x.ma).join(', ')}: ${CT.length} công ty, ${NV.length} nhân viên, ${BG.length} bản ghi, ${HT.length} hội thoại`);

  const BANG = [
    ['tin_nhan_cam_xuc', 'nhan_vien_id', NV], ['tin_nhan', 'hoi_thoai_id', HT],
    ['hoi_thoai_ghim', 'hoi_thoai_id', HT], ['hoi_thoai_thanh_vien', 'hoi_thoai_id', HT], ['hoi_thoai', 'he_sinh_thai_id', H],
    ['thong_bao', 'he_sinh_thai_id', H],
    ['ban_ghi_binh_luan', 'ban_ghi_id', BG], ['ban_ghi_nguoi', 'ban_ghi_id', BG], ['ban_ghi_nhay_cam', 'ban_ghi_id', BG],
    ['ban_ghi_lien_ket', 'nguon_id', BG], ['ban_ghi_lien_ket', 'dich_id', BG],
    ['luong_cho_duyet', 'he_sinh_thai_id', H], ['luong_nhat_ky', 'he_sinh_thai_id', H], ['luong_viec', 'he_sinh_thai_id', H], // 025
    ['ban_ghi', 'he_sinh_thai_id', H],
    ['bcn', 'he_sinh_thai_id', H], ['bcn_mau', 'he_sinh_thai_id', H], // 027 — dòng / mục / chốt xoá theo cascade
    ['phieu_luong', 'nhan_vien_id', NV], ['nguoi_phu_thuoc', 'nhan_vien_id', NV], ['quyen_rieng', 'nhan_vien_id', NV],
    ['don_nghi', 'cong_ty_id', CT], ['ky_luong', 'cong_ty_id', CT], ['lich_lam_viec', 'cong_ty_id', CT], ['ngay_le', 'cong_ty_id', CT],
    ['ai_su_dung', 'he_sinh_thai_id', H], ['nhan_vien_rieng_tu', 'nhan_vien_id', NV],
    ['quan_tri_he_sinh_thai', 'he_sinh_thai_id', H], ['thanh_vien', 'cong_ty_id', CT], ['nhan_vien', 'he_sinh_thai_id', H],
    ['cong_ty_khoi', 'he_sinh_thai_id', H], ['khoi_module', 'he_sinh_thai_id', H], ['khoi', 'he_sinh_thai_id', H], // 031
    ['cong_ty_module', 'he_sinh_thai_id', H], ['module_buoc', 'he_sinh_thai_id', H], ['module', 'he_sinh_thai_id', H],
    ['luong_phien_ban', 'he_sinh_thai_id', H], ['luong', 'he_sinh_thai_id', H],
    ['vai_tro_quyen', 'he_sinh_thai_id', H], ['vai_tro', 'he_sinh_thai_id', H],
    ['khu_vuc', 'cong_ty_id', CT], ['phong_ban', 'cong_ty_id', CT], ['chuc_danh', 'cong_ty_id', CT],
    ['cong_ty', 'he_sinh_thai_id', H], ['he_sinh_thai', 'id', H],
  ];

  // Thứ tự trên đã đi từ con lên cha, nhưng lặp lại vài vòng cho chắc nếu có khoá ngoại chưa tính tới.
  let con = BANG;
  for (let vong = 1; con.length && vong <= 5; vong += 1) {
    const lai = [];
    for (const [b, col, vals] of con) {
      if (!vals.length) continue;
      const { error: e } = await db.from(b).delete().in(col, vals);
      if (!e) continue;
      if (/does not exist|schema cache/.test(e.message)) continue; // bảng/cột chưa có ở bản migration này
      lai.push([b, col, vals]);
      if (vong === 5) console.error(` ${b}.${col}: ${e.message}`);
    }
    con = lai;
  }
  if (con.length) throw new Error(`Còn xoá dở: ${con.map((x) => x[0]).join(', ')}`);
  console.log('Đã xoá xong.');
}

main().catch((e) => { console.error('LỖI:', e.message); process.exit(1); });
