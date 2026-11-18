/**
 * Tạo hệ sinh thái Nhôm kính Phúc Đạt trên QLCV2. Chạy 1 lần: node scripts/nap-phuc-dat.js
 * Chức danh và nhân viên (trừ tài khoản chủ) KHÔNG nạp — làm lại trên QLCV2.
 * Vai trò + 3 module mẫu tự sinh theo trigger; trigger cũng bật SẴN mọi module cho công ty mới,
 * nên ở đây phải gỡ bớt những module công ty không dùng.
 * Dùng khoá secret (bỏ qua RLS) như seed-dev.js.
 */
const { supabaseQuanTri } = require('../src/config/supabase');

const db = supabaseQuanTri();
const ADMIN = 'admin@tubep.vn'; // tài khoản sẵn có trên Supabase Auth, đặt làm quản trị HST

// Phòng ban cơ bản: công ty nào cũng có PHONG_BAN_CHUNG, công ty có module sản xuất thêm PHONG_BAN_XUONG.
const PHONG_BAN_CHUNG = ['Kinh doanh', 'Kế toán', 'Hành chính - Nhân sự', 'IT'];
const PHONG_BAN_XUONG = ['Sản xuất', 'Kho'];

// Địa chỉ lấy từ /api/crm/company-regions của hệ cũ; Hucabi và Metalla hệ cũ chưa có nên để trống.
const CONG_TY = [
  { ma: 'PD', ten: 'Công ty Nhôm Kính Phúc Đạt', module: ['crm', 'san_xuat'], khu_vuc: [
    { ma: 'HCM', ten: 'TP.Hồ Chí Minh', dia_chi: '480/3 Đ. Tân Kỳ Tân Quý, Tân Sơn Nhì, Hồ Chí Minh 70000' },
  ] },
  { ma: 'VPT', ten: 'Công ty TNHH Bếp Vạn Phú Thành', module: ['crm'], khu_vuc: [
    { ma: 'HCM', ten: 'TP.Hồ Chí Minh', dia_chi: 'Công Ty TNHH Bếp Vạn Phú Thành, 56 Đ. Lê Thúc Hoạch, Phú Thọ Hòa, Hồ Chí Minh 700000, Việt Nam' },
    { ma: 'Q2', ten: 'T.P Hồ Chí Minh Q2' },
    { ma: 'CT', ten: 'Cần Thơ' },
  ] },
  { ma: 'HUCABI', ten: 'Công ty Hucabi', module: ['san_xuat'], khu_vuc: [{ ma: 'HCM', ten: 'TP.Hồ Chí Minh' }] },
  { ma: 'METALLA', ten: 'Công ty Metalla', module: ['san_xuat'], khu_vuc: [{ ma: 'HCM', ten: 'TP.Hồ Chí Minh' }] },
];

async function them(bang, rows) {
  const { data, error } = await db.from(bang).insert(rows).select();
  if (error) throw new Error(`${bang}: ${error.message}`);
  return data;
}

async function main() {
  const { data: daCo } = await db.from('he_sinh_thai').select('id').eq('ma', 'PD').maybeSingle();
  if (daCo) { console.log('Đã có HST mã PD — bỏ qua.'); return; }

  const [hst] = await them('he_sinh_thai', [{ ma: 'PD', ten: 'Hệ sinh thái Nhôm kính Phúc Đạt' }]);
  const cts = await them('cong_ty', CONG_TY.map(({ ma, ten }) => ({ he_sinh_thai_id: hst.id, ma, ten })));
  const pbs = await them('phong_ban', CONG_TY.flatMap((c, i) =>
    [...PHONG_BAN_CHUNG, ...(c.module.includes('san_xuat') ? PHONG_BAN_XUONG : [])]
      .map((ten) => ({ cong_ty_id: cts[i].id, ten }))));
  const kvs = await them('khu_vuc', CONG_TY.flatMap((c, i) =>
    c.khu_vuc.map((k) => ({ cong_ty_id: cts[i].id, ma: k.ma, ten: k.ten, dia_chi: k.dia_chi ?? null }))));

  // 031: module đi theo KHỐI (cong_ty_module tự tính) — công ty rời các khối chức năng không có module nào nó dùng
  const { data: khois, error: loiK } = await db.from('khoi').select('id, loai, khoi_module(module:module_id(ma))').eq('he_sinh_thai_id', hst.id);
  if (loiK) throw new Error(`khoi: ${loiK.message}`);
  for (const [i, c] of CONG_TY.entries()) {
    const bo = khois.filter((k) => k.loai === 'chuc_nang' && !k.khoi_module.some((x) => c.module.includes(x.module?.ma))).map((k) => k.id);
    const { error } = await db.from('cong_ty_khoi').delete().eq('cong_ty_id', cts[i].id).in('khoi_id', bo);
    if (error) throw new Error(`cong_ty_khoi ${c.ma}: ${error.message}`);
  }

  // HST không có quản trị thì RLS chặn hết, không ai vào được — gắn sẵn tài khoản chủ.
  const { data: ds, error: loiTk } = await db.auth.admin.listUsers({ perPage: 1000 });
  if (loiTk) throw new Error(`auth: ${loiTk.message}`);
  const tk = ds.users.find((u) => u.email === ADMIN);
  if (!tk) throw new Error(`Chưa có tài khoản ${ADMIN} trên Supabase Auth`);

  const [nv] = await them('nhan_vien', [{
    he_sinh_thai_id: hst.id, auth_user_id: tk.id, ho_ten: 'Nguyễn Quản Trị', email: ADMIN, trang_thai: 'chinh_thuc',
  }]);
  await them('thanh_vien', [{ nhan_vien_id: nv.id, cong_ty_id: cts[0].id, vai_tro: 'quan_tri' }]);
  await them('quan_tri_he_sinh_thai', [{ he_sinh_thai_id: hst.id, nhan_vien_id: nv.id }]);

  console.log(`Xong: HST ${hst.ma}, ${cts.length} công ty, ${pbs.length} phòng ban, ${kvs.length} khu vực.`);
  console.log(`Quản trị HST: ${ADMIN}`);
}

main().catch((e) => { console.error('LỖI:', e.message); process.exit(1); });
