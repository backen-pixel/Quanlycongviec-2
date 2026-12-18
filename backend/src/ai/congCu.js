/**
 * Công cụ CHỈ ĐỌC của trợ lý AI (giai đoạn 1). Mỗi công cụ chạy bằng `ctx.db` = client mang token NGƯỜI DÙNG,
 * nên RLS + phân quyền 6 cấp + quyền riêng tự áp: AI không bao giờ thấy nhiều hơn người đang hỏi.
 * Không trả lương, CCCD, số tài khoản, số điện thoại (giảm dữ liệu cá nhân gửi ra ngoài — NĐ 13/2023).
 * Thêm công cụ: khai báo ở đây (schema zod để kiểm đầu vào do mô hình sinh ra + input_schema gửi cho mô hình).
 */
const { z } = require('zod');
const { timHuongDan } = require('./huongDan');

const boDau = (s) => String(s ?? '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/đ/gi, 'd').toLowerCase();
/** 260: thẻ Sản xuất người hỏi xem được (mọi công ty mình thuộc) — tra_san_xuat() chạy bằng token người hỏi, không tiền, không SĐT.
 *  Lọc từ khoá không dấu ở đây: tên thẻ, khách, phân loại, công ty xưởng, #số. */
async function dsSanXuat(ctx, { tu_khoa: tu, chi_tre: tre } = {}) {
  const { data, error } = await ctx.db.rpc('tra_san_xuat', { p_chi_tre: !!tre });
  if (error) loi(error);
  const ma = tu?.trim().replace(/^#/, '');
  const cac = boDau(tu || '').split(/\s+/).filter(Boolean);
  const khop = (x) => (ma && /^\d+$/.test(ma) ? String(x.so) === ma
    : cac.every((t) => boDau([x.tieu_de, x.khach, x.phan_loai, x.cong_ty, x.giai_doan].join(' ')).includes(t)));
  return data.filter(khop).slice(0, 20).map(({ id, ...x }) => ({ ...x, link: `/modules/san_xuat?record=${id}` }));
}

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
      // 226: dòng bình luận có thêm id, cua_toi, tep { id, duong… } — mô hình chỉ cần tên tệp
      dong_thoi_gian: d.dong_thoi_gian.slice(0, 30).map(({ id: _i, cua_toi: _c, tep, ...x }) => (tep?.length ? { ...x, tep: tep.map((t) => t.ten) } : x)),
    },
  };
}

// 287: hành trình 7 chặng và dự báo của ds_du_an — cùng chữ với trang Dự án (frontend/src/lib/duAn.js)
const CHANG7 = { cho_ban_giao: 'Chốt bản vẽ', cho_xuong_nhan: 'Chờ xưởng nhận', san_xuat: 'Đang sản xuất', cho_giao: 'Chờ giao',
  giao_lap: 'Đang lắp', cho_thu_tien: 'Chờ thu tiền', xong: 'Hoàn thành' };   // 610: tên theo trục chính
const DU_BAO = { dung: 'Đúng tiến độ', nguy_co: 'Nguy cơ trễ', tre: 'Trễ hạn', chua_han: 'Chưa có hạn' };
const TEN_KHAU = { crm: 'CRM', san_xuat: 'Sản xuất', ldvc: 'Lắp đặt' };
/** Lọc dự án theo #số (đúng mã deal) hoặc từ khoá không dấu: tên deal, khách, phụ trách, tên thẻ / công ty trong chuỗi. */
function khopDuAn(tu) {
  const ma = tu?.trim().replace(/^#/, '');
  const cac = boDau(tu || '').split(/\s+/).filter(Boolean);
  return (p) => (ma && /^\d+$/.test(ma) ? String(p.so) === ma
    : cac.every((t) => boDau([p.tieu_de, p.khach, p.phu_trach, ...p.the.map((x) => `${x.tieu_de} ${x.cong_ty}`)].join(' ')).includes(t)));
}
async function dsDuAn(ctx) {
  const { data, error } = await ctx.db.rpc('ds_du_an', { p_cong_ty: ctx.congTyId });
  if (error) loi(error);
  return data;
}
// 287: nhãn một dòng du_an_can_xu_ly — cùng chữ với nhanCanXuLy (frontend/src/lib/duAn.js)
const NHAN_CAN_XU_LY = {
  tre: (n) => `Trễ ${n} ngày`, phat_sinh_qua_han: (n) => `Phát sinh quá hạn ${n} ngày`, chot_chua_ban_giao: (n) => `Chốt ${n} ngày, chưa bàn giao`,
  xuong_chua_nhan: (n) => `Xưởng chưa nhận ${n} ngày`, sx_xong_chua_co_doi_lap: (n) => `Sản xuất xong ${n} ngày, chưa có đội lắp`,
  nguy_co: (n) => (n ? `Còn ${n} ngày tới hạn` : 'Hạn hôm nay'),
};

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
  // 260 (docs/18 §5.2): đọc Sản xuất — dùng chung cho Trợ lý AI và cổng MCP
  {
    name: 'the_san_xuat',
    nhan: 'Đang tra thẻ sản xuất',
    description: 'Tra thẻ / lệnh Sản xuất (xưởng) người hỏi xem được, ở mọi công ty xưởng họ thuộc: giai đoạn, hạn, ngày lắp hẹn khách, đã tiếp nhận chưa, '
      + 'phụ trách, phân loại (Tủ bếp / Cửa…), số việc xong / tổng, việc đang chặn chuyển giai đoạn, trễ hạn chưa. Dùng cho "đơn của khách X tới đâu", '
      + '"lệnh #12 thế nào", "xưởng đang làm gì". tu_khoa: tên khách / tên thẻ / phân loại / #số (bỏ trống = thẻ mới cập nhật). Tối đa 20; không có tiền, không SĐT.',
    input_schema: { type: 'object', properties: { tu_khoa: { type: 'string', description: 'Tên khách, tên thẻ, phân loại hoặc #số thẻ' } }, additionalProperties: false },
    schema: z.object({ tu_khoa: z.string().max(100).optional() }),
    async chay(ctx, vao) {
      const ds = await dsSanXuat(ctx, vao);
      return che(ra(ds.length ? ds : 'Không có thẻ Sản xuất nào khớp (hoặc bạn không có quyền xem Sản xuất).'));
    },
  },
  {
    name: 'xuong_tre_han',
    nhan: 'Đang xem thẻ sản xuất trễ hạn',
    description: 'Thẻ Sản xuất đang làm đã QUÁ HẠN hoặc tới hạn trong 2 ngày (trường "tre" = đã quá hạn), kèm giai đoạn, ngày lắp, việc đang chặn. '
      + 'Dùng cho "xưởng trễ mấy đơn", "đơn nào sắp trễ", "tuần này cần đẩy đơn nào". Tối đa 20; không có tiền, không SĐT.',
    input_schema: { type: 'object', properties: {}, additionalProperties: false },
    schema: z.object({}),
    async chay(ctx) {
      const ds = await dsSanXuat(ctx, { chi_tre: true });
      return che(ra(ds.length ? { qua_han: ds.filter((x) => x.tre).length, toi_han_2_ngay: ds.filter((x) => !x.tre).length, the: ds }
        : 'Không có thẻ Sản xuất nào trễ hoặc sắp tới hạn (trong phạm vi bạn xem được).'));
    },
  },
  // 262: lịch giao / lắp (module Lắp đặt – Vận chuyển)
  {
    name: 'lich_lap',
    nhan: 'Đang xem lịch giao / lắp',
    description: 'Lịch giao hàng và lắp đặt (thẻ Lắp đặt – Vận chuyển) người hỏi xem được trong khoảng ngày: ngày giao, ngày lắp, giai đoạn, '
      + 'phụ trách, đội tham gia, đã tiếp nhận chưa. Dùng cho "thứ năm đội A lắp những đâu", "tuần này giao mấy đơn". tu / den dạng YYYY-MM-DD '
      + '(tối đa 62 ngày; bỏ trống = 7 ngày từ hôm nay). Không có tiền.',
    input_schema: { type: 'object', properties: { tu: { type: 'string', description: 'Từ ngày YYYY-MM-DD' }, den: { type: 'string', description: 'Đến ngày YYYY-MM-DD' } },
      additionalProperties: false },
    schema: z.object({ tu: NGAY.optional(), den: NGAY.optional() }).refine((x) => !x.tu || !x.den || x.tu <= x.den, 'tu phải trước den')
      .refine((x) => !x.tu || !x.den || (Date.parse(x.den) - Date.parse(x.tu)) / 864e5 <= 62, 'Tối đa 62 ngày'),
    async chay(ctx, { tu, den }) {
      const hom = new Date(Date.now() + 7 * 3600e3).toISOString().slice(0, 10);   // ngày theo giờ Việt Nam
      const t = tu || hom;
      const d = den || new Date(Date.parse(t) + 6 * 864e5).toISOString().slice(0, 10);
      const { data, error } = await ctx.db.rpc('tra_lap_dat', { p_tu: t, p_den: d });
      if (error) loi(error);
      const ds = data.map(({ id, ...x }) => ({ ...x, link: `/modules/ldvc?record=${id}` }));
      return che(ra(ds.length ? { tu: t, den: d, so_the: ds.length, the: ds } : `Không có lịch giao / lắp nào từ ${t} đến ${d} (trong phạm vi bạn xem được).`));
    },
  },
  // 272: kế hoạch xưởng — đơn xếp theo ngày dự kiến xong, sức làm, ngày quá tải, đơn chưa xếp / trễ kế hoạch
  {
    name: 'ke_hoach_xuong',
    nhan: 'Đang xem kế hoạch sản xuất',
    description: 'Kế hoạch sản xuất (lịch xưởng) người hỏi xem được, mọi công ty xưởng họ thuộc: mỗi ngày các đơn xưởng dự kiến làm xong, sức làm (đơn / ngày), '
      + 'ngày quá tải, đơn chưa xếp lịch hoặc trễ kế hoạch, ngày lắp / lấy hàng. Dùng cho "tuần này xưởng làm mấy đơn", "ngày nào quá tải", "đơn nào chưa xếp lịch". '
      + 'tu / den dạng YYYY-MM-DD (tối đa 62 ngày; bỏ trống = 7 ngày từ hôm nay). Không có tiền.',
    input_schema: { type: 'object', properties: { tu: { type: 'string', description: 'Từ ngày YYYY-MM-DD' }, den: { type: 'string', description: 'Đến ngày YYYY-MM-DD' } },
      additionalProperties: false },
    schema: z.object({ tu: NGAY.optional(), den: NGAY.optional() }).refine((x) => !x.tu || !x.den || x.tu <= x.den, 'tu phải trước den')
      .refine((x) => !x.tu || !x.den || (Date.parse(x.den) - Date.parse(x.tu)) / 864e5 <= 62, 'Tối đa 62 ngày'),
    async chay(ctx, { tu, den }) {
      const hom = new Date(Date.now() + 7 * 3600e3).toISOString().slice(0, 10);   // ngày theo giờ Việt Nam
      const t = tu || hom;
      const d = den || new Date(Date.parse(t) + 6 * 864e5).toISOString().slice(0, 10);
      const { data, error } = await ctx.db.rpc('ke_hoach_xuong', { p_cong_ty: null, p_tu: t, p_den: d });
      if (error) loi(error);
      const gon = ({ id, sua: _s, cong_ty_id: _c, ...x }) => ({ ...x, link: `/modules/san_xuat?record=${id}` });
      const xep = data.the.filter((x) => x.ngay_xong_kh && x.ngay_xong_kh >= t);
      const theoNgay = {};
      for (const x of xep) (theoNgay[x.ngay_xong_kh] ||= []).push(x);
      const qua = Object.entries(theoNgay).flatMap(([n, ds]) => [...new Set(ds.map((x) => x.cong_ty_id))]
        .filter((c) => data.suc_lam[c] && ds.filter((x) => x.cong_ty_id === c).length > data.suc_lam[c]).map(() => n));
      if (!data.the.length) return `Không có đơn Sản xuất nào trong kế hoạch từ ${t} đến ${d} (trong phạm vi bạn xem được).`;
      return che(ra({ tu: t, den: d, suc_lam_moi_ngay: data.suc_lam, ngay_qua_tai: [...new Set(qua)].sort(),
        theo_ngay: Object.fromEntries(Object.entries(theoNgay).sort().map(([n, ds]) => [n, ds.map(gon)])),
        chua_xep_hoac_tre_ke_hoach: data.the.filter((x) => !x.ket_thuc && (!x.ngay_xong_kh || x.ngay_xong_kh < t)).map(gon) }));
    },
  },
  // 264: kho + vật tư chờ — không giá
  {
    name: 'ton_kho',
    nhan: 'Đang xem tồn kho',
    description: 'Tồn kho (số lượng) theo mặt hàng và kho, ở mọi công ty người hỏi có quyền xem kho. tu_khoa: tên / mã hàng không dấu '
      + '(bỏ trống = toàn bộ, tối đa 40 dòng). Dùng cho "còn bao nhiêu ván MDF", "kho còn gì". Không có giá trị tiền.',
    input_schema: { type: 'object', properties: { tu_khoa: { type: 'string', description: 'Tên hoặc mã hàng' } }, additionalProperties: false },
    schema: z.object({ tu_khoa: z.string().max(100).optional() }),
    async chay(ctx, { tu_khoa: tu }) {
      const { data, error } = await ctx.db.rpc('tra_ton_kho');
      if (error) loi(error);
      const cac = boDau(tu || '').split(/\s+/).filter(Boolean);
      const ds = data.filter((x) => cac.every((t) => boDau(`${x.hang} ${x.ma || ''}`).includes(t))).slice(0, 40);
      return ra(ds.length ? ds : 'Không có mặt hàng nào khớp trong kho (hoặc bạn không có quyền xem kho).');
    },
  },
  {
    name: 'vat_tu_cho',
    nhan: 'Đang xem vật tư chờ về',
    description: 'Vật tư đã yêu cầu cho thẻ Sản xuất nhưng chưa về (chờ mua / đã đặt, kèm số đơn mua và ngày hẹn giao), xếp theo ngày cần. '
      + 'Dùng cho "đơn nào đang chờ vật tư", "vật tư của đơn chị Lan về chưa". Tối đa 40 dòng; không có giá.',
    input_schema: { type: 'object', properties: {}, additionalProperties: false },
    schema: z.object({}),
    async chay(ctx) {
      const { data, error } = await ctx.db.rpc('tra_vat_tu_cho');
      if (error) loi(error);
      const ds = data.slice(0, 40).map(({ the_id: id, ...x }) => ({ ...x, link: `/modules/san_xuat?record=${id}` }));
      return che(ra(ds.length ? ds : 'Không có vật tư nào đang chờ về (trong phạm vi bạn xem được).'));
    },
  },
  // 265 (docs/19): phát sinh toàn dự án — ds_phat_sinh(công ty đang hỏi, không module): mọi module + thẻ xưởng / đội lắp liên kết mà người hỏi xem được
  {
    name: 'phat_sinh_du_an',
    nhan: 'Đang xem phát sinh của các dự án',
    description: 'Việc phát sinh (phân công phát sinh, lệnh /task) trên mọi thẻ CRM / Sản xuất / Lắp đặt của công ty đang hỏi, kể cả thẻ xưởng liên kết với deal '
      + 'mà người hỏi xem được: việc, thẻ, module, công ty, deal gốc, loại, có phí hay không (không có số tiền), người nhận, hạn, trạng thái, quá hạn. '
      + 'Dùng cho "dự án nào có phát sinh quá hạn", "phát sinh của chị Lan tới đâu", "xưởng còn phát sinh gì". tu_khoa lọc theo tên việc / thẻ / deal gốc / '
      + 'người / loại / module; chi_qua_han = chỉ việc đã quá hạn; mặc định chỉ việc chưa xong (ca_da_xong = gồm cả đã xong). Tối đa 30; không SĐT.',
    input_schema: { type: 'object', properties: { tu_khoa: { type: 'string', description: 'Tên việc, thẻ, deal gốc, người nhận, loại phát sinh hoặc module' },
      chi_qua_han: { type: 'boolean', description: 'Chỉ việc đã quá hạn' }, ca_da_xong: { type: 'boolean', description: 'Gồm cả việc đã xong' } }, additionalProperties: false },
    schema: z.object({ tu_khoa: z.string().max(100).optional(), chi_qua_han: z.boolean().optional(), ca_da_xong: z.boolean().optional() }),
    async chay(ctx, { tu_khoa: tu, chi_qua_han: qh, ca_da_xong: xong }) {
      const { data, error } = await ctx.db.rpc('ds_phat_sinh', { p_cong_ty: ctx.congTyId, p_module: null });
      if (error) loi(error);
      const hom = new Date(Date.now() + 7 * 3600e3).toISOString().slice(0, 10);   // ngày theo giờ Việt Nam
      const cac = boDau(tu || '').split(/\s+/).filter(Boolean);
      const quaHan = (v) => !v.xong && !!v.han && v.han < hom;
      const ds = data.filter((v) => (xong || !v.xong) && (!qh || quaHan(v))
        && cac.every((t) => boDau([v.tieu_de, v.the, v.goc_the, v.nguoi_lam, v.ps_loai, v.module_ten, v.cong_ty].join(' ')).includes(t)))
        .slice(0, 30).map((v) => ({
          viec: v.tieu_de, the: `#${v.so} ${v.the}`, module: v.module_ten, cong_ty: v.cong_ty, deal_goc: v.goc_the ? `#${v.goc_so} ${v.goc_the}` : undefined,
          loai: v.ps_loai, co_phi: v.co_phi, nguon: v.ps_nguon, khoi: v.ps_khoi, nguoi_nhan: [v.nguoi_lam, ...v.nguoi_cung.map((n) => n.ho_ten)].filter(Boolean),
          han: v.han ? `${v.han}${v.han_gio ? ` ${v.han_gio}` : ''}` : null, qua_han: quaHan(v), trang_thai: v.xong ? 'xong' : v.bat_dau_luc ? 'dang_lam' : 'cho',
          link: `/modules/${v.module_ma}?record=${v.ban_ghi_id}&card_tab=phat_sinh`,
        }));
      return che(ra(ds.length ? { so_viec: ds.length, qua_han: ds.filter((v) => v.qua_han).length, viec: ds }
        : 'Không có việc phát sinh nào khớp (trong phạm vi bạn xem được).'));
    },
  },
  // 266 (docs/19 D2): dự án = deal đã bàn giao + chuỗi thẻ liên kết — ds_du_an(công ty đang hỏi), thẻ không xem được chỉ có tóm tắt
  {
    name: 'du_an',
    nhan: 'Đang xem các dự án',
    description: 'Dự án của công ty đang hỏi = deal CRM đã bàn giao Sản xuất + các thẻ Sản xuất / Lắp đặt liên kết (kể cả ở công ty xưởng, chỉ tóm tắt nếu '
      + 'người hỏi không có quyền): khách, giai đoạn từng khâu, hạn, quá hạn, đã tiếp nhận, ngày giao / lắp, phụ trách, số phát sinh mở. Dùng cho '
      + '"đơn chị Lan tới khâu nào", "dự án nào đang trễ", "mấy đơn đang lắp", "xưởng nào chưa tiếp nhận". tu_khoa: khách / tên deal / #số / xưởng; '
      + 'chi_tre = chỉ dự án có khâu quá hạn; chang = chỉ dự án đang ở chặng đó của hành trình (cho_ban_giao, cho_xuong_nhan = xưởng chưa tiếp nhận, '
      + 'san_xuat, cho_giao, giao_lap, cho_thu_tien, xong); du_bao theo hạn đang chạy (hạn hoàn thiện SX / ngày lắp) như trang Dự án. '
      + 'Mặc định chỉ dự án đang chạy (ca_da_xong = gồm cả đã xong). Tối đa 20; không tiền, không SĐT.',
    input_schema: { type: 'object', properties: { tu_khoa: { type: 'string', description: 'Tên khách, tên deal, #số deal hoặc tên xưởng' },
      chi_tre: { type: 'boolean', description: 'Chỉ dự án có khâu quá hạn' }, ca_da_xong: { type: 'boolean', description: 'Gồm cả dự án đã xong' },
      chang: { type: 'string', enum: Object.keys(CHANG7), description: 'Chỉ dự án đang ở chặng này' } }, additionalProperties: false },
    schema: z.object({ tu_khoa: z.string().max(100).optional(), chi_tre: z.boolean().optional(), ca_da_xong: z.boolean().optional(),
      chang: z.enum(Object.keys(CHANG7)).optional() }),
    async chay(ctx, { tu_khoa: tu, chi_tre: tre, ca_da_xong: xong, chang }) {
      const khop = khopDuAn(tu);
      const ds = (await dsDuAn(ctx)).filter((p) => (xong || chang === 'xong' || p.dang_chay) && (!tre || p.tre) && (!chang || p.chang7 === chang) && khop(p))
        .slice(0, 20).map((p) => ({
        deal: `#${p.so} ${p.tieu_de}`, khach: p.khach, giai_doan_crm: p.buoc, phu_trach: p.phu_trach, ngay_lap: p.ngay_lap,
        chang: CHANG7[p.chang7], du_bao: DU_BAO[p.du_bao], han_dang_chay: p.han_dang_chay, so_ngay: p.so_ngay, xuong: p.xuong, doi_lap: p.doi_lap,
        dang_chay: p.dang_chay, tre: p.tre, phat_sinh_mo: p.phat_sinh_mo, link: `/projects/${p.id}`,
        khau: p.the.map((x) => ({ module: x.module, the: `#${x.so} ${x.tieu_de}`, cong_ty: x.cong_ty, giai_doan: x.buoc, han: x.han_chot, qua_han: x.qua_han,
          da_tiep_nhan: x.da_tiep_nhan, ngay_giao: x.ngay_giao, phu_trach: x.phu_trach, xong: !!x.ket_thuc_luc, chi_tom_tat: !x.mo_duoc })),
      }));
      return che(ra(ds.length ? { so_du_an: ds.length, tre: ds.filter((p) => p.tre).length, du_an: ds }
        : 'Không có dự án nào khớp — deal chưa bàn giao Sản xuất thì chưa là dự án (hoặc ngoài phạm vi bạn xem được).'));
    },
  },
  // 287 (docs/23 A3): hàng đợi "Cần xử lý hôm nay" — du_an_can_xu_ly dựng trên ds_du_an nên cùng quyền, không tiền
  {
    name: 'can_xu_ly_du_an',
    nhan: 'Đang xem việc cần xử lý của các dự án',
    description: 'Hàng đợi "Cần xử lý hôm nay" của trang Tổng quan dự án, đã xếp mức gấp (gấp nhất trước): dự án trễ hạn, phát sinh quá hạn, deal chốt lâu '
      + 'chưa bàn giao xưởng, xưởng chưa tiếp nhận quá số ngày cho phép, sản xuất xong mà chưa có đội lắp, dự án sắp tới hạn (nguy cơ). Mỗi dòng: việc cần làm, '
      + 'deal, khách, khâu, người phụ trách, số ngày, link. Dùng cho "hôm nay cần xử lý gì", "dự án nào cần tôi đẩy", "xưởng nào nhận đơn chậm". '
      + 'loai lọc một loại. Tối đa 30 dòng; không tiền, không SĐT.',
    input_schema: { type: 'object', properties: { loai: { type: 'string', enum: Object.keys(NHAN_CAN_XU_LY), description: 'Chỉ một loại việc' } },
      additionalProperties: false },
    schema: z.object({ loai: z.enum(Object.keys(NHAN_CAN_XU_LY)).optional() }),
    async chay(ctx, { loai }) {
      const { data, error } = await ctx.db.rpc('du_an_can_xu_ly', { p_cong_ty: ctx.congTyId });
      if (error) loi(error);
      const dem = {};
      for (const r of data) dem[r.loai] = (dem[r.loai] || 0) + 1;
      const ds = data.filter((r) => !loai || r.loai === loai).slice(0, 30).map((r) => ({
        can_lam: NHAN_CAN_XU_LY[r.loai]?.(r.so_ngay) || r.loai, deal: `#${r.so} ${r.tieu_de}`, khach: r.khach, khau: TEN_KHAU[r.phan] || r.phan,
        nguoi: r.nguoi, viec: r.viec || undefined,
        // thẻ gây ra dòng này nếu mở được và không phải deal; còn lại trang dự án (như duongMo ở frontend)
        link: r.mo_duoc && r.the_id !== r.deal_id ? `/modules/${r.phan}?record=${r.the_id}` : `/projects/${r.deal_id}`,
      }));
      return che(ra(ds.length ? { tong: data.length, theo_loai: dem, dong: ds }
        : 'Không có việc gì cần xử lý gấp ở các dự án (trong phạm vi bạn xem được).'));
    },
  },
  // 403: dự án / deal đang ở giai đoạn nào — tìm deal trong ds_du_an rồi giai_doan_du_an(deal) (quyền và chuỗi thẻ như trang chi tiết dự án, 285)
  {
    name: 'giai_doan_du_an',
    nhan: 'Đang xem giai đoạn dự án',
    description: 'Một dự án (deal) đang ở đâu: chặng hành trình (Chốt bản vẽ → Chờ xưởng nhận → Đang sản xuất → Chờ giao → Đang lắp → Chờ thu tiền → Hoàn thành), '
      + 'dự báo theo hạn đang chạy, và với từng khâu CRM / Sản xuất / Lắp đặt: đang ở giai đoạn mấy trong 5 giai đoạn tóm tắt (tên giai đoạn), cột thật đang đứng. '
      + 'Dùng cho "deal chị Lan đang ở giai đoạn nào", "đơn #12 tới đâu rồi". tu_khoa: tên khách / tên deal / #số deal (khớp nhiều dự án thì trả danh sách để hỏi lại). '
      + 'Thẻ ở công ty khác mà người hỏi không có quyền chỉ có giai đoạn, không có cột. Không tiền, không SĐT.',
    input_schema: { type: 'object', properties: { tu_khoa: { type: 'string', description: 'Tên khách, tên deal hoặc #số deal' } }, required: ['tu_khoa'],
      additionalProperties: false },
    schema: z.object({ tu_khoa: z.string().min(1).max(100) }),
    async chay(ctx, { tu_khoa: tu }) {
      const ds = (await dsDuAn(ctx)).filter(khopDuAn(tu));
      if (!ds.length) return 'Không có dự án nào khớp — deal chưa chốt / chưa bàn giao thì chưa là dự án (hoặc ngoài phạm vi bạn xem được).';
      if (ds.length > 1) {
        return che(ra({ can_chon: 'Khớp nhiều dự án — hỏi lại người dùng muốn xem dự án nào (hoặc gọi lại với #số deal).',
          du_an: ds.slice(0, 10).map((p) => ({ deal: `#${p.so} ${p.tieu_de}`, khach: p.khach, chang: CHANG7[p.chang7] })) }));
      }
      const [p] = ds;
      const { data, error } = await ctx.db.rpc('giai_doan_du_an', { p_deal: p.id });
      if (error) loi(error);
      const ten = Object.fromEntries([p, ...p.the].map((x) => [x.id, `#${x.so} ${x.tieu_de}`]));
      return che(ra({
        deal: `#${p.so} ${p.tieu_de}`, khach: p.khach, chang: CHANG7[p.chang7], du_bao: DU_BAO[p.du_bao], han_dang_chay: p.han_dang_chay,
        so_ngay: p.so_ngay, link: `/projects/${p.id}`,
        khau: data.map((x) => ({
          khau: TEN_KHAU[x.module_ma] || x.module_ma, the: ten[x.id], giai_doan: x.gd ? `${x.gd}/5 ${x.ten[x.gd - 1]}` : null, cac_giai_doan: x.ten,
          cot_dang_dung: x.cot?.find((c) => c.dang)?.ten, xong: x.ket_thuc, chi_tom_tat: !x.cot || undefined,
        })),
      }));
    },
  },
  // ── Đề xuất (AI không tự làm): công cụ chỉ kiểm thẻ rồi gửi thẻ "đề xuất" cho web; người dùng bấm duyệt thì web gọi API thường
  //    bằng token của họ (quyền kiểm lại ở máy chủ + RLS). Luật nền: AI chỉ đề xuất (docs/13). Không có đề xuất gửi tin cho khách.
  {
    name: 'de_xuat_giao_viec',
    nhan: 'Đang soạn đề xuất giao việc',
    description: 'ĐỀ XUẤT giao một việc trên một thẻ (lead / deal / sản xuất / lắp đặt) — KHÔNG tự tạo: người dùng thấy thẻ đề xuất và tự bấm "Giao việc". '
      + 'Dùng khi người dùng nhờ "giao / tạo việc … cho …". Cần id thẻ (lấy từ viec_dang_mo, tim_viec, du_an…) và id người làm (tim_nhan_vien) nếu có. '
      + 'Sau khi gọi, nói rõ là chưa giao, chờ người dùng bấm duyệt.',
    input_schema: { type: 'object', properties: {
      the_id: { type: 'string', description: 'id thẻ (uuid)' },
      tieu_de: { type: 'string', description: 'Tên việc, ngắn gọn' },
      nguoi_lam_id: { type: 'string', description: 'id nhân viên làm việc này (uuid), bỏ trống nếu chưa rõ' },
      han: { type: 'string', description: 'Hạn dạng YYYY-MM-DD, bỏ trống nếu không có' },
      ghi_chu: { type: 'string', description: 'Ghi chú thêm cho người làm' },
    }, required: ['the_id', 'tieu_de'], additionalProperties: false },
    schema: z.object({ the_id: z.string().uuid(), tieu_de: z.string().trim().min(1).max(300), nguoi_lam_id: z.string().uuid().optional(),
      han: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(), ghi_chu: z.string().trim().max(2000).optional() }),
    async chay(ctx, v) {
      const ct = await ctx.db.rpc('chi_tiet_ban_ghi', { p_id: v.the_id, p_khong_tien: true });
      if (ct.error || !ct.data) return 'Không đọc được thẻ này (không có hoặc người hỏi không có quyền xem) — không đề xuất.';
      if (!ct.data.quyen?.sua) return 'Người hỏi không có quyền sửa thẻ này nên không giao việc được — hướng dẫn họ nhờ người phụ trách thẻ.';
      const ten = v.nguoi_lam_id ? (await tenNguoi(ctx.db, [v.nguoi_lam_id]))[v.nguoi_lam_id] : null;
      if (v.nguoi_lam_id && !ten) return 'Không thấy người làm này trong danh sách người hỏi xem được — hỏi lại người dùng giao cho ai.';
      ctx.gui?.('de_xuat', { loai: 'giao_viec', the: { id: v.the_id, so: ct.data.so, tieu_de: che(ct.data.tieu_de) },
        du_lieu: { tieu_de: v.tieu_de, nguoi_lam_id: v.nguoi_lam_id || null, han: v.han || null, mo_ta: v.ghi_chu || null }, nguoi_lam: ten });
      return 'Đã hiện đề xuất giao việc cho người dùng duyệt. CHƯA giao — chỉ khi họ bấm "Giao việc".';
    },
  },
  {
    name: 'de_xuat_nhac',
    nhan: 'Đang soạn đề xuất nhắc',
    description: 'ĐỀ XUẤT nhắc người phụ trách của một hoặc vài thẻ (gửi thông báo trong hệ thống) — KHÔNG tự nhắc: người dùng bấm "Nhắc" mới gửi. '
      + 'Dùng khi người dùng nhờ "nhắc / hối … thẻ …". Không dùng để nhắn khách.',
    input_schema: { type: 'object', properties: {
      the_ids: { type: 'array', items: { type: 'string' }, description: 'id các thẻ (uuid), tối đa 10' },
    }, required: ['the_ids'], additionalProperties: false },
    schema: z.object({ the_ids: z.array(z.string().uuid()).min(1).max(10) }),
    async chay(ctx, { the_ids: ids }) {
      const { data, error } = await ctx.db.from('ban_ghi').select('id, so, tieu_de, phu_trach_id').in('id', [...new Set(ids)]);
      if (error) loi(error);
      if (!data?.length) return 'Không thấy thẻ nào người hỏi xem được — không đề xuất.';
      const ten = await tenNguoi(ctx.db, data.map((r) => r.phu_trach_id));
      ctx.gui?.('de_xuat', { loai: 'nhac', the: data.map((r) => ({ id: r.id, so: r.so, tieu_de: che(r.tieu_de), phu_trach: ten[r.phu_trach_id] || null })) });
      return `Đã hiện đề xuất nhắc ${data.length} thẻ cho người dùng duyệt. CHƯA nhắc — chỉ khi họ bấm "Nhắc".`;
    },
  },
];

const THEO_TEN = Object.fromEntries(CONG_CU.map((c) => [c.name, c]));
// Định nghĩa gửi cho mô hình: thứ tự cố định (giữ prompt cache), không kèm hàm / schema zod.
const DINH_NGHIA = CONG_CU.map(({ name, description, input_schema: s }) => ({ name, description, input_schema: s, eager_input_streaming: true }));

module.exports = { THEO_TEN, DINH_NGHIA, docViec, che };
