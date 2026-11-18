/**
 * Xử lý hàng đợi tin vào (030): nhặt tin_vao, đọc theo nền tảng, gọi ghi_tin_khach() (khách, hội thoại, thẻ), báo kết quả.
 * Phần riêng của từng nền tảng chỉ nằm ở hàm doc… dưới đây; DB nhận dạng chung.
 */

/** Một sự kiện Messenger → tham số ghi_tin_khach. Tin Page tự gửi (is_echo): khách là người nhận, chiều "ra". */
function docFacebook(taiKhoan, m) {
  const echo = Boolean(m.message?.is_echo);
  const maKhach = String((echo ? m.recipient?.id : m.sender?.id) ?? '');
  if (!maKhach || !m.message?.mid) throw new Error('Sự kiện Facebook thiếu người gửi hoặc mã tin');
  // shortcut: chỉ giữ URL tệp của Facebook (hết hạn sau một thời gian); tải về bucket khi làm khối Tệp.
  const url = (u) => (typeof u === 'string' && u.startsWith('https://') ? u : null);
  const tep = (m.message.attachments || []).map((a) => ({ loai: String(a.type || ''), url: url(a.payload?.url) }));
  return {
    p_kenh: 'facebook', p_tai_khoan: taiKhoan, p_ma_khach: maKhach, p_ten_khach: null, p_chieu: echo ? 'ra' : 'vao',
    p_ma_tin: m.message.mid, p_noi_dung: m.message.text ?? null, p_tep: tep,
    p_luc: new Date(Number(m.timestamp) || Date.now()).toISOString(),
  };
}

/** Một sự kiện Zalo OA → tham số ghi_tin_khach. oa_send_* (OA tự gửi): khách là người nhận, chiều "ra". */
function docZalo(taiKhoan, e) {
  const echo = String(e.event_name || '').startsWith('oa_send');
  const maKhach = String((echo ? e.recipient?.id : e.sender?.id) ?? '');
  const maTin = e.message?.msg_id;
  if (!maKhach || !maTin) throw new Error('Sự kiện Zalo thiếu người gửi hoặc mã tin');
  const url = (u) => (typeof u === 'string' && u.startsWith('https://') ? u : null);
  const tep = (e.message?.attachments || []).map((a) => ({ loai: String(a.type || ''), url: url(a.payload?.url || a.payload?.thumbnail) }));
  return {
    p_kenh: 'zalo', p_tai_khoan: taiKhoan, p_ma_khach: maKhach, p_ten_khach: null, p_chieu: echo ? 'ra' : 'vao',
    p_ma_tin: String(maTin), p_noi_dung: e.message?.text ?? null, p_tep: tep,
    p_luc: new Date(Number(e.timestamp) || Date.now()).toISOString(),
  };
}

const DOC = { facebook: docFacebook, zalo: docZalo };

/** Một lượt: trả số tin đã xử lý (kể cả lỗi). DB lỗi khi nhặt thì ném ra. */
async function xuLyTinVao({ db, toiDa = 50 }) {
  const { data, error } = await db.rpc('tin_vao_nhat', { p_toi_da: toiDa });
  if (error) throw new Error(error.message);
  for (const v of data || []) {
    let loi = null;
    try {
      const doc = DOC[v.kenh];
      if (!doc) throw new Error(`Chưa hỗ trợ kênh ${v.kenh}`);
      const r = await db.rpc('ghi_tin_khach', doc(v.tai_khoan, v.du_lieu));
      if (r.error) throw new Error(r.error.message);
    } catch (e) { loi = e.message || String(e); }
    const x = await db.rpc('tin_vao_xong', { p_id: v.id, p_loi: loi });
    if (x.error) console.error('Thợ tin vào: báo kết quả lỗi:', x.error.message);
  }
  return (data || []).length;
}

module.exports = { xuLyTinVao, docFacebook, docZalo };
