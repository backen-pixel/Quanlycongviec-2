/**
 * Đề nghị khoá / mở khoá tài khoản — HAI NGƯỜI (591, K12): người này đề nghị (POST /api/nhan-vien/:id/khoa), NGƯỜI KHÁC duyệt ở đây.
 * Mọi kiểm tra (khác người đề nghị, khác người đích, quyền quản lý tài khoản) nằm trong hàm SQL; route chỉ chuyển tiếp + cắt phiên Auth.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');
const { banTaiKhoan } = require('../helpers/banTaiKhoan');

const router = express.Router();
const uuid = z.string().uuid();

function idHopLe(req, res) {
  if (!uuid.safeParse(req.params.id).success) { res.status(404).json({ loi: 'Không tìm thấy' }); return false; }
  return true;
}

// Danh sách đề nghị đang chờ mà người gọi xem được (RLS: người quản lý được tài khoản đích); mỗi dòng cho biết mình có tự duyệt được không.
router.get('/', async (req, res) => {
  const { data, error } = await req.db.from('de_nghi_khoa_tai_khoan')
    .select('id, nhan_vien_id, khoa, ly_do, nguoi_de_nghi, de_nghi_luc, cong_ty_id')
    .eq('trang_thai', 'cho').order('de_nghi_luc', { ascending: true }).limit(200);
  if (error) return traLoi(res, error);
  const ids = [...new Set((data || []).flatMap((d) => [d.nhan_vien_id, d.nguoi_de_nghi]))];
  let ten = {};
  if (ids.length) {
    const nv = await req.db.from('nhan_vien').select('id, ho_ten, ma_nv').in('id', ids);
    if (nv.error) return traLoi(res, nv.error);
    ten = Object.fromEntries((nv.data || []).map((n) => [n.id, { ho_ten: n.ho_ten, ma_nv: n.ma_nv }]));
  }
  res.json((data || []).map((d) => ({ ...d, nguoi_dich: ten[d.nhan_vien_id] || null, nguoi_de_nghi_ten: ten[d.nguoi_de_nghi]?.ho_ten || null })));
});

async function xuLy(req, res, dongY) {
  if (!idHopLe(req, res)) return;
  const { data, error } = await req.db.rpc('duyet_khoa_tai_khoan', { p_de_nghi: req.params.id, p_dong_y: dongY });
  if (error) return traLoi(res, error);
  if (dongY && data?.nhan_vien_id) {
    const nv = await req.db.from('nhan_vien').select('auth_user_id').eq('id', data.nhan_vien_id).maybeSingle();
    await banTaiKhoan(nv.data?.auth_user_id, data.khoa === true);
  }
  res.json({ ok: true, trang_thai: data?.trang_thai, bi_khoa: dongY ? data?.khoa === true : undefined });
}

router.post('/:id/duyet', (req, res) => xuLy(req, res, true));
router.post('/:id/tu-choi', (req, res) => xuLy(req, res, false));

router.post('/:id/huy', async (req, res) => {
  if (!idHopLe(req, res)) return;
  const { error } = await req.db.rpc('huy_de_nghi_khoa_tai_khoan', { p_de_nghi: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

module.exports = router;
