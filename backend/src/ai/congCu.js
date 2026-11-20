/**
 * Công cụ CHỈ ĐỌC của trợ lý AI (giai đoạn 1). Mỗi công cụ chạy bằng `ctx.db` = client mang token NGƯỜI DÙNG,
 * nên RLS + phân quyền 6 cấp + quyền riêng tự áp: AI không bao giờ thấy nhiều hơn người đang hỏi.
 * Không trả lương, CCCD, số tài khoản, số điện thoại (giảm dữ liệu cá nhân gửi ra ngoài — NĐ 13/2023).
 * Thêm công cụ: khai báo ở đây (schema zod để kiểm đầu vào do mô hình sinh ra + input_schema gửi cho mô hình).
 */
const { z } = require('zod');
const { timHuongDan } = require('./huongDan');

/**
 * Che số điện thoại / số giấy tờ lọt trong chữ người dùng gõ (bình luận, mô tả) trước khi gửi mô hình — N4 docs/07.
 * shortcut: chỉ bắt dạng số VN phổ biến (0xxx / +84, 12 số CCCD), chưa bắt email hay số tài khoản ngân hàng.
 */
const che = (s) => s
  .replace(/(?<![\w-])(?:\+?84|0)(?:[\s.-]?\d){8,10}(?![\w-])/g, '[SĐT]')
  .replace(/(?<![\w-])\d{12}(?![\w-])/g, '[số giấy tờ]');

const NGAY = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày dạng YYYY-MM-DD');
// ký tự đặc biệt của bộ lọc PostgREST (or=…) — bỏ đi để từ khoá không phá cú pháp
const sach = (s) => s.replace(/[,()*%\\:"']/g, ' ').trim().slice(0, 100);
const loi = (e) => { throw new Error(e.message || String(e)); };
const ra = (x) => {
  const s = JSON.stringify(x);
  return s.length > 12000 ? `${s.slice(0, 12000)}… (cắt bớt, hãy hỏi hẹp hơn)` : s;
};

async function tenNguoi(db, ids) {
  const ds = [...new Set(ids.filter(Boolean))];
  if (!ds.length) return {};
  const { data } = await db.from('nhan_vien').select('id, ho_ten').in('id', ds);
  return Object.fromEntries((data || []).map((r) => [r.id, r.ho_ten]));
}

async function dsViec(db, q, ctx) {
  const { data, error } = await q.limit(20);
  if (error) loi(error);
  const ten = await tenNguoi(db, data.map((r) => r.phu_trach_id));
  return data.map(({ phu_trach_id: p, module: m, buoc: b, ...r }) => ({ ...r, module: m?.ten, giai_doan: b?.ten, phu_trach: ten[p] || null,
    link: m?.ma ? `/modules/${m.ma}?record=${r.id}` : null, cong_ty: ctx.congTy }));
}
const COT_VIEC = 'id, so, tieu_de, han_chot, uu_tien, cap_nhat_luc, ket_thuc_luc, phu_trach_id, module:module!inner(ten, ma), buoc:module_buoc(ten, loai)';

/**
 * Một việc cho AI đọc: chi_tiet_ban_ghi() bằng token người dùng (tự chặn khi không có quyền), bỏ tiền và mã nội bộ,
 * dòng thời gian 30 mục mới nhất, che SĐT. Dùng chung cho công cụ viec_dang_mo và POST /api/ai/viet.
 */
async function docViec(ctx, id) {
  // p_khong_tien: không đọc giá trị → không ghi nhật ký "đã xem giá trị tiền" cho lần AI đọc (026)
  const ct = await ctx.db.rpc('chi_tiet_ban_ghi', { p_id: id, p_khong_tien: true });
  if (ct.error) loi(ct.error);
  const d = ct.data;
  const [v] = await dsViec(ctx.db, ctx.db.from('ban_ghi').select(COT_VIEC).eq('id', id), ctx);
  return {
    cong_ty_id: d.cong_ty_id,
    viec: {
      so: d.so, tieu_de: d.tieu_de, mo_ta: d.mo_ta, module: v?.module, giai_doan: v?.giai_doan, phu_trach: d.phu_trach,
      han_chot: d.han_chot, uu_tien: d.uu_tien, tao_luc: d.tao_luc, nguoi_tao: d.nguoi_tao_ten, ket_thuc_luc: d.ket_thuc_luc, link: v?.link,
      nguoi_tham_gia: d.nguoi.filter((n) => n.vai === 'tham_gia').map((n) => n.ho_ten),
      quyen_cua_nguoi_hoi: { sua: d.quyen.sua, chuyen_giai_doan: d.quyen.chuyen_buoc },
      quy_trinh: d.lien_ket.map(({ id: _i, module_ma: _m, mo_duoc: _o, ...x }) => x),
      cho_duyet: d.cho_duyet.map(({ id: _i, ...x }) => x),
      dong_thoi_gian: d.dong_thoi_gian.slice(0, 30),
    },
  };
}

const CONG_CU = [
  {
    name: 'tim_nhan_vien',
    nhan: 'Đang tìm nhân viên',
    description: 'Tìm đồng nghiệp đang làm ở công ty hiện tại theo tên, mã nhân viên hoặc email (gõ một phần cũng được, '
      + 'tên tiếng Việt cần đúng dấu). Trả chức danh, phòng ban, khu vực, vai trò, người quản lý trực tiếp, email công việc. '
      + 'Không có lương, CCCD, số điện thoại. Chỉ thấy người mà người hỏi được phép xem.',
    input_schema: { type: 'object', properties: { tu_khoa: { type: 'string', description: 'Tên, mã NV hoặc email' } }, required: ['tu_khoa'], additionalProperties: false },
    schema: z.object({ tu_khoa: z.string().min(1).max(100) }),
    async chay(ctx, { tu_khoa }) {
      const k = sach(tu_khoa);
      if (!k) return 'Từ khoá trống';
      const { data, error } = await ctx.db.from('v_nhan_vien')
        .select('ma_nv, ho_ten, email, chuc_danh, phong_ban, khu_vuc, vai_tro, quan_ly, trang_thai, ngay_vao')
        .eq('cong_ty_id', ctx.congTyId).eq('con_lam', true)
        .or(`ho_ten.ilike.%${k}%,ma_nv.ilike.%${k}%,email.ilike.%${k}%`).order('ho_ten').limit(15);
      if (error) loi(error);
      return ra(data.length ? data : 'Không tìm thấy ai khớp (hoặc bạn không có quyền xem).');
    },
  },
  {
    name: 'viec_cua_toi',
    nhan: 'Đang xem việc của bạn',
    description: 'Danh sách việc (CRM, sản xuất, lắp đặt…) mà người hỏi đang phụ trách và chưa kết thúc, kèm giai đoạn và hạn chót.',
    input_schema: { type: 'object', properties: {}, additionalProperties: false },
    schema: z.object({}),
    async chay(ctx) {
      return ra(await dsViec(ctx.db, ctx.db.from('ban_ghi').select(COT_VIEC).eq('cong_ty_id', ctx.congTyId)
        .eq('phu_trach_id', ctx.toi).is('ket_thuc_luc', null).order('han_chot', { ascending: true, nullsFirst: false }), ctx));
    },
  },
  {
    name: 'tim_viec',
    nhan: 'Đang tìm việc',
    description: 'Tìm việc / cơ hội / lệnh trong các module của công ty theo từ khoá tiêu đề. module: crm | san_xuat | ldvc '
      + '(bỏ trống = mọi module). dang_mo=false để gồm cả việc đã kết thúc. Tối đa 20 dòng; không có giá trị tiền.',
    input_schema: { type: 'object', properties: {
      tu_khoa: { type: 'string', description: 'Từ khoá trong tiêu đề (có thể bỏ trống)' },
      module: { type: 'string', description: 'Mã module: crm, san_xuat, ldvc' },
      dang_mo: { type: 'boolean', description: 'Chỉ việc chưa kết thúc (mặc định true)' },
    }, additionalProperties: false },
    schema: z.object({ tu_khoa: z.string().max(100).optional(), module: z.string().max(40).optional(), dang_mo: z.boolean().optional() }),
    async chay(ctx, { tu_khoa, module, dang_mo }) {
      let q = ctx.db.from('ban_ghi').select(COT_VIEC).eq('cong_ty_id', ctx.congTyId).order('cap_nhat_luc', { ascending: false });
      if (tu_khoa && sach(tu_khoa)) q = q.ilike('tieu_de', `%${sach(tu_khoa)}%`);
      if (module) q = q.eq('module.ma', module);
      if (dang_mo !== false) q = q.is('ket_thuc_luc', null);
      const ds = await dsViec(ctx.db, q, ctx);
      return ra(ds.length ? ds : 'Không có việc nào khớp (hoặc bạn không có quyền xem).');
    },
  },
  {
    name: 'lich_vang',
    nhan: 'Đang xem lịch nghỉ',
    description: 'Ai trong công ty nghỉ phép (đơn đã duyệt) trong khoảng ngày — chỉ tên và ngày, không có lý do. Tối đa 62 ngày.',
    input_schema: { type: 'object', properties: {
      tu: { type: 'string', description: 'Từ ngày YYYY-MM-DD' }, den: { type: 'string', description: 'Đến ngày YYYY-MM-DD' },
    }, required: ['tu', 'den'], additionalProperties: false },
    schema: z.object({ tu: NGAY, den: NGAY }),
    async chay(ctx, { tu, den }) {
      const { data, error } = await ctx.db.rpc('lich_vang', { p_cong_ty: ctx.congTyId, p_tu: tu, p_den: den });
      if (error) loi(error);
      return ra(data?.length ? data : 'Không ai nghỉ trong khoảng này.');
    },
  },
  {
    name: 'phep_cua_toi',
    nhan: 'Đang xem số ngày phép',
    description: 'Số ngày phép năm của người hỏi: được hưởng, đã dùng, đang chờ duyệt, còn lại.',
    input_schema: { type: 'object', properties: { nam: { type: 'integer', description: 'Năm (mặc định năm nay)' } }, additionalProperties: false },
    schema: z.object({ nam: z.number().int().min(2000).max(2100).optional() }),
    async chay(ctx, { nam }) {
      const { data, error } = await ctx.db.rpc('so_du_phep', { p_nv: ctx.toi, ...(nam && { p_nam: nam }) });
      if (error) loi(error);
      return ra(data);
    },
  },
  {
    name: 'viec_cho_toi_duyet',
    nhan: 'Đang xem việc chờ duyệt',
    description: 'Các yêu cầu duyệt trong quy trình đang chờ chính người hỏi duyệt (tóm tắt, không có tiền).',
    input_schema: { type: 'object', properties: {}, additionalProperties: false },
    schema: z.object({}),
    async chay(ctx) {
      const { data, error } = await ctx.db.rpc('ds_cho_duyet');
      if (error) loi(error);
      // ds_cho_duyet trả mọi công ty người hỏi duyệt được — chỉ giữ công ty đã qua ai_bat_dau (công ty khác có thể tắt AI)
      const ds = (data || []).filter((r) => r.cong_ty_id === ctx.congTyId);
      return ra(ds.length ? ds : 'Không có yêu cầu nào chờ bạn duyệt.');
    },
  },
  {
    name: 'co_cau_to_chuc',
    nhan: 'Đang xem cơ cấu tổ chức',
    description: 'Cơ cấu công ty hiện tại: phòng ban (số người), khu vực, và người giữ vai trò quản lý '
      + '(Quản lý công ty / phòng ban / khu vực / nhóm) kèm phòng ban, khu vực của họ.',
    input_schema: { type: 'object', properties: {}, additionalProperties: false },
    schema: z.object({}),
    async chay(ctx) {
      const [pb, kv, nv] = await Promise.all([
        ctx.db.from('phong_ban').select('id, ten').eq('cong_ty_id', ctx.congTyId).eq('dang_hoat_dong', true).order('ten'),
        ctx.db.from('khu_vuc').select('ten, dia_chi').eq('cong_ty_id', ctx.congTyId).eq('dang_hoat_dong', true).order('ten'),
        ctx.db.from('v_nhan_vien').select('ho_ten, vai_tro, phong_ban_id, phong_ban, khu_vuc').eq('cong_ty_id', ctx.congTyId)
          .eq('con_lam', true).neq('trang_thai', 'nghi_viec').limit(5000),
      ]);
      const e = pb.error || kv.error || nv.error;
      if (e) loi(e);
      const QL = ['quan_tri', 'quan_ly_phong_ban', 'quan_ly_khu_vuc', 'quan_ly_nhom'];
      return ra({
        cong_ty: ctx.congTy,
        phong_ban: pb.data.map((p) => ({ ten: p.ten, so_nguoi: nv.data.filter((n) => n.phong_ban_id === p.id).length })),
        khu_vuc: kv.data,
        quan_ly: nv.data.filter((n) => QL.includes(n.vai_tro)).map(({ phong_ban_id: _, ...n }) => n),
        tong_nguoi_dang_lam: nv.data.length,
      });
    },
  },
  {
    name: 'huong_dan',
    nhan: 'Đang tra hướng dẫn',
    description: 'Hướng dẫn dùng QLCV2: làm một việc ở màn hình nào, menu nào, các bước bấm. Dùng khi người hỏi "làm X ở đâu / thế nào" '
      + '(xin nghỉ phép, thêm nhân viên, xem phiếu lương, tạo việc CRM, đổi mật khẩu…). Chỉ trả việc người hỏi có quyền làm; '
      + 'việc thiếu quyền nằm trong "can_quyen". Hệ thống tự hiện nút "Dẫn tôi tới" cho kết quả đầu — không cần chép đường dẫn.',
    input_schema: { type: 'object', properties: { cau_hoi: { type: 'string', description: 'Việc người dùng muốn làm, bằng lời của họ' } }, required: ['cau_hoi'], additionalProperties: false },
    schema: z.object({ cau_hoi: z.string().min(1).max(300) }),
    async chay(ctx, { cau_hoi: cauHoi }) {
      const md = await ctx.db.from('module').select('ma, ten, cong_ty_module!inner(cong_ty_id)')
        .eq('cong_ty_module.cong_ty_id', ctx.congTyId).eq('dang_hoat_dong', true);
      if (md.error) loi(md.error);
      const ung = timHuongDan(cauHoi, md.data).slice(0, 5);
      if (!ung.length) return 'Không có hướng dẫn khớp. Hãy hỏi lại người dùng muốn làm việc gì, hoặc gợi ý họ mở App Hub.';
      const laQtHst = ung.some((v) => v.quyen === 'quan_tri_hst') && ((await ctx.db.rpc('hst_toi_quan_tri')).data || []).length > 0;
      const duoc = await Promise.all(ung.map(async (v) => {
        if (!v.quyen) return true;
        if (v.quyen === 'quan_tri_hst') return laQtHst;
        const r = await ctx.db.rpc('co_quyen', { p_cong_ty: ctx.congTyId, p_quyen: v.quyen });
        return r.data === true;
      }));
      const ketQua = ung.filter((_, i) => duoc[i]).slice(0, 3);
      if (ketQua[0]) ctx.gui?.('dan_duong', { viec: ketQua[0].viec, duong_dan: ketQua[0].duong_dan, nut: ketQua[0].nut || null });
      return ra({
        ket_qua: ketQua.map((v) => ({ viec: v.viec, menu: v.menu, duong_dan: v.duong_dan, cac_buoc: v.buoc })),
        can_quyen: ung.filter((_, i) => !duoc[i]).map((v) => v.viec),
      });
    },
  },
  {
    name: 'viec_dang_mo',
    nhan: 'Đang đọc việc bạn đang mở',
    description: 'Chi tiết việc (thẻ CRM / sản xuất / lắp đặt…) mà người hỏi đang mở trên màn hình: giai đoạn, phụ trách, hạn, người tham gia, '
      + 'quy trình liên module (đã bàn giao đi đâu, đang ở đâu), yêu cầu chờ duyệt, dòng thời gian (bình luận, chuyển giai đoạn). '
      + 'Dùng cho câu hỏi "việc này…", "thẻ này…", "đang kẹt ở đâu". Không có giá trị tiền.',
    input_schema: { type: 'object', properties: {}, additionalProperties: false },
    schema: z.object({}),
    async chay(ctx) {
      if (!ctx.banGhiId) return 'Người hỏi không mở việc nào trên màn hình. Hãy dùng tim_viec hoặc hỏi họ việc nào.';
      // ban_ghi_id do client gửi: thẻ phải thuộc đúng công ty đã qua ai_bat_dau (công ty khác có thể tắt AI) — B11 / AI-4
      const v = await docViec(ctx, ctx.banGhiId);
      if (v.cong_ty_id !== ctx.congTyId) return 'Việc đang mở thuộc công ty khác — chuyển công ty rồi hỏi lại.';
      // liên kết quy trình sang công ty khác cũng không đưa cho AI (lien_ket chỉ có tên công ty, so với tên đã qua ai_bat_dau)
      v.viec.quy_trinh = v.viec.quy_trinh.filter((x) => x.cong_ty === ctx.congTy);
      return che(ra(v.viec));
    },
  },
];

const THEO_TEN = Object.fromEntries(CONG_CU.map((c) => [c.name, c]));
// Định nghĩa gửi cho mô hình: thứ tự cố định (giữ prompt cache), không kèm hàm / schema zod.
const DINH_NGHIA = CONG_CU.map(({ name, description, input_schema: s }) => ({ name, description, input_schema: s, eager_input_streaming: true }));

module.exports = { THEO_TEN, DINH_NGHIA, docViec, che };
