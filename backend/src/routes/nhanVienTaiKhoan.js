/**
 * Tài khoản đăng nhập của một nhân viên: cấp, đặt lại mật khẩu, khoá / mở khoá.
 * NGOẠI LỆ DUY NHẤT dùng khoá service trong API (Supabase Auth admin không làm được bằng token người dùng).
 * Luôn kiểm quyền TRƯỚC bằng token người gọi: co_the_quan_ly_tai_khoan() — chặn nhân sự đụng tài khoản quản trị.
 */
const express = require('express');
const { z } = require('zod');
const { supabaseQuanTri } = require('../config/supabase');
const { traLoi } = require('../helpers/loiSupabase');
const { matKhauTam } = require('../helpers/matKhau');
const { banTaiKhoan } = require('../helpers/banTaiKhoan');

const router = express.Router({ mergeParams: true });

async function nguoiDich(req, res) {
  const id = req.params.id;
  if (!z.string().uuid().safeParse(id).success) { res.status(404).json({ loi: 'Không tìm thấy' }); return null; }
  const [quyen, nv] = await Promise.all([
    req.db.rpc('co_the_quan_ly_tai_khoan', { p_nv: id }),
    req.db.from('nhan_vien').select('id, email, auth_user_id, trang_thai').eq('id', id).maybeSingle(),
  ]);
  if (quyen.error || nv.error) { traLoi(res, quyen.error || nv.error); return null; }
  if (!nv.data) { res.status(404).json({ loi: 'Không tìm thấy' }); return null; }
  if (!quyen.data) { res.status(403).json({ loi: 'Bạn không quản lý được tài khoản của người này' }); return null; }
  return nv.data;
}

router.post('/tai-khoan', async (req, res) => {
  const nv = await nguoiDich(req, res); if (!nv) return;
  if (nv.auth_user_id) return res.status(409).json({ loi: 'Nhân viên đã có tài khoản' });
  if (!nv.email) return res.status(400).json({ loi: 'Cần nhập email công việc trước khi cấp tài khoản' });
  if (nv.trang_thai === 'nghi_viec') return res.status(400).json({ loi: 'Nhân viên đã nghỉ việc' });
  const qt = supabaseQuanTri();
  const matKhau = matKhauTam();
  const { data, error } = await qt.auth.admin.createUser({ email: nv.email, password: matKhau, email_confirm: true });
  if (error) return res.status(409).json({ loi: 'Email này đã có tài khoản trong hệ thống' });
  const { error: e2 } = await qt.from('nhan_vien').update({ auth_user_id: data.user.id, phai_doi_mat_khau: true }).eq('id', nv.id);
  if (e2) { await qt.auth.admin.deleteUser(data.user.id); return traLoi(res, e2); }
  res.status(201).json({ email: nv.email, mat_khau_tam: matKhau }); // chỉ trả MỘT lần
});

router.post('/dat-lai-mat-khau', async (req, res) => {
  const nv = await nguoiDich(req, res); if (!nv) return;
  if (!nv.auth_user_id) return res.status(400).json({ loi: 'Nhân viên chưa có tài khoản' });
  const matKhau = matKhauTam();
  const qt = supabaseQuanTri();
  const { error } = await qt.auth.admin.updateUserById(nv.auth_user_id, { password: matKhau });
  if (error) { console.error('[dat-lai-mat-khau]', error.message); return res.status(500).json({ loi: 'Không đặt lại được mật khẩu' }); }
  // mật khẩu tạm → bắt người đó tự đổi ở lần đăng nhập kế tiếp (DB chặn mọi dữ liệu tới khi đổi)
  await qt.from('nhan_vien').update({ phai_doi_mat_khau: true }).eq('id', nv.id);
  res.json({ email: nv.email, mat_khau_tam: matKhau });
});

// 591 (K12): khoá / mở khoá cần HAI NGƯỜI. Route này chỉ TẠO ĐỀ NGHỊ (202, chờ người khác duyệt ở /api/de-nghi-khoa/:id/duyet).
// Ngoại lệ: { khan: true } (chỉ khoá) = quản trị HST khoá ngay vì tài khoản bị chiếm — bắt buộc lý do, DB ghi nhật ký KHOA_KHAN.
router.post('/khoa', async (req, res) => {
  const kq = z.object({ khoa: z.boolean(), ly_do: z.string().trim().min(5).max(500), khan: z.boolean().optional() })
    .strict().safeParse(req.body ?? {});
  if (!kq.success) return res.status(400).json({ loi: 'Cần khoa (true / false) và lý do 5–500 ký tự' });
  const { khoa, ly_do, khan } = kq.data;
  if (khan && !khoa) return res.status(400).json({ loi: 'Khoá khẩn cấp chỉ để khoá; mở khoá luôn cần hai người' });
  const nv = await nguoiDich(req, res); if (!nv) return;
  if (khan) {
    const { error } = await req.db.rpc('khoa_khan_tai_khoan', { p_nv: nv.id, p_ly_do: ly_do });
    if (error) return traLoi(res, error);
    await banTaiKhoan(nv.auth_user_id, true);
    return res.json({ ok: true, bi_khoa: true, khan: true });
  }
  const { data, error } = await req.db.rpc('de_nghi_khoa_tai_khoan', { p_nv: nv.id, p_khoa: khoa, p_ly_do: ly_do });
  if (error) return traLoi(res, error);
  res.status(202).json({ ok: true, cho_duyet: true, de_nghi_id: data, khoa });
});

module.exports = router;
