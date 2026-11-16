/**
 * Dữ liệu thử cho DB DEV: 2 hệ sinh thái để thấy cách ly. Chạy 1 lần: npm run seed:dev
 * Dùng khoá secret (bỏ qua RLS) — CHỈ script này, không bao giờ trong route API.
 * Mật khẩu sinh ngẫu nhiên, ghi vào ../TAI-KHOAN-THU.local.md (đã .gitignore), không in ra màn hình.
 */
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { supabaseQuanTri } = require('../src/config/supabase');

const db = supabaseQuanTri();

async function them(bang, rows) {
  const { data, error } = await db.from(bang).insert(rows).select();
  if (error) throw new Error(`${bang}: ${error.message}`);
  return data;
}

async function taoTaiKhoan(email) {
  const password = crypto.randomBytes(9).toString('base64url');
  const { data, error } = await db.auth.admin.createUser({ email, password, email_confirm: true });
  if (error) throw new Error(`auth ${email}: ${error.message}`);
  return { id: data.user.id, email, password };
}

async function main() {
  const { data: daCo } = await db.from('he_sinh_thai').select('id').eq('ma', 'MAU').maybeSingle();
  if (daCo) { console.log('Đã có dữ liệu thử (HST mã MAU) — bỏ qua.'); return; }

  const [h1, h2] = await them('he_sinh_thai', [
    { ma: 'MAU', ten: 'Hệ sinh thái Nội thất Mẫu' },
    { ma: 'DT', ten: 'Hệ sinh thái Đối tác' },
  ]);
  const [ctA, ctB, ctC] = await them('cong_ty', [
    { he_sinh_thai_id: h1.id, ma: 'NTM', ten: 'Nội Thất Mẫu' },
    { he_sinh_thai_id: h1.id, ma: 'XNM', ten: 'Xưởng Nhôm Mẫu' },
    { he_sinh_thai_id: h2.id, ma: 'DTA', ten: 'Đối Tác A' },
  ]);

  const pb = {};
  for (const r of await them('phong_ban', [
    ...['Kinh doanh', 'Thiết kế', 'Kế toán', 'Hành chính - Nhân sự'].map((ten) => ({ cong_ty_id: ctA.id, ten })),
    ...['Sản xuất', 'Kho'].map((ten) => ({ cong_ty_id: ctB.id, ten })),
    { cong_ty_id: ctC.id, ten: 'Kinh doanh' },
  ])) pb[`${r.cong_ty_id}:${r.ten}`] = r.id;

  const kv = {};
  for (const r of await them('khu_vuc', [
    { cong_ty_id: ctA.id, ma: 'HN', ten: 'Hà Nội', dia_chi: 'Trụ sở Hà Nội' },
    { cong_ty_id: ctA.id, ma: 'HCM', ten: 'TP. Hồ Chí Minh', dia_chi: 'Chi nhánh TP.HCM' },
    { cong_ty_id: ctB.id, ma: 'XUONG', ten: 'Xưởng Bắc Ninh' },
    { cong_ty_id: ctC.id, ma: 'DN', ten: 'Đà Nẵng' },
  ])) kv[`${r.cong_ty_id}:${r.ten}`] = r.id;

  const cd = {};
  for (const r of await them('chuc_danh', [
    ...['Giám đốc', 'Trưởng phòng', 'Nhân viên kinh doanh', 'Kiến trúc sư', 'Kế toán viên', 'Chuyên viên nhân sự']
      .map((ten) => ({ cong_ty_id: ctA.id, ten })),
    ...['Quản đốc', 'Thợ nhôm', 'Thủ kho'].map((ten) => ({ cong_ty_id: ctB.id, ten })),
    { cong_ty_id: ctC.id, ten: 'Giám đốc' },
  ])) cd[`${r.cong_ty_id}:${r.ten}`] = r.id;

  const tk = {
    qtHst: await taoTaiKhoan('quantri.hst@qlcv2.test'),
    nhanSu: await taoTaiKhoan('nhansu@qlcv2.test'),
    nhanVien: await taoTaiKhoan('nhanvien@qlcv2.test'),
    doiTac: await taoTaiKhoan('quantri.doitac@qlcv2.test'),
  };

  // [hst, công ty, họ tên, email, tài khoản, phòng ban, khu vực, chức danh, vai trò, trạng thái, ngày vào]
  const nguoi = [
    [h1, ctA, 'Nguyễn Quản Trị', tk.qtHst.email, tk.qtHst, 'Hành chính - Nhân sự', 'Hà Nội', 'Giám đốc', 'quan_tri', 'chinh_thuc', '2020-03-01'],
    [h1, ctA, 'Trần Nhân Sự', tk.nhanSu.email, tk.nhanSu, 'Hành chính - Nhân sự', 'Hà Nội', 'Chuyên viên nhân sự', 'nhan_su', 'chinh_thuc', '2021-06-15'],
    [h1, ctA, 'Lê Nhân Viên', tk.nhanVien.email, tk.nhanVien, 'Kinh doanh', 'Hà Nội', 'Nhân viên kinh doanh', 'nhan_vien', 'chinh_thuc', '2022-02-10'],
    [h1, ctA, 'Phạm Minh Thiết', null, null, 'Thiết kế', 'Hà Nội', 'Kiến trúc sư', 'nhan_vien', 'chinh_thuc', '2021-09-01'],
    [h1, ctA, 'Hoàng Thu Hà', null, null, 'Kinh doanh', 'TP. Hồ Chí Minh', 'Trưởng phòng', 'nhan_vien', 'chinh_thuc', '2019-11-20'],
    [h1, ctA, 'Vũ Đức Anh', null, null, 'Kinh doanh', 'TP. Hồ Chí Minh', 'Nhân viên kinh doanh', 'nhan_vien', 'thu_viec', '2026-10-01'],
    [h1, ctA, 'Đỗ Thị Mai', null, null, 'Kế toán', 'Hà Nội', 'Kế toán viên', 'nhan_vien', 'chinh_thuc', '2023-04-03'],
    [h1, ctA, 'Bùi Văn Cũ', null, null, 'Thiết kế', 'Hà Nội', 'Kiến trúc sư', 'nhan_vien', 'nghi_viec', '2020-01-06'],
    [h1, ctB, 'Ngô Văn Xưởng', null, null, 'Sản xuất', 'Xưởng Bắc Ninh', 'Quản đốc', 'quan_tri', 'chinh_thuc', '2018-05-12'],
    [h1, ctB, 'Đặng Văn Nhôm', null, null, 'Sản xuất', 'Xưởng Bắc Ninh', 'Thợ nhôm', 'nhan_vien', 'chinh_thuc', '2022-08-08'],
    [h1, ctB, 'Lý Thị Kho', null, null, 'Kho', 'Xưởng Bắc Ninh', 'Thủ kho', 'nhan_vien', 'thu_viec', '2026-09-15'],
    [h2, ctC, 'Trịnh Đối Tác', tk.doiTac.email, tk.doiTac, 'Kinh doanh', 'Đà Nẵng', 'Giám đốc', 'quan_tri', 'chinh_thuc', '2024-01-02'],
  ];

  const nvRows = await them('nhan_vien', nguoi.map(([h, , ho_ten, email, t, , , , , trang_thai, ngay_vao]) => ({
    he_sinh_thai_id: h.id, auth_user_id: t?.id ?? null, ho_ten, email, trang_thai, ngay_vao,
    ngay_nghi: trang_thai === 'nghi_viec' ? '2026-10-12' : null,
  })));
  await them('thanh_vien', nguoi.map(([, ct, , , , p, k, c, vai_tro, trang_thai, ngay_vao], i) => ({
    nhan_vien_id: nvRows[i].id, cong_ty_id: ct.id, vai_tro, tu_ngay: ngay_vao,
    phong_ban_id: pb[`${ct.id}:${p}`], khu_vuc_id: kv[`${ct.id}:${k}`], chuc_danh_id: cd[`${ct.id}:${c}`],
    den_ngay: trang_thai === 'nghi_viec' ? '2026-10-12' : null,
  })));
  await them('nhan_vien_rieng_tu', nvRows.slice(0, 7).map((r, i) => ({
    nhan_vien_id: r.id, luong: 12_000_000 + i * 1_500_000, dia_chi: 'Địa chỉ thử', lien_he_khan_cap: 'Người thân — 0900 000 000',
  })));
  await them('quan_tri_he_sinh_thai', [{ he_sinh_thai_id: h1.id, nhan_vien_id: nvRows[0].id }]);

  const file = path.join(__dirname, '../../TAI-KHOAN-THU.local.md');
  fs.writeFileSync(file, [
    '# Tài khoản thử — DB DEV (file này không vào git)', '',
    '| Vai trò | Email | Mật khẩu | Thấy gì |', '|---|---|---|---|',
    `| Quản trị hệ sinh thái "Nội thất Mẫu" | ${tk.qtHst.email} | ${tk.qtHst.password} | 2 công ty của HST Mẫu, toàn quyền |`,
    `| Nhân sự — Nội Thất Mẫu | ${tk.nhanSu.email} | ${tk.nhanSu.password} | Công ty Nội Thất Mẫu, xem lương |`,
    `| Nhân viên — Nội Thất Mẫu | ${tk.nhanVien.email} | ${tk.nhanVien.password} | Công ty Nội Thất Mẫu, không xem lương |`,
    `| Quản trị công ty — HST Đối tác | ${tk.doiTac.email} | ${tk.doiTac.password} | Chỉ Đối Tác A, không thấy HST Mẫu |`, '',
  ].join('\n'));
  console.log(`Xong: 2 HST, 3 công ty, ${nvRows.length} nhân viên. Tài khoản ghi ở ${file}`);
}

main().catch((e) => { console.error('LỖI:', e.message); process.exit(1); });
