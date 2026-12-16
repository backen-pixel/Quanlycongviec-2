import { TRANG_THAI, VAI_TRO, ngayVN } from './dinhDang';

const TEN_COT = {
  ho_ten: 'họ tên', email: 'email', so_dien_thoai: 'số điện thoại', ngay_sinh: 'ngày sinh', ngay_vao: 'ngày vào',
  ngay_nghi: 'ngày nghỉ', trang_thai: 'trạng thái', vai_tro: 'vai trò', den_ngay: 'ngày kết thúc', quan_ly_id: 'quản lý trực tiếp',
  phong_ban_id: 'phòng ban', khu_vuc_id: 'khu vực', chuc_danh_id: 'chức danh', gioi_tinh: 'giới tính', email_ca_nhan: 'email cá nhân',
  quoc_tich: 'quốc tịch', dan_toc: 'dân tộc', tai_khoan_bi_khoa: 'khoá tài khoản', auth_user_id: 'tài khoản đăng nhập',
  luong: 'lương', dia_chi: 'địa chỉ', lien_he_khan_cap: 'liên hệ khẩn cấp', cccd: 'CCCD', ngay_cap_cccd: 'ngày cấp CCCD',
  noi_cap_cccd: 'nơi cấp CCCD', ma_so_thue: 'mã số thuế', so_so_bhxh: 'số sổ BHXH', muc_dong_bhxh: 'mức đóng BHXH',
  cach_tinh_thue: 'cách tính thuế', cam_ket_08: 'cam kết 08', nam_uy_quyen_qtt: 'uỷ quyền quyết toán',
  doan_vien_cong_doan: 'đoàn viên công đoàn', lao_dong_nuoc_ngoai: 'lao động nước ngoài', ty_le_tnld: 'mức đóng TNLĐ-BNN',
  tien_an_giua_ca: 'tiền ăn giữa ca', huu_tri_tu_nguyen: 'hưu trí tự nguyện',
  quan_he: 'quan hệ', so_dinh_danh: 'số định danh', giam_tru_tu: 'giảm trừ từ', giam_tru_den: 'giảm trừ đến', da_dang_ky: 'đã đăng ký', ghi_chu: 'ghi chú',
  vung_luong: 'vùng lương', phep_nam_co_ban: 'phép năm cơ bản', phu_cap_chiu_thue: 'phụ cấp chịu thuế',
  phu_cap_khong_chiu_thue: 'phụ cấp không chịu thuế', thuong: 'thưởng', khau_tru_khac: 'khấu trừ khác', ngan_hang: 'ngân hàng', so_tai_khoan: 'số tài khoản', loai_hop_dong: 'loại hợp đồng',
  so_hop_dong: 'số hợp đồng', ngay_ky_hop_dong: 'ngày ký HĐ', ngay_het_han_hop_dong: 'ngày hết hạn HĐ',
  ten: 'tên', nhom: 'nhóm', ma: 'mã', thu_tu: 'thứ tự', dang_hoat_dong: 'trạng thái dùng', mo_ta: 'mô tả',
  // thẻ (ban_ghi) và việc: các cột hay đổi nhất trong nhật ký CRM / Sản xuất / Lắp đặt
  tieu_de: 'tiêu đề', buoc_id: 'bước', phu_trach_id: 'người phụ trách', han_chot: 'hạn chót', uu_tien: 'ưu tiên', gia_tri: 'giá trị',
  khach_hang_id: 'khách hàng', doi_tac_id: 'đối tác', khu_vuc: 'khu vực', dia_chi_lap: 'địa chỉ lắp', ngay_lap: 'ngày lắp', gio_lap: 'giờ lắp',
  ket_thuc_luc: 'lúc kết thúc', ly_do_ket_thuc: 'lý do kết thúc', tiep_nhan_boi: 'người tiếp nhận', tiep_nhan_luc: 'lúc tiếp nhận',
  ngay_giao: 'ngày giao', gio_giao: 'giờ giao', xong_luc: 'lúc xong', du_lieu: 'thông tin thẻ',
};
const BO_QUA = new Set(['id', 'tao_luc', 'he_sinh_thai_id', 'cong_ty_id', 'nhan_vien_id', 'ma_nv', 'tu_ngay', 'cap_nhat_luc', 'sua_luc', 'module_id']);
// chỉ ghi tên cột, không in giá trị: object (du_lieu) và tiền của thẻ (gia_tri — chỉ đọc qua hàm, không lộ qua nhật ký)
const CHI_TEN = new Set(['du_lieu', 'gia_tri']);
const BANG = { phong_ban: 'phòng ban', khu_vuc: 'khu vực', chuc_danh: 'chức danh', cong_ty: 'công ty', vai_tro: 'vai trò' };

function giaTri(cot, v) {
  if (v == null || v === '') return '—';
  if (cot === 'trang_thai') return TRANG_THAI[v]?.nhan || v;
  if (cot === 'vai_tro') return VAI_TRO[v]?.nhan || v;
  if (cot === 'dang_hoat_dong') return v ? 'đang dùng' : 'ngừng';
  if (cot === 'tai_khoan_bi_khoa') return v ? 'khoá' : 'mở';
  if (/ngay/.test(cot)) return ngayVN(v);
  if (cot.endsWith('_id')) return 'đã đổi';
  return String(v);
}

/** Một dòng nhật ký → câu tiếng Việt. Không hiện giá trị lương / CCCD (DB cũng không lưu). */
export function moTaNhatKy(r) {
  if (r.hanh_dong === 'DANG_NHAP') return 'Đăng nhập hệ thống';
  if (r.hanh_dong === 'DANG_NHAP_SAI') return r.sau?.ly_do === 'doi_mat_khau_sai_mat_khau_cu' ? 'Nhập sai mật khẩu hiện tại khi đổi mật khẩu' : `Đăng nhập sai${r.sau?.email ? ` — ${r.sau.email}` : ''}`;
  if (r.hanh_dong === 'DANG_XUAT') return 'Đăng xuất';
  if (r.hanh_dong === 'DOI_MAT_KHAU') return 'Tự đổi mật khẩu';
  if (r.hanh_dong === 'AN_DANH') return 'Ẩn danh hoá hồ sơ (NĐ 13/2023)';
  if (r.hanh_dong === 'XEM') return { thue: 'Xem thông tin thuế & người phụ thuộc', bang_luong: 'Mở bảng lương' }[r.bang] || 'Xem thông tin riêng';
  if (r.hanh_dong === 'CHOT') return `Chốt bảng lương tháng ${String(r.sau?.thang || '').slice(5, 7)}/${String(r.sau?.thang || '').slice(0, 4)}`;
  if (r.hanh_dong === 'MO_CHOT') return `Mở khoá bảng lương tháng ${String(r.sau?.thang || '').slice(5, 7)}/${String(r.sau?.thang || '').slice(0, 4)}`;
  if (r.bang === 'phieu_luong') return `Sửa phiếu lương: ${(r.sau?.cot_doi || []).map((c) => TEN_COT[c] || c).join(', ')}`;
  if (r.bang === 'lich_lam_viec') return 'Đổi lịch làm việc';
  if (r.bang === 'nguoi_phu_thuoc') {
    if (r.hanh_dong === 'INSERT') return 'Thêm người phụ thuộc';
    if (r.hanh_dong === 'DELETE') return 'Xoá người phụ thuộc';
    const cot = (r.sau?.cot_doi || []).map((c) => TEN_COT[c] || c);
    return `Sửa người phụ thuộc${cot.length ? `: ${cot.join(', ')}` : ''}`;
  }
  if (r.bang === 'vai_tro_quyen') return `${r.hanh_dong === 'INSERT' ? 'Cấp' : 'Thu'} quyền "${(r.sau || r.truoc)?.quyen}" cho vai "${(r.sau || r.truoc)?.vai_tro}"`;
  if (r.bang === 'nhan_vien_rieng_tu') {
    const cot = (r.sau?.cot_doi || []).filter((c) => !BO_QUA.has(c)).map((c) => TEN_COT[c] || c);
    if (!cot.length && r.hanh_dong === 'INSERT') return 'Tạo vùng thông tin riêng';
    return `Cập nhật thông tin riêng${cot.length ? `: ${cot.join(', ')}` : ''}`;
  }
  // cấp / gỡ tài khoản đăng nhập: chỉ cột auth_user_id đổi
  if (r.bang === 'nhan_vien' && r.hanh_dong === 'UPDATE' && r.truoc?.auth_user_id !== r.sau?.auth_user_id) {
    return r.sau?.auth_user_id ? 'Cấp tài khoản đăng nhập' : 'Gỡ tài khoản đăng nhập';
  }
  if (r.hanh_dong === 'INSERT') {
    if (r.bang === 'thanh_vien') return 'Gán vị trí công tác';
    if (r.bang === 'nhan_vien') return 'Tạo hồ sơ';
    if (r.bang === 'quan_tri_he_sinh_thai') return 'Cấp quyền quản trị hệ sinh thái';
    return `Thêm ${BANG[r.bang] || r.bang} "${r.sau?.ten || r.sau?.ma || ''}"`;
  }
  if (r.hanh_dong === 'DELETE') return `Xoá ${BANG[r.bang] || r.bang} "${r.truoc?.ten || r.truoc?.ma || ''}"`;
  const doi = Object.keys(r.sau || {})
    .filter((c) => !BO_QUA.has(c) && JSON.stringify(r.truoc?.[c]) !== JSON.stringify(r.sau?.[c]))
    // cột *_id (hoặc chưa có tên): giá trị là mã, chỉ ghi tên cột — không in "đã đổi → đã đổi" hay mã thô
    .map((c) => (c.endsWith('_id') || CHI_TEN.has(c) || !TEN_COT[c] ? TEN_COT[c] || 'thông tin khác' : `${TEN_COT[c]}: ${giaTri(c, r.truoc?.[c])} → ${giaTri(c, r.sau?.[c])}`))
    .filter((x, i, a) => a.indexOf(x) === i);
  const vat = BANG[r.bang] ? `${BANG[r.bang]} "${r.sau?.ten || ''}" — ` : '';
  return doi.length ? `${vat ? `Sửa ${vat}` : 'Đổi '}${doi.join('; ')}` : 'Cập nhật';
}

/** Nhóm màu cho dòng nhật ký: đăng nhập / xem riêng tư / thay đổi. */
export function loaiNhatKy(r) {
  if (r.hanh_dong === 'DANG_NHAP_SAI' || r.hanh_dong === 'AN_DANH') return 'canh_bao';
  if (['DANG_NHAP', 'DANG_XUAT', 'DOI_MAT_KHAU'].includes(r.hanh_dong)) return 'dang_nhap';
  if (r.hanh_dong === 'XEM' || ['nhan_vien_rieng_tu', 'nguoi_phu_thuoc', 'phieu_luong', 'ky_luong'].includes(r.bang)) return 'rieng_tu';
  if (r.bang === 'vai_tro_quyen' || r.bang === 'vai_tro' || r.bang === 'quan_tri_he_sinh_thai') return 'quyen';
  return 'thay_doi';
}
