// Luật chủ hàm (PM, 28/11; sửa 15/12 khi anh Hùng bỏ chia dải số): file migration của ĐỘI AI không được `create [or replace] function` một hàm mà bản của pkmax-bit
// đã định nghĩa, trừ NGOẠI LỆ ghi theo cặp (file, hàm) kèm lý do — pkmax-bit phải xác nhận. Lý do: file chạy sau đè thân hàm của file chạy trước, nên mọi lần
// pkmax-bit sửa hàm sẽ bị file đội AI đè lại khi dựng CSDL mới (lỗi 048 từng xảy ra). Phần việc của đội AI làm bằng trigger / hàm riêng.
// NHẬN DIỆN file đội AI (hết dải 300–399): (1) danh sách tường minh DOI_AI_TUONG_MINH (350 + chuỗi Móng 579–597), hoặc (2) dòng đầu file là `-- DOI-AI`
// (file đội AI mới sau Móng chỉ cần dòng này, không phải sửa test). File không nhận diện là đội AI = của pkmax-bit.
// Hàm đội AI được GỘP THÂN với bản pkmax-bit (anh 15/12): gui_thong_bao (529), dat_nguoi_ban_ghi (545); T-454 PR-1: tao_chung_tu (598) và 12 hàm
// chứng từ (599); T-454 PR-2a: doi_cong_ty_crm_gan_nhat, khoi_phuc_doi_cong_ty_crm (603); T-454 PR-4: thong_tin_lap, lich_su_kien, chi_tiet_du_an,
// ds_du_an, xem_sdt_lenh_lap, tao_the_ldvc; soát vòng 1 PR-4: tao_sx_con, doi_ban_giao_sx, doi_dia_chi_the_lap (604); T-500 (soát bù #29, tiền): sua_chung_tu (605, thay 599), tien_du_an (606), xoa_the (607), sao_chep_pipeline (608), luu_dot_tt (609) — xem GOP_THAN, có kiểm toàn bộ thân với bản pkmax-bit.
// Dải 001–045: CHẾ ĐỘ BÁO CÁO (in danh sách, không làm đỏ) — hàm đó do bản của đội AI làm chủ từ nay (PM chốt).
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

const DB = path.join(__dirname, '..', '..', 'database');

// File 046–299 do ĐỘI AI viết (PR #23–25) — không thuộc luật này.
const FILE_DOI_AI = [/^048_chuyen_cong_ty_va_khoa_the/, /^049_/, /^050_(bh_|chot_ky|tach_nhiem|tinh_lai)/];

// File migration của ĐỘI AI từ 350 trở đi (tên file không kèm .sql). 350 = sửa lương (PR #27); 579–597 = chuỗi Móng (đã đổi từ 351–369, T-454 sau #29).
const DOI_AI_TUONG_MINH = new Set([
  '350_sua_luong_codex',
  '579_ho_so_kiem_nhiem_va_ca_nhan', '580_kenh_lead_va_the_ket_thuc', '581_chuyen_han_cong_ty', '582_tai_khoan_email_gioi_han', '583_ai_ghi_so_va_cong_tac',
  '584_du_lieu_khach_nhat_ky_thong_bao', '585_don_nghi_va_quy_trinh_the', '586_route_cho_giao_dien', '587_nhat_ky_khong_xoa', '588_quyen_503_cau_hinh',
  '589_chan_cong_ty_force_rls', '590_danh_sach_co_tran', '591_khoa_tai_khoan_hai_nguoi', '592_chan_du_lieu_ca_nhan', '593_cho_cam_goc_du_an',
  '594_ma_tran_co_phien_ban', '595_cua_ghi_chuan', '596_luat_co_phien_ban', '597_noi_pr22_nam_ham',
]);
const DAU_DOI_AI = /^\s*--\s*DOI-AI\b/;
const laDoiAi = (f, nd) => DOI_AI_TUONG_MINH.has(f.replace(/\.sql$/, '')) || DAU_DOI_AI.test(String(nd).split(/\r?\n/, 1)[0]);

// Ngoại lệ nhóm C theo cặp 'file:hàm' (file không kèm .sql) → lý do
const NGOAI_LE = {
  '590_danh_sach_co_tran:ds_ban_ghi': 'trần 5000 dòng (K11) buộc sửa thân hàm',
  '597_noi_pr22_nam_ham:ds_ban_ghi': 'gộp trên bản 264 + trần limit 5001 (K11); bỏ bản 2 tham số của 590',
  '580_kenh_lead_va_the_ket_thuc:chuyen_lead_noi_bo': '5 tham số p_chuyen_tay (KENH-2), không ghép khách theo SĐT tin nhắn',
  '584_du_lieu_khach_nhat_ky_thong_bao:chuyen_lead_noi_bo': 'thông báo chỉ mã (PII-4)',
  '597_noi_pr22_nam_ham:chuyen_lead_noi_bo': 'gộp 110 + 580/584 (5 tham số, thông báo chỉ mã)',
  '584_du_lieu_khach_nhat_ky_thong_bao:luong_den': 'bốn câu thông báo chỉ mã thẻ (PII-4)',
  '597_noi_pr22_nam_ham:luong_den': 'gộp 110 + 584',
  '584_du_lieu_khach_nhat_ky_thong_bao:tao_the_khach': 'thông báo chỉ mã, giữ kiểm SĐT chặn 072',
  '597_noi_pr22_nam_ham:tao_the_khach': 'gộp 110 + 072 + 584',
  '597_noi_pr22_nam_ham:gop_doi_tac': 'N1: 587 làm tu_dong_nhat_ky bất biến; gộp khách bật cờ app.cho_sua_nhat_ky chỉ quanh câu UPDATE cột trỏ (không nới trigger 587)',
  '597_noi_pr22_nam_ham:nhac_viec_phat_sinh': 'chống lặp theo thong_bao.viec_id vì 584 thay nội dung thông báo bằng mã thẻ',
};

// THÂN GỘP (anh 15/12: bỏ chia dải số; thay cho ngoại lệ tạm cũ): hàm của pkmax-bit mà file đội AI CHẠY SAU viết lại bằng đúng thân pkmax-bit + phần đội AI.
// 'file:hàm' → { chu: file pkmax-bit làm chủ (không .sql), them: [{ sau, chen }], ly_do }.
// Điều kiện (soát vòng 1, Codex: so từng dấu bằng includes() để lọt thay đổi lạ): (1) file gộp xếp SAU file chủ và là bản CUỐI của hàm (không file nào sau đó viết lại);
// (2) THÂN gộp (phần giữa cặp dấu dollar, bỏ chú thích, gộp khoảng trắng, GIỮ nội dung chuỗi) phải BẰNG thân bản cuối của file chủ (đọc từ file trong repo, không chép cứng)
// sau khi chèn đúng các khối đã duyệt trong `them`: mỗi khối chèn `chen` ngay sau đoạn `sau` (đoạn `sau` phải xuất hiện đúng một lần trong thân của file chủ).
// Chỉ lệch một ký tự cũng đỏ: pkmax-bit đổi thân (529 / 545) mà thân gộp không theo, hoặc thân gộp có thay đổi lạ.
const GOP_THAN = {
  '584_du_lieu_khach_nhat_ky_thong_bao:gui_thong_bao': {
    chu: '529_che_sdt_realtime',
    them: [{ sau: 'returning id, noi_dung into v_id, v_nd;', chen: 'if v_id is null then return; end if;' }],
    ly_do: 'thân 529 (gói realtime chở nội dung ĐÃ LƯU) + không phát khi trigger thong_bao_pii4 bỏ dòng (người đã nghỉ / rời công ty); bản che PII-4 làm ở trigger, KHÔNG sửa thân này',
  },
  '580_kenh_lead_va_the_ket_thuc:dat_nguoi_ban_ghi': {
    chu: '545_quan_ly_thanh_vien_the',
    them: [{ sau: "bỏ hay đổi vai thành viên' using errcode = '42501'; end if;", chen: 'perform public.kiem_the_mo(p_id);' }],
    ly_do: 'thân 545 (thành viên chéo + quản lý thành viên thẻ) + khoá thẻ kết thúc B7-R (kiem_the_mo)',
  },
  // T-454 PR-1 (hậu kiểm #29, A.1 + A.2): 598 / 599 gộp thân bản pkmax-bit mới nhất + chỉ CHÈN khối (cổng kiem_quyen_chung_tu, lọc cong_ty_id).
  '598_so_chung_tu_theo_cong_ty:tao_chung_tu': {
    chu: '258_gia_von',
    them: [
      { sau: "then raise exception 'Ghi chú / điều khoản tối đa 2000 ký tự'; end if;", chen: "if p_goc is not null and not exists (select 1 from public.chung_tu where id = p_goc and ban_ghi_id = b.id and cong_ty_id = b.cong_ty_id) then raise exception 'Chứng từ gốc thuộc công ty khác — công ty đang giữ thẻ lập chứng từ mới của mình' using errcode = '42501'; end if;" },
      { sau: 'select so, max(phien_ban) + 1 into v_so, v_pb from public.chung_tu where ban_ghi_id = b.id', chen: 'and cong_ty_id = b.cong_ty_id' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (598): số / phiên bản báo giá chỉ nối theo báo giá của công ty đang giữ thẻ; chứng từ gốc phải cùng thẻ và cùng công ty',
  },
  '599_chung_tu_theo_phap_nhan:ds_chung_tu_ban_ghi': {
    chu: '560_dao_khoan_thu',
    them: [
      { sau: 'from public.chung_tu c where c.ban_ghi_id = p_ban_ghi', chen: 'and c.cong_ty_id = b.cong_ty_id' },
      { sau: "'da_thu', coalesce((select sum(k.so_tien) from public.khoan_thu k", chen: 'join public.chung_tu x on x.id = k.chung_tu_id and x.cong_ty_id = b.cong_ty_id' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (599): khối chứng từ của thẻ chỉ còn chứng từ (và sổ thu, tiền đã thu theo đợt) của công ty đang giữ thẻ',
  },
  '599_chung_tu_theo_phap_nhan:chi_tiet_chung_tu': {
    chu: '560_dao_khoan_thu',
    them: [
      { sau: 'declare c public.chung_tu; b public.ban_ghi;', chen: 'v_cu boolean := false; v_truoc jsonb;' },
      { sau: "if not found then raise exception 'Không có chứng từ này'; end if;", chen: "v_cu := exists (select 1 from public.ban_ghi x where x.id = c.ban_ghi_id and x.cong_ty_id <> c.cong_ty_id); if v_cu then b := public.kiem_quyen_chung_tu(c, null); select h.truoc into v_truoc from public.ban_ghi_chuyen_ct h where h.ban_ghi_id = b.id and h.tu_cong_ty_id = c.cong_ty_id order by h.luc desc limit 1; b.so := (v_truoc ->> 'so')::int; b.phu_trach_id := (v_truoc ->> 'phu_trach_id')::uuid; b.doi_tac_id := public.khach_cua_chung_tu(c.id); b.tieu_de := null; else" },
      { sau: 'b := public.kiem_quyen_tien(c.ban_ghi_id, null);', chen: 'end if;' },
      { sau: "'xoa_duoc',", chen: 'not v_cu and' },
      { sau: 'from public.chung_tu g where g.id = c.goc_id', chen: 'and g.cong_ty_id = c.cong_ty_id' },
      { sau: 'from public.chung_tu x where x.goc_id = c.id', chen: 'and x.cong_ty_id = c.cong_ty_id' },
      { sau: "'the', jsonb_build_object('id', b.id,", chen: "'cong_ty_khac', v_cu," },
      { sau: "'quyen', jsonb_build_object('sua',", chen: 'not v_cu and' },
      { sau: "co_quyen_ban_ghi(b.id, 'sua'), 'chot',", chen: 'not v_cu and' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (599): chứng từ công ty cũ: đọc qua kiem_quyen_chung_tu (chỉ đọc), thẻ/khách theo ảnh chụp, tiêu đề thẻ = null (vòng 1: không lộ tiêu đề do công ty đang giữ thẻ đặt), quyen/xoa_duoc = false; gốc / tiếp cùng công ty',
  },
  '599_chung_tu_theo_phap_nhan:doi_trang_thai_chung_tu': {
    chu: '560_dao_khoan_thu',
    them: [
      { sau: "if not found then raise exception 'Không có chứng từ này'; end if;", chen: "perform public.kiem_quyen_chung_tu(c, case c.loai when 'bao_gia' then 'sua' else 'chot' end);" },
    ],
    ly_do: 'T-454 hậu kiểm #29 (599): cổng 599 trước kiem_quyen_tien: chứng từ công ty cũ không đổi trạng thái được',
  },
  '599_chung_tu_theo_phap_nhan:dao_khoan_thu': {
    chu: '560_dao_khoan_thu',
    them: [
      { sau: 'select * into c from public.chung_tu where id = k.chung_tu_id for update;', chen: "perform public.kiem_quyen_chung_tu(c, 'chot');" },
    ],
    ly_do: 'T-454 hậu kiểm #29 (599): cổng 599: không đảo khoản thu của công ty cũ',
  },
  '599_chung_tu_theo_phap_nhan:xoa_phat_sinh': {
    chu: '560_dao_khoan_thu',
    them: [
      { sau: 'if p.hoa_don_id is not null then', chen: "if exists (select 1 from public.chung_tu x where x.id = p.hoa_don_id and x.cong_ty_id <> b.cong_ty_id) then raise exception 'Phát sinh này đã lập hoá đơn ở công ty cũ của thẻ — giữ làm vết, không xoá được' using errcode = '42501'; end if;" },
    ],
    ly_do: 'T-454 hậu kiểm #29 (599): phát sinh gắn hoá đơn của công ty cũ: không xoá (không huỷ hộ hoá đơn công ty khác)',
  },
  '599_chung_tu_theo_phap_nhan:ds_chung_tu': {
    chu: '566_dot_con_thieu_chung',
    them: [
      { sau: "'dot_qua_han', case when c.loai = 'hoa_don' then dt.qua end)", chen: "|| case when c.cong_ty_id <> b.cong_ty_id then jsonb_build_object('the_so', (cu.truoc ->> 'so')::int, 'tieu_de', null, 'khach', dcu.ten, 'phu_trach', nvcu.ho_ten, 'cong_ty_khac', true, 'dot_han', null, 'dot_qua_han', null) else jsonb_build_object('cong_ty_khac', false) end" },
      { sau: 'left join public.doi_tac d on d.id = b.doi_tac_id', chen: 'and c.cong_ty_id = b.cong_ty_id' },
      { sau: 'left join public.nhan_vien nv on nv.id = b.phu_trach_id', chen: "and c.cong_ty_id = b.cong_ty_id left join lateral (select h.truoc from public.ban_ghi_chuyen_ct h where c.cong_ty_id <> b.cong_ty_id and h.ban_ghi_id = b.id and h.tu_cong_ty_id = c.cong_ty_id order by h.luc desc limit 1) cu on true left join public.doi_tac dcu on dcu.id = (cu.truoc ->> 'doi_tac_id')::uuid left join public.nhan_vien nvcu on nvcu.id = (cu.truoc ->> 'phu_trach_id')::uuid" },
      { sau: "or lower(coalesce(d.ten, '')) like '%' || v_tim || '%')", chen: "and (c.cong_ty_id <> b.cong_ty_id and public.co_quyen_toan_cong_ty(c.cong_ty_id, m.ma || '.xem_nhay_cam') or c.cong_ty_id = b.cong_ty_id" },
      { sau: "public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)", chen: ')' },
      // vòng 1 (soát PR-1): chứng từ công ty cũ không tìm theo tiêu đề (của công ty đang giữ thẻ); tìm theo tên khách ảnh chụp (dcu) như khi hiển thị
      { sau: "or lower(b.tieu_de) like '%' || v_tim || '%'", chen: 'and c.cong_ty_id = b.cong_ty_id' },
      { sau: 'or lower(coalesce(d.ten,', chen: 'dcu.ten,' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (599): quyền theo công ty của chứng từ; công ty cũ chỉ người xem tiền toàn công ty; khách/phụ trách/số thẻ theo ảnh chụp, tiêu đề thẻ null và không tìm theo tiêu đề, tìm theo khách ảnh chụp — không lộ khách / người của công ty đang giữ thẻ',
  },
  '599_chung_tu_theo_phap_nhan:chuyen_chung_tu': {
    chu: '515_bao_gia_het_han_chap_nhan',
    them: [
      { sau: "if not found then raise exception 'Không có chứng từ này'; end if;", chen: "perform public.kiem_quyen_chung_tu(c, 'chot');" },
    ],
    ly_do: 'T-454 hậu kiểm #29 (599): cổng 599: không lập đơn / hoá đơn từ chứng từ công ty cũ',
  },
  '599_chung_tu_theo_phap_nhan:sua_chung_tu': {
    chu: '481_sua_tien_bat_ly_do',
    them: [
      { sau: "if not found then raise exception 'Không có chứng từ này'; end if;", chen: "perform public.kiem_quyen_chung_tu(c, 'chot');" },
    ],
    // T-500 (605): 605 gộp lại thân 599 + 3 khối mới và là bản cuối; thân 599 vẫn phải đúng bản 481 + khối 599, và mục 605 phải bắt đầu bằng đúng các khối này
    da_thay_boi: '605_sua_hoa_don_cong_no_deal',
    ly_do: 'T-454 hậu kiểm #29 (599): cổng 599: không sửa chứng từ công ty cũ',
  },
  '599_chung_tu_theo_phap_nhan:ghi_khoan_thu': {
    chu: '461_khoan_thu_dau_vet',
    them: [
      { sau: "if not found then raise exception 'Không có hoá đơn này'; end if;", chen: "perform public.kiem_quyen_chung_tu(c, 'chot');" },
    ],
    ly_do: 'T-454 hậu kiểm #29 (599): cổng 599: không ghi thu vào hoá đơn công ty cũ',
  },
  '599_chung_tu_theo_phap_nhan:xoa_bao_gia_nhap': {
    chu: '191_chung_tu_du',
    them: [
      { sau: "if not found then raise exception 'Không có chứng từ này'; end if;", chen: "perform public.kiem_quyen_chung_tu(c, 'sua');" },
    ],
    ly_do: 'T-454 hậu kiểm #29 (599): cổng 599: không xoá báo giá nháp của công ty cũ',
  },
  '599_chung_tu_theo_phap_nhan:chung_tu_doi_tac': {
    chu: '192_khach_cong_no',
    them: [
      { sau: 'exists (select 1 from public.chung_tu c where c.ban_ghi_id = b.id', chen: 'and c.cong_ty_id = d.cong_ty_id' },
      { sau: 'from public.chung_tu c join the on the.id = c.ban_ghi_id where the.duoc', chen: 'and c.cong_ty_id = d.cong_ty_id' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (599): hồ sơ khách chỉ hiện chứng từ của pháp nhân giữ hồ sơ',
  },
  '599_chung_tu_theo_phap_nhan:ds_phat_sinh_ban_ghi': {
    chu: '483_phat_sinh_cho_khach',
    them: [
      { sau: '|| case when v_tien', chen: 'and (p.hoa_don_id is null or c.id is not null)' },
      { sau: 'where k.chung_tu_id = c.id), 0)) end)', chen: "when v_tien then jsonb_build_object('hoa_don_cong_ty_cu', true)" },
      { sau: 'order by p.ngay desc, p.tao_luc desc) from public.ban_ghi_phat_sinh p left join public.chung_tu c on c.id = p.hoa_don_id', chen: 'and c.cong_ty_id = b.cong_ty_id' },
      { sau: 'where p.ban_ghi_id = p_ban_ghi and p.co_phi and not p.cho_khach', chen: 'and (p.hoa_don_id is null or c.id is not null)' },
      { sau: 'select sum(p.so_tien) from public.ban_ghi_phat_sinh p left join public.chung_tu c on c.id = p.hoa_don_id', chen: 'and c.cong_ty_id = b.cong_ty_id' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (599): phát sinh gắn hoá đơn công ty cũ: không hiện số tiền / hoá đơn (cờ hoa_don_cong_ty_cu), không cộng vào tổng có phí',
  },
  // T-454 PR-2a (hậu kiểm #29, A.3): 603 gộp thân bản pkmax-bit mới nhất (572 / 578) + chỉ CHÈN khối (cổng chan_khoi_phuc_doi_ct_crm).
  '603_khoi_phuc_doi_ct_gioi_han:doi_cong_ty_crm_gan_nhat': {
    chu: '572_doi_cong_ty_crm',
    them: [
      { sau: "'khoi_phuc_duoc',", chen: 'public.chan_khoi_phuc_doi_ct_crm(p_the) is null and (' },
      { sau: 'or public.duoc_doi_cong_ty_crm(p_the)', chen: ')' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (603): cờ khoi_phuc_duoc (nút Khôi phục trên dải) tính cùng một hàm với cổng thật của khoi_phuc_doi_cong_ty_crm',
  },
  '603_khoi_phuc_doi_ct_gioi_han:khoi_phuc_doi_cong_ty_crm': {
    chu: '578_doi_cong_ty_crm_sua_soat',
    them: [
      { sau: "v_tra jsonb := '[]';", chen: 'v_chan text;' },
      { sau: "mới khôi phục' using errcode = '42501'; end if;", chen: "v_chan := public.chan_khoi_phuc_doi_ct_crm(p_the); if v_chan = 'khong_quyen' then raise exception 'Chỉ người đã đổi, người quản lý thẻ hoặc quản trị mới khôi phục' using errcode = '42501'; end if;" },
      { sau: 'select * into moi from public.cong_ty where id = h.den_cong_ty_id;', chen: 'if v_chan = \'qua_han\' then raise exception \'Đã quá 7 ngày từ lúc đổi — nhờ người quản lý thẻ ở công ty "%" khôi phục\', moi.ten using errcode = \'42501\'; elsif v_chan = \'da_lam\' then raise exception \'Công ty "%" đã làm trên thẻ (bình luận, tệp, việc cần làm, chăm sóc, dòng hàng, đợt thanh toán, phát sinh, chứng từ, sửa thẻ) — nhờ người quản lý thẻ ở đó khôi phục\', moi.ten using errcode = \'42501\'; end if;' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (603): người đã đổi chỉ tự khôi phục khi còn xem thẻ, còn làm ở công ty cũ, trong 7 ngày, công ty nhận chưa làm gì (chan_khoi_phuc_doi_ct_crm); người quản lý thẻ / quản trị HST như cũ',
  },
  // T-454 PR-4 (hậu kiểm #29, A.4; tách phần 601 của PR-2 cũ thành 604): gộp thân bản pkmax-bit mới nhất (497 / 298 / 257 / 285 / 287) + chỉ CHÈN
  // khối (điều kiện an_khach_nguoi_doi_ct; an_khach_goc_doi_ct qua thẻ con).
  '604_xem_khach_nguoi_doi_cong_ty:thong_tin_lap': {
    chu: '497_dia_chi_lap',
    them: [
      { sau: "select nullif(dia_chi, '') into v_khach from public.doi_tac where id = d.doi_tac_id;", chen: 'if public.an_khach_goc_doi_ct(p_the) then v_khach := null; end if;' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (604, nguyên 601 PR-2 cũ): người đổi công ty, và người chỉ xem thẻ con lập trước lần đổi deal gốc (an_khach_goc_doi_ct), không nhận địa chỉ hồ sơ khách của công ty nhận qua tab lịch lắp',
  },
  '604_xem_khach_nguoi_doi_cong_ty:xem_sdt_lenh_lap': {
    chu: '298_lap_dat_dot_0',
    them: [
      { sau: "select nullif(sdt, '') into v_sdt from public.doi_tac where id = v_dt;", chen: 'if public.an_khach_goc_doi_ct(p_the) then v_sdt := null; end if;' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (604, nguyên 601 PR-2 cũ): lệnh lắp lập trước lần đổi deal gốc: người không đọc được hồ sơ khách của công ty nhận không lấy SĐT khách (an_khach_goc_doi_ct)',
  },
  '604_xem_khach_nguoi_doi_cong_ty:lich_su_kien': {
    chu: '257_su_kien_nhu_qlcv1',
    them: [
      { sau: "public.co_quyen_ban_ghi(g.id, 'xem')", chen: 'and not public.an_khach_nguoi_doi_ct(g.id)' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (604, nguyên 601 PR-2 cũ): lịch lắp lấy khách theo deal gốc: deal người gọi chỉ còn xem nhờ lần mình đổi công ty (an_khach_nguoi_doi_ct) thì không trả tên / SĐT / địa chỉ khách',
  },
  '604_xem_khach_nguoi_doi_cong_ty:chi_tiet_du_an': {
    chu: '285_chi_tiet_du_an',
    them: [
      { sau: 'where dt.id = d.doi_tac_id', chen: 'and not public.an_khach_nguoi_doi_ct(d.id)' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (604, nguyên 601 PR-2 cũ): tên khách của dự án không trả cho người đổi công ty chỉ còn xem deal nhờ lần mình đổi (an_khach_nguoi_doi_ct)',
    da_thay_boi: '648_du_an_don_cho_xuong',
  },
  '604_xem_khach_nguoi_doi_cong_ty:ds_du_an': {
    chu: '287_tong_quan_du_an_moi',
    them: [
      { sau: 'left join public.doi_tac dt on dt.id = d.doi_tac_id', chen: 'and not public.an_khach_nguoi_doi_ct(d.id)' },
    ],
    ly_do: 'T-454 hậu kiểm #29 (604, nguyên 601 PR-2 cũ): danh sách dự án không trả tên khách của deal người gọi chỉ còn xem nhờ lần mình đổi công ty (an_khach_nguoi_doi_ct)',
    da_thay_boi: '648_du_an_don_cho_xuong',
  },
  // 19/12 pkmax-bit (648, đơn đang chờ ở CRM công ty sản xuất — docs/modules/don-qua-crm-xuong.md DX11, DX12): file pkmax-bit 648 chạy SAU 604 → gộp chuỗi:
  // thân 285 / 287 + khối 604 (an_khach_nguoi_doi_ct) + khối 648. 648 chỉ chèn, không sửa chữ cũ.
  '648_du_an_don_cho_xuong:chi_tiet_du_an': {
    chu: '285_chi_tiet_du_an',
    them: [
      { sau: 'where dt.id = d.doi_tac_id', chen: 'and not public.an_khach_nguoi_doi_ct(d.id)' },
      { sau: "'ke_hoach', public.co_quyen_ban_ghi(p_deal, 'ban_giao')", chen: ", 'don_cho', (select jsonb_build_object('cong_ty', c.ten, 'luc', o.tao_luc) from public.don_dang_cho(p_deal) o join public.ban_ghi y on y.id = o.deal_ban_id join public.cong_ty c on c.id = y.cong_ty_id where o.id is not null)" },
    ],
    ly_do: '648: deal trả thêm don_cho (công ty, lúc gửi) khi đơn đang chờ ở CRM công ty sản xuất; giữ khối 604',
  },
  '648_du_an_don_cho_xuong:ds_du_an': {
    chu: '287_tong_quan_du_an_moi',
    them: [
      { sau: 'left join public.doi_tac dt on dt.id = d.doi_tac_id', chen: 'and not public.an_khach_nguoi_doi_ct(d.id)' },
      { sau: "coalesce(g.loai, '') <> 'huy'", chen: 'and not exists (select 1 from public.don_dat_xuong o where o.deal_ban_id = b.id)' },
      { sau: "'cho_tu_luc', case c7.chang7", chen: "when 'cho_xuong_nhan' then coalesce(t.sx_tao, (public.don_dang_cho(d.id)).tao_luc)" },
      { sau: "'chang7', c7.chang7,", chen: "'don_cho', c7.chang7 = 'cho_xuong_nhan' and not t.co_sx," },
      { sau: "'xuong',", chen: 'coalesce(' },
      { sau: 'coalesce( t.xuong', chen: ", case when c7.chang7 = 'cho_xuong_nhan' and not t.co_sx then (select c.ten from public.don_dang_cho(d.id) o join public.ban_ghi y on y.id = o.deal_ban_id join public.cong_ty c on c.id = y.cong_ty_id) end)" },
      { sau: "when t.co_sx then 'cho_giao'", chen: "when (public.don_dang_cho(d.id)).id is not null then 'cho_xuong_nhan'" },
    ],
    ly_do: '648: đơn đang chờ → chặng cho_xuong_nhan, cờ don_cho, cột Xưởng = công ty nhận đơn; bỏ thẻ đơn khỏi dự án của công ty sản xuất; giữ khối 604',
  },
  '604_xem_khach_nguoi_doi_cong_ty:tao_the_ldvc': {
    chu: '573_ban_giao_ld_chon_nguoi',
    them: [
      { sau: 'select * into dl from public.ban_ghi where id = v_deal;', chen: 'if dl.id is not null and public.lenh_lap_moi_an_khach(p_sx, coalesce(public.toi(), s.nguoi_tao)) then dl.doi_tac_id := null; end if;' },
    ],
    ly_do: 'T-454 PR-4 (604, sửa CHẶN Codex vòng 2 PR-2 cũ): lệnh lắp công ty cũ lập từ thẻ Sản xuất cũ sau lần đổi deal (không phải bàn giao của công ty nhận — lenh_lap_moi_an_khach) không chép tên / địa chỉ hồ sơ khách của công ty nhận vào mô tả',
  },
  '604_xem_khach_nguoi_doi_cong_ty:tao_sx_con': {
    chu: '520_ngay_lap_rieng',
    them: [
      { sau: 'select * into dl from public.ban_ghi where id = public.the_deal_goc(p_sx);', chen: 'if p_kieu = \'xuong_khac\' and dl.id is not null and v_ct is distinct from dl.cong_ty_id and public.lenh_lap_moi_an_khach(p_sx, coalesce(public.toi(), s.nguoi_tao)) then dl.doi_tac_id := null; end if;' },
    ],
    ly_do: 'T-454 PR-4 (604, soát vòng 1): đặt xưởng khác ở công ty thứ ba từ thẻ Sản xuất không phải bàn giao của công ty đang giữ deal (deal đã đổi công ty — lenh_lap_moi_an_khach) không chép tên / địa chỉ hồ sơ khách của công ty nhận vào mô tả',
  },
  '604_xem_khach_nguoi_doi_cong_ty:doi_ban_giao_sx': {
    chu: '568_doi_xuong_nguoc_khoa_phan_loai',
    them: [
      { sau: 'perform set_config(\'app.doi_ban_giao_sx\', v_sx::text, true);', chen: 'if v_ct <> s.cong_ty_id and v_ct is distinct from d.cong_ty_id and public.lenh_lap_moi_an_khach(v_sx, coalesce(public.toi(), s.nguoi_tao)) then d.doi_tac_id := null; d.mo_ta := null; end if;' },
    ],
    ly_do: 'T-454 PR-4 (604, soát vòng 1): đổi xưởng sang công ty thứ ba, người đổi / thẻ không phải bàn giao của công ty đang giữ deal (lenh_lap_moi_an_khach) → không chép tên / địa chỉ hồ sơ khách, mô tả deal của công ty nhận',
  },
  '604_xem_khach_nguoi_doi_cong_ty:doi_dia_chi_the_lap': {
    chu: '497_dia_chi_lap',
    them: [
      { sau: 'v_dong text := \'Địa chỉ lắp: \' || coalesce(nullif(p_moi, \'\'), \'chưa có\');', chen: 'v_an boolean; v_dl text;' },
      { sau: 'for l in select x.* from public.ban_ghi x where x.id in (select public.ld_cua_deal(p_deal)) loop', chen: 'v_an := public.the_con_an_khach_goc(l.id); select nullif(dia_chi_lap, \'\') into v_dl from public.ban_ghi where id = p_deal; continue when v_an and v_dl is null and pg_trigger_depth() > 0; v_dong := \'Địa chỉ lắp: \' || coalesce(nullif(case when v_an then v_dl else p_moi end, \'\'), \'chưa có\');' },
      { sau: '\'. Kiểm lại phí vận chuyển.\', 500);', chen: 'if v_an then v_tin := left(\'Địa chỉ lắp của \' || public.nhan_ban_ghi(l) || \' đổi thành: \' || coalesce(v_dl, \'chưa có\') || coalesce(\'. Lý do: \' || p_ly_do, \'\') || \'. Kiểm lại phí vận chuyển.\', 500); end if;' },
    ],
    ly_do: 'T-454 PR-4 (604, soát vòng 1 — Codex): khách công ty nhận đổi địa chỉ / đổi địa chỉ lắp riêng của deal: lệnh lắp không phải bàn giao của công ty đang giữ deal (the_con_an_khach_goc) không nhận địa chỉ hồ sơ khách vào mô tả, tin không mang địa chỉ cũ / mới của hồ sơ',
  },
  // T-500 (soát bù #29, nhóm TIỀN; 605–609): gộp thân bản pkmax-bit mới nhất + chỉ CHÈN khối. '605:sua_chung_tu' thay mục '599:sua_chung_tu' (thân 599 + 3 khối 605; file 605 là bản cuối).
  '605_sua_hoa_don_cong_no_deal:sua_chung_tu': {
    chu: '481_sua_tien_bat_ly_do',
    them: [
      { sau: "if not found then raise exception 'Không có chứng từ này'; end if;", chen: "perform public.kiem_quyen_chung_tu(c, 'chot');" },
      { sau: "v_ha boolean := false; b public.ban_ghi;", chen: "v_ps boolean; v_the_thu numeric; v_the_tong numeric;" },
      { sau: "if c.trang_thai = 'huy' then raise exception 'Chứng từ đã huỷ — không sửa được'; end if;", chen: "if c.loai = 'hoa_don' then v_ps := exists (select 1 from public.ban_ghi_phat_sinh p where p.hoa_don_id = p_id) or c.tong_tien < 0; if v_ps and (d ? 'dong' or (d ? 'chiet_khau' and coalesce(nullif(d ->> 'chiet_khau', '')::numeric, 0) <> c.chiet_khau) or (d ? 'chiet_khau_kieu' and coalesce(nullif(d ->> 'chiet_khau_kieu', ''), 'tien') <> c.chiet_khau_kieu)) then raise exception 'Hoá đơn này sinh từ phát sinh (hoặc là hoá đơn giảm) — không sửa tiền / dòng hàng ở đây. Muốn đổi số tiền: đảo bằng phát sinh giảm, hoặc xoá phát sinh rồi ghi lại ở phiếu phát sinh'; end if; end if;" },
      { sau: "to_char(v_thu, 'FM999G999G999G999'); end if;", chen: "if v_tong < c.tong_tien then perform pg_advisory_xact_lock(hashtext('khoan_thu:' || c.ban_ghi_id::text)); select coalesce(sum(x.tong_tien), 0), coalesce(sum((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = x.id)), 0) into v_the_tong, v_the_thu from public.chung_tu x where x.ban_ghi_id = c.ban_ghi_id and x.loai = 'hoa_don' and x.trang_thai <> 'huy'; if v_the_thu > v_the_tong then raise exception 'Sửa hoá đơn làm tổng hoá đơn còn hiệu lực của deal (% đ) nhỏ hơn số đã thu của deal (% đ) — phát sinh giảm đã trừ vào deal. Khách đã trả dư thì phần dư là hoàn tiền, chưa có luồng hoàn ở đây', to_char(v_the_tong, 'FM999G999G999G999'), to_char(v_the_thu, 'FM999G999G999G999'); end if; end if;" },
    ],
    ly_do: "T-500 soát bù #29 (605): cổng 599 giữ nguyên + (a1) hạ tổng hoá đơn không được làm tổng đã thu của cả deal vượt tổng hoá đơn còn hiệu lực (khoá khoan_thu:<deal>); (a2) hoá đơn sinh từ phát sinh / hoá đơn giảm không sửa dòng / chiết khấu",
  },
  '606_gia_von_mua_hang_don_dong:tien_du_an': {
    chu: '299_thu_mua_tu_bao_gia',
    them: [
      { sau: "select 'mua_hang' nguon,", chen: "case when d.trang_thai = 'dong' then round(l.da_nhan * l.don_gia) else" },
      { sau: "round(l.so_luong * l.don_gia)", chen: "end" },
    ],
    ly_do: "T-500 soát bù #29 (606): nguồn mua_hang của tien_du_an: đơn đã đóng (giao thiếu) chỉ tính số thực nhận (da_nhan × don_gia), không tính số đặt — tránh tính hai lần phần thiếu mua lại",
  },
  '607_chan_xoa_the_sx_con_chi_phi:xoa_the': {
    chu: '480_chan_xoa_deal_con_tien',
    them: [
      { sau: "v_con int;", chen: "v_dm int; v_ld int; v_ps int; v_cay uuid[];" },
      { sau: "case when v_con > 0 then v_con || ' thẻ con đang mở' end); end if; end if;", chen: "if (select ma from public.module where id = b.module_id) = 'san_xuat' then with recursive c(id, sau) as (select p_the, 0 union all select t.id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id join public.ban_ghi t on t.id = lk.dich_id and t.da_xoa_luc is null and t.he_sinh_thai_id = b.he_sinh_thai_id join public.module tm on tm.id = t.module_id and tm.ma in ('san_xuat', 'ldvc') where c.sau < 4) select array_agg(distinct id) into v_cay from c; select count(distinct m.id) into v_dm from public.yeu_cau_vat_tu y join public.don_mua_dong l on l.yeu_cau_id = y.id join public.don_mua m on m.id = l.don_mua_id where y.ban_ghi_id = any (v_cay) and m.trang_thai <> 'huy'; select count(*) into v_ps from public.ban_ghi_phat_sinh ps where ps.ban_ghi_id = p_the and ps.co_phi; select count(*) into v_ld from public.ban_ghi x where x.id = any (v_cay) and x.id <> p_the and (exists (select 1 from public.ban_ghi_nhay_cam nc join public.module xm on xm.id = x.module_id and xm.ma = 'ldvc' where nc.ban_ghi_id = x.id and nc.gia_tri is not null) or exists (select 1 from public.ban_ghi_phat_sinh ps where ps.ban_ghi_id = x.id and ps.co_phi)); if v_dm + v_ld + v_ps > 0 then raise exception 'Không xoá được thẻ Sản xuất còn %. Chi phí của đơn mua, lệnh lắp và phát sinh sẽ rơi khỏi tiền dự án và lãi gộp. Muốn dừng thẻ: huỷ đơn mua; thẻ đã có chi phí thì giữ lại, không xoá', concat_ws(', ', case when v_dm > 0 then v_dm || ' đơn mua chưa huỷ' end, case when v_ld > 0 then v_ld || ' thẻ con có chi phí' end, case when v_ps > 0 then v_ps || ' khoản phát sinh có phí' end); end if; end if;" },
    ],
    ly_do: "T-500 soát bù #29 (607): thẻ Sản xuất còn đơn mua chưa huỷ, phát sinh có phí hoặc thẻ con có chi phí (cây tien_du_an, kể cả đã kết thúc) không xoá được (chi phí rơi khỏi tien_du_an)",
  },
  '608_chep_pipeline_du_co:sao_chep_pipeline': {
    chu: '292_pipeline_theo_phan_loai',
    them: [
      { sau: "so_ngay_truoc_lap = s.so_ngay_truoc_lap", chen: ", tao_ldvc = s.tao_ldvc, cong_giao_hang = s.cong_giao_hang, dong_het_viec = s.dong_het_viec, dong_bo_crm = s.dong_bo_crm, giai_doan_tt = s.giai_doan_tt" },
      { sau: "mau, tao_san_xuat, so_ngay_truoc_lap", chen: ", tao_ldvc, cong_giao_hang, dong_het_viec, dong_bo_crm, giai_doan_tt" },
      { sau: "s.mau, s.tao_san_xuat, s.so_ngay_truoc_lap", chen: ", s.tao_ldvc, s.cong_giao_hang, s.dong_het_viec, s.dong_bo_crm, s.giai_doan_tt" },
    ],
    ly_do: "T-500 soát bù #29 (608): chép thêm tao_ldvc, cong_giao_hang, dong_het_viec, dong_bo_crm, giai_doan_tt khi sao chép pipeline (cả cập nhật lẫn thêm giai đoạn)",
    da_thay_boi: '611_sao_chep_pipeline_chang_truc',
  },
  // 18/12 gộp main vào viec/pkmax-bit: file pkmax-bit 611 (số cũ 599, chép cờ chang_truc) chạy SAU 608 → gộp chuỗi: thân 292 + ba khối 608 + chang_truc.
  '611_sao_chep_pipeline_chang_truc:sao_chep_pipeline': {
    chu: '292_pipeline_theo_phan_loai',
    them: [
      { sau: "so_ngay_truoc_lap = s.so_ngay_truoc_lap", chen: ", tao_ldvc = s.tao_ldvc, cong_giao_hang = s.cong_giao_hang, dong_het_viec = s.dong_het_viec, dong_bo_crm = s.dong_bo_crm, giai_doan_tt = s.giai_doan_tt" },
      { sau: "mau, tao_san_xuat, so_ngay_truoc_lap", chen: ", tao_ldvc, cong_giao_hang, dong_het_viec, dong_bo_crm, giai_doan_tt" },
      { sau: "s.mau, s.tao_san_xuat, s.so_ngay_truoc_lap", chen: ", s.tao_ldvc, s.cong_giao_hang, s.dong_het_viec, s.dong_bo_crm, s.giai_doan_tt" },
      { sau: "giai_doan_tt = s.giai_doan_tt", chen: ", chang_truc = s.chang_truc" },
      { sau: "tao_ldvc, cong_giao_hang, dong_het_viec, dong_bo_crm, giai_doan_tt", chen: ", chang_truc" },
      { sau: "s.dong_bo_crm, s.giai_doan_tt", chen: ", s.chang_truc" },
    ],
    ly_do: "pkmax-bit 611 (trục chính dự án): Sao chép pipeline chép thêm cờ chặng trục chính; giữ nguyên 5 cờ của 608",
  },
  '609_dot_tt_khoan_thu_cong_ty_cu:luu_dot_tt': {
    chu: '481_sua_tien_bat_ly_do',
    them: [
      { sau: "b := public.kiem_quyen_tien(p_ban_ghi, 'sua');", chen: "perform public.kiem_dot_tt_cong_ty_cu(p_ban_ghi, p_ds);" },
    ],
    ly_do: "T-500 soát bù #29 (609, T-486): đợt có khoản thu của chứng từ công ty cũ không xoá / đổi được (kiem_dot_tt_cong_ty_cu, quy tắc 599)",
  },
};

// HAI bộ quét, vi phạm = HỢP kết quả của cả hai (bộ nào thấy cũng đỏ; chấp nhận báo dư hơn bỏ sót):
//  1. bộ regex cũ: xoá chú thích bằng regex rồi so khớp tên hàm — thô nhưng không bị lừa bởi lỗi lexer.
//  2. bộ quét mới (lexer): biết chuỗi '…' (có '' thoát) và E'…\'…' (thoát bằng \), chuỗi dollar $$…$$ / $tag$…$tag$ (tag Unicode, dài tuỳ ý, KHÔNG mở khi $ dính liền
//     ký tự định danh phía trước như x$$ / foo$tag$), chú thích dòng và chú thích khối LỒNG NHAU, định danh "…". Nội dung dollar-quote được quét ĐỆ QUY (định nghĩa
//     trong DO $$ … CREATE FUNCTION … $$ vẫn bị bắt); chuỗi thường → rỗng.
const LA_DINH_DANH = /[\p{L}\p{N}_$]/u;
// giuChuoi = true: giữ nguyên nội dung chuỗi '…' (dùng khi so thân hàm: tên khóa jsonb, câu báo lỗi cũng là một phần của thân); chú thích vẫn bị bỏ.
function lamSachSql(src, giuChuoi = false) {
  let out = ''; let i = 0; const n = src.length;
  while (i < n) {
    const c = src[i]; const c2 = src[i + 1];
    if (c === '-' && c2 === '-') { while (i < n && src[i] !== '\n') i++; out += ' '; continue; }
    if (c === '/' && c2 === '*') {
      let d = 1; i += 2;
      while (i < n && d > 0) {
        if (src[i] === '/' && src[i + 1] === '*') { d++; i += 2; } else if (src[i] === '*' && src[i + 1] === '/') { d--; i += 2; } else i++;
      }
      out += ' '; continue;
    }
    if (c === "'") {
      const kieuE = i > 0 && /[eE]/.test(src[i - 1]) && (i < 2 || !LA_DINH_DANH.test(src[i - 2]));
      const dau = i;
      i++;
      while (i < n) {
        if (kieuE && src[i] === '\\') { i += 2; continue; }
        if (src[i] === "'") { if (src[i + 1] === "'") i += 2; else { i++; break; } } else i++;
      }
      out += giuChuoi ? src.slice(dau, i) : "''"; continue;
    }
    if (c === '"') { let k = i + 1; while (k < n && src[k] !== '"') k++; out += src.slice(i, k + 1); i = k + 1; continue; }
    if (c === '$' && (i === 0 || !LA_DINH_DANH.test(src[i - 1]))) {
      const m = /^\$([\p{L}_][\p{L}\p{N}_]*)?\$/u.exec(src.slice(i, i + 4000));
      if (m) {
        const tag = m[0]; const k = src.indexOf(tag, i + tag.length);
        const than = k < 0 ? src.slice(i + tag.length) : src.slice(i + tag.length, k);
        out += tag + ' ' + lamSachSql(than, giuChuoi) + ' ' + tag;
        i = k < 0 ? n : k + tag.length;
        continue;
      }
    }
    out += c; i++;
  }
  return out;
}

const RE_HAM = /create\s+(?:or\s+replace\s+)?function\s+(?:"?public"?\s*\.\s*)?"?([A-Za-z0-9_]+)"?\s*\(/gi;
const gomTen = (nd, ten) => { let m; const re = new RegExp(RE_HAM.source, 'gi'); while ((m = re.exec(nd))) ten.add(m[1].toLowerCase()); return ten; };
/** Bộ quét cũ (regex xoá chú thích). */
const tenHamCu = (nd) => gomTen(nd.replace(/\/\*[\s\S]*?\*\//g, ' ').replace(/--[^\n]*/g, ' '), new Set());
/** Bộ quét mới (lexer). */
const tenHamMoi = (nd) => gomTen(lamSachSql(nd), new Set());
/** Tên hàm = HỢP hai bộ quét (chuẩn hoá: bỏ ngoặc kép, schema public., chữ thường). */
function tenHam(nd) {
  const ten = tenHamCu(nd);
  tenHamMoi(nd).forEach((t) => ten.add(t));
  return ten;
}
const soDau = (f) => Number(f.slice(0, 3));
const laSql = (f) => f.endsWith('.sql') && !f.endsWith('_rollback.sql') && /^\d{3}_/.test(f);
const khoaFile = (f) => f.replace(/\.sql$/, '');
const gonKhoangTrang = (s) => s.replace(/\s+/g, ' ');

/** Phần văn bản (đã bỏ chú thích / chuỗi thường) của định nghĩa hàm `t` trong `nd`: từ `create … function t(` tới câu `create` kế tiếp hoặc hết file. */
function thanHam(nd, t) {
  const sach = lamSachSql(nd);
  const re = new RegExp('create\\s+(?:or\\s+replace\\s+)?function\\s+(?:"?public"?\\s*\\.\\s*)?"?' + t + '"?\\s*\\(', 'i');
  const m = re.exec(sach);
  if (!m) return '';
  const sau = sach.slice(m.index + m[0].length);
  const k = sau.search(/\bcreate\s+(?:or\s+replace\s+)?(?:function|trigger|table|index|policy|view|schema|type)\b/i);
  return gonKhoangTrang(k < 0 ? sau : sau.slice(0, k));
}

/** RUỘT hàm `t` trong `nd` (cặp dấu dollar đầu tiên sau câu create): bỏ chú thích, GIỮ nội dung chuỗi, gộp khoảng trắng. '' nếu không thấy. */
function ruotHam(nd, t) {
  const sach = lamSachSql(nd, true);
  const re = new RegExp('create\\s+(?:or\\s+replace\\s+)?function\\s+(?:"?public"?\\s*\\.\\s*)?"?' + t + '"?\\s*\\(', 'i');
  const m = re.exec(sach);
  if (!m) return '';
  const sau = sach.slice(m.index + m[0].length);
  const d = /\$([\p{L}_][\p{L}\p{N}_]*)?\$/u.exec(sau);
  if (!d) return '';
  const batDau = d.index + d[0].length; const ket = sau.indexOf(d[0], batDau);
  return gonKhoangTrang(ket < 0 ? sau.slice(batDau) : sau.slice(batDau, ket));
}

/** Thân gộp mong đợi = ruột bản của file chủ + các khối `them` đã duyệt. Trả { ruot } hoặc { loi }. */
function thanMongDoi(ruotChu, them) {
  let r = ruotChu;
  for (const x of them) {
    const sau = gonKhoangTrang(x.sau); const lan = r.split(sau).length - 1;
    if (lan !== 1) return { loi: `đoạn neo "${sau.slice(0, 60)}…" xuất hiện ${lan} lần trong bản pkmax-bit (cần đúng 1) — họ đã đổi hàm, gộp lại thân` };
    const vt = r.indexOf(sau) + sau.length;
    r = gonKhoangTrang(r.slice(0, vt) + ' ' + x.chen + ' ' + r.slice(vt));
  }
  return { ruot: r };
}

/** Kiểm một thân gộp: trả danh sách lý do sai (rỗng = đạt). `ds` là danh sách file đã sắp theo tên. */
function kiemGopThan(files, ds, f, t, cuoi) {
  const k = khoaFile(f) + ':' + t; const g = GOP_THAN[k]; const sai = [];
  const fChu = ds.find((x) => khoaFile(x) === g.chu);
  if (!fChu) return [`${k}: không thấy file chủ ${g.chu}`];
  if (!(fChu < f)) sai.push(`${f} phải xếp SAU ${fChu} thì mới là bản cuối`);
  if (g.da_thay_boi) {
    // T-500: thân ở `f` đã được file sau gộp lại — file sau phải là bản cuối, có mục GOP_THAN riêng, và mục đó phải bắt đầu bằng đúng các khối của `f` (gộp chuỗi)
    const kSau = g.da_thay_boi + ':' + t; const gSau = GOP_THAN[kSau];
    if (cuoi.get(t) !== g.da_thay_boi + '.sql') sai.push(`${t}() phải kết thúc ở ${g.da_thay_boi} (thay thân gộp ở ${f}), nay là ${cuoi.get(t)}`);
    if (!gSau) sai.push(`${kSau}: thiếu mục GOP_THAN cho bản thay ${f}`);
    else if (gSau.chu !== g.chu || JSON.stringify(gSau.them.slice(0, g.them.length)) !== JSON.stringify(g.them)) sai.push(`${kSau}: không bắt đầu bằng đúng các khối của ${k} (gộp chuỗi)`);
  } else if (cuoi.get(t) !== f) sai.push(`${t}() bị ${cuoi.get(t)} viết lại SAU thân gộp ở ${f} — gộp thân lại`);
  const cuoiPk = ds.filter((x) => x < f && !laDoiAi(x, files[x]) && !FILE_DOI_AI.some((r) => r.test(x)) && tenHam(files[x]).has(t)).pop();
  if (cuoiPk !== fChu) sai.push(`${t}(): bản cuối của pkmax-bit trước ${f} là ${cuoiPk}, không phải ${fChu} — đổi file chủ trong GOP_THAN và gộp lại thân`);
  const ruotChu = ruotHam(files[fChu], t); const ruotGop = ruotHam(files[f], t);
  if (!ruotChu) { sai.push(`${fChu} không còn định nghĩa ${t}()`); return sai; }
  const md = thanMongDoi(ruotChu, g.them);
  if (md.loi) { sai.push(`${t}(): ${md.loi}`); return sai; }
  if (ruotGop !== md.ruot) {
    let i = 0; while (i < ruotGop.length && i < md.ruot.length && ruotGop[i] === md.ruot[i]) i++;
    sai.push(`thân gộp ${t}() trong ${f} KHÁC bản ${fChu} + khối đã duyệt, đầu tiên tại ký tự ${i}: gộp "…${ruotGop.slice(Math.max(0, i - 30), i + 50)}…" ≠ mong đợi "…${md.ruot.slice(Math.max(0, i - 30), i + 50)}…"`);
  }
  return sai;
}

/** files: { tênFile: nộiDung }. Trả về { viPham, baoCao, chu } theo luật. */
function quet(files) {
  const ds = Object.keys(files).filter(laSql).sort();
  const chu = new Map();      // hàm của pkmax-bit (file KHÔNG phải đội AI, từ 046) → file đầu tiên
  const cu = new Map();       // hàm 001–045
  for (const f of ds) {
    const n = soDau(f);
    const ten = tenHam(files[f]);
    const doiAi = laDoiAi(f, files[f]) || FILE_DOI_AI.some((r) => r.test(f));
    if (n >= 46 && !doiAi) ten.forEach((t) => { if (!chu.has(t)) chu.set(t, f); });
    else if (n <= 45) ten.forEach((t) => { if (!cu.has(t)) cu.set(t, f); });
  }
  const cuoi = new Map();     // hàm → file CUỐI CÙNG (theo tên) định nghĩa nó
  for (const f of ds) tenHam(files[f]).forEach((t) => cuoi.set(t, f));
  const viPham = []; const baoCao = [];
  for (const f of ds) {
    if (!laDoiAi(f, files[f])) continue;   // chỉ file đội AI (danh sách tường minh hoặc dấu `-- DOI-AI`) bị luật
    for (const t of tenHam(files[f])) {
      const k = khoaFile(f) + ':' + t;
      if (chu.has(t) && GOP_THAN[k]) { kiemGopThan(files, ds, f, t, cuoi).forEach((s) => viPham.push(s)); continue; }
      if (chu.has(t) && !NGOAI_LE[k]) viPham.push(`${f} định nghĩa lại ${t}() (chủ: ${chu.get(t)})`);
      else if (!chu.has(t) && cu.has(t)) baoCao.push(`${f}: ${t}() (bản 001–045: ${cu.get(t)})`);
    }
  }
  return { viPham, baoCao, chu, cu };
}
const docDb = () => Object.fromEntries(fs.readdirSync(DB).filter(laSql).map((f) => [f, fs.readFileSync(path.join(DB, f), 'utf8')]));

test('file đội AI không viết lại hàm của pkmax-bit, trừ ngoại lệ nhóm C (file, hàm) ghi lý do và hai thân gộp (gui_thong_bao, dat_nguoi_ban_ghi)', () => {
  const { viPham } = quet(docDb());
  assert.deepStrictEqual(viPham, [], 'Hàm của pkmax-bit bị file đội AI viết lại — chuyển sang trigger / hàm riêng, hoặc thêm ngoại lệ (file:hàm) có lý do:\n' + viPham.join('\n'));
});

test('mọi file trong danh sách đội AI có thật; ngoại lệ nhóm C và thân gộp còn đúng thực tế (cặp file:hàm có thật và hàm đang thuộc pkmax-bit)', () => {
  const files = docDb();
  const { chu } = quet(files);
  const ten = new Set(Object.keys(files).map(khoaFile));
  const mat = [...DOI_AI_TUONG_MINH].filter((k) => !ten.has(k));
  assert.deepStrictEqual(mat, [], 'Danh sách DOI_AI_TUONG_MINH có file không còn: ' + mat.join(', '));
  const co = (f) => Object.keys(files).find((x) => khoaFile(x) === f);
  const thua = Object.keys(NGOAI_LE).filter((k) => {
    const [f, h] = k.split(':');
    return !co(f) || !tenHam(files[co(f)]).has(h) || !chu.has(h);
  });
  assert.deepStrictEqual(thua, [], 'Ngoại lệ không còn cần / sai tên: ' + thua.join(', '));
  const thuaGop = Object.keys(GOP_THAN).filter((k) => { const [f, h] = k.split(':'); return !co(f) || !tenHam(files[co(f)]).has(h) || !co(GOP_THAN[k].chu) || !chu.has(h); });
  assert.deepStrictEqual(thuaGop, [], 'Thân gộp không còn cần / sai tên: ' + thuaGop.join(', '));
});

test('thân gộp gui_thong_bao / dat_nguoi_ban_ghi là bản CUỐI trên CSDL dựng mới và mang dấu bản pkmax-bit + phần đội AI', () => {
  const files = docDb(); const ds = Object.keys(files).filter(laSql).sort();
  const cuoi = new Map(); for (const f of ds) tenHam(files[f]).forEach((t) => cuoi.set(t, f));
  for (const k of Object.keys(GOP_THAN)) {
    const [f, h] = k.split(':');
    const cuoiMong = (GOP_THAN[k].da_thay_boi || f) + '.sql';   // T-500: thân đã được file sau gộp lại thì file sau là bản cuối
    assert.strictEqual(cuoi.get(h), cuoiMong, `${h}() phải kết thúc ở thân gộp ${cuoiMong}`);
    assert.deepStrictEqual(kiemGopThan(files, ds, f + '.sql', h, cuoi), [], `thân gộp ${k}`);
  }
});

test('dải 001–045 (chế độ BÁO CÁO): in hàm cũ bị file đội AI viết lại, không làm đỏ', (t) => {
  const { baoCao } = quet(docDb());
  t.diagnostic(`hàm 001–045 bị file đội AI viết lại: ${baoCao.length}`);
  if (process.env.IN_BAO_CAO) console.log(baoCao.join('\n'));
  assert.ok(Array.isArray(baoCao));
});

// ── Tự kiểm bộ quét: các ca giả lập Codex nêu PHẢI bị bắt ──
test('bộ quét bắt tên hàm trong ngoặc kép / không schema / chú thích chen giữa; nhận diện file đội AI bằng danh sách tường minh hoặc dấu DOI-AI', () => {
  const sql = (ten, so) => 'create or replace function ' + ten + '(a int) returns int as $$ select ' + so + ' $$ language sql;';
  const goc = { '150_pkmax.sql': sql('public.duyet_luong', 1) };
  const AI = '-- DOI-AI\n';   // dòng đầu đánh dấu file đội AI (số bất kỳ, kể cả sau 597)
  const them = (file, nd) => ({ ...goc, [file]: AI + nd });
  const ca = [
    ['ngoặc kép + schema + chữ hoa', them('588_ai.sql', sql('"public"."Duyet_Luong"', 2))],
    ['không có schema', them('588_ai.sql', sql('duyet_luong', 2))],
    ['file trong danh sách tường minh (350, không cần dấu)', { ...goc, '350_sua_luong_codex.sql': sql('public.duyet_luong ', 2).toUpperCase() }],
    ['file đội AI số lớn hơn mọi file pkmax-bit (dấu DOI-AI)', them('900_ai.sql', sql('public.duyet_luong', 2))],
    ['chú thích chen giữa schema và tên', them('589_ai.sql', sql('public./*x*/duyet_luong', 2))],
    ['chú thích dòng chen giữa', them('589_ai.sql', 'create or replace function public. -- x\n duyet_luong(a int) returns int as $$ select 2 $$ language sql;')],
    ['định nghĩa giữa dòng "-- /*" và dòng "-- */"', them('589_ai.sql', '-- /*\n' + sql('public.duyet_luong', 2) + '\n-- */')],
    ["select '--'; create … cùng dòng", them('589_ai.sql', "select '--'; " + sql('public.duyet_luong', 2))],
    ['sau chú thích khối lồng nhau đã đóng', them('589_ai.sql', '/* a /* b */ c */ ' + sql('public.duyet_luong', 2))],
  ];
  for (const [ten, files] of ca) assert.strictEqual(quet(files).viPham.length, 1, 'ca "' + ten + '" phải bị bắt');
});

test('5 ca Codex (E-string, $ trong định danh, tag Unicode, tag dài, DO $$ … CREATE FUNCTION) phải bị bắt — cả bộ mới lẫn hợp hai bộ', () => {
  const dinhNghia = 'create or replace function public.duyet_luong(a int) returns int as $f$ select 2 $f$ language sql;';
  const tagDai = 'a'.repeat(100);
  const ca = [
    ['E-string có thoát \\\'', "select E'it\\'s'; " + dinhNghia],
    ['$$ trong định danh (x$$)', 'SELECT 1 AS x$$; ' + dinhNghia],
    ['$tag$ trong định danh (foo$tag$)', 'select foo$tag$; ' + dinhNghia],
    ['tag không phải ASCII', 'select $tên$ chuỗi $tên$; ' + dinhNghia],
    ['tag dài hơn 80 ký tự', 'select $' + tagDai + '$ chuỗi $' + tagDai + '$; ' + dinhNghia],
    ['định nghĩa trong DO $$ … $$', 'DO $$ BEGIN ' + dinhNghia.toUpperCase().replaceAll('$F$', '$f$') + ' END $$;'],
  ];
  for (const [ten, nd] of ca) {
    assert.ok(tenHamMoi(nd).has('duyet_luong'), 'bộ quét MỚI phải bắt ca "' + ten + '"');
    assert.strictEqual(quet({ '150_pkmax.sql': dinhNghia, '589_ai.sql': '-- DOI-AI\n' + nd }).viPham.length, 1, 'hợp hai bộ phải bắt ca "' + ten + '"');
  }
});

test('chú thích khối lồng nhau không báo nhầm; hàm chỉ nằm trong chú thích / chuỗi không bị tính; ngoại lệ theo đúng cặp; 001–045 chỉ báo cáo', () => {
  const sql = (ten, so) => 'create or replace function ' + ten + '(a int) returns int as $$ select ' + so + ' $$ language sql;';
  const goc = { '150_pkmax.sql': sql('public.duyet_luong', 1) };
  const AI = '-- DOI-AI\n';
  // chú thích khối lồng nhau, không định nghĩa: không báo; định nghĩa nằm trong lồng nhau: bộ MỚI không tính (bộ cũ có thể báo dư — chấp nhận)
  assert.strictEqual(quet({ ...goc, '589_ai.sql': AI + '/* a /* b */ c */ select 1;' }).viPham.length, 0, 'chú thích lồng nhau không có định nghĩa');
  assert.ok(!tenHamMoi('/* a /* b */ ' + sql('public.duyet_luong', 2) + ' */').has('duyet_luong'), 'bộ mới: định nghĩa trong chú thích khối lồng nhau không bị tính');
  // hàm chỉ nằm trong chú thích dòng / chuỗi
  assert.strictEqual(quet({ ...goc, '589_ai.sql': AI + '-- ' + sql('public.duyet_luong', 2) + '\n' }).viPham.length, 0, 'tên hàm trong chú thích dòng không phải định nghĩa');
  assert.ok(!tenHamMoi("select 'x ' || ' create function public.duyet_luong(a int)';").has('duyet_luong'), 'bộ mới: tên hàm trong chuỗi thường không bị tính');
  // file KHÔNG nhận diện là đội AI = của pkmax-bit: viết lại hàm không phải vi phạm (chủ trương của luật: chỉ file đội AI bị chặn)
  assert.strictEqual(quet({ ...goc, '500_pkmax.sql': sql('public.duyet_luong', 2) }).viPham.length, 0, 'file pkmax-bit (không dấu, không trong danh sách) không bị luật');
  assert.strictEqual(quet({ ...goc, '500_pkmax.sql': '-- Doi-AI giả\n' + sql('public.duyet_luong', 2) }).viPham.length, 0, 'dấu phải đúng "-- DOI-AI" ở DÒNG ĐẦU');
  assert.strictEqual(quet({ ...goc, '500_pkmax.sql': 'select 1;\n' + AI + sql('public.duyet_luong', 2) }).viPham.length, 0, 'dấu ở dòng thứ hai không có hiệu lực');
  // ngoại lệ nhóm C chỉ áp theo ĐÚNG cặp (file, hàm)
  const khac = { '150_pkmax.sql': sql('public.ds_ban_ghi', 1), '591_khac.sql': AI + sql('public.ds_ban_ghi', 2) };
  assert.strictEqual(quet(khac).viPham.length, 1, 'ngoại lệ theo cặp: ds_ban_ghi ở file không nằm trong danh sách phải bị bắt');
  const chiPkmax = { '412_pkmax.sql': sql('public.ham_chi_o_4xx', 1) };
  assert.strictEqual(quet(chiPkmax).viPham.length, 0, 'hàm chỉ ở file pkmax-bit: chính họ định nghĩa thì không bị luật');
  assert.strictEqual(quet({ ...chiPkmax, '588_ai.sql': AI + sql('public.ham_chi_o_4xx', 2) }).viPham.length, 1, 'file đội AI viết lại hàm do pkmax-bit làm chủ bị bắt');
  // hàm 001–045 chỉ báo cáo
  const cu = { '020_cu.sql': sql('public.ham_cu', 1), '588_ai.sql': AI + sql('public.ham_cu', 2) };
  const r = quet(cu);
  assert.strictEqual(r.viPham.length, 0, 'hàm 001–045 không làm đỏ');
  assert.strictEqual(r.baoCao.length, 1, 'hàm 001–045 được báo cáo');
});

test('THÂN GỘP: so TOÀN BỘ thân với bản pkmax-bit + khối đã duyệt — đỏ khi thay đổi lạ, pkmax-bit đổi mà không theo, thiếu khối đội AI, bị file khác đè sau; xanh khi đủ', () => {
  const ham = (ten, than) => 'create or replace function public.' + ten + '(p_id uuid, p_nguoi uuid[]) returns void language plpgsql as $$\nbegin\n' + than + '\nend $$;';
  const k = (f, h) => quet(f).viPham.filter((s) => s.includes(h));
  // ── dat_nguoi_ban_ghi: 545 + perform kiem_the_mo ngay sau kiểm quản lý thành viên ──
  const dauPk = "if not public.quan_ly_thanh_vien_the(p_id) then raise exception 'Chỉ người phụ trách, người Chịu trách nhiệm hoặc quản lý của thẻ mới thêm, bỏ hay đổi vai thành viên' using errcode = '42501'; end if;\n"
    + "delete from public.ban_ghi_nguoi where ban_ghi_id = p_id; -- chú thích bị bỏ";
  const them = "bỏ hay đổi vai thành viên' using errcode = '42501'; end if;";
  const bangPk = '545_quan_ly_thanh_vien_the.sql';   // tên file chủ khớp GOP_THAN
  const gop = '580_kenh_lead_va_the_ket_thuc.sql';
  const chenKm = (than) => than.replace(them, them + '\nperform public.kiem_the_mo(p_id);   -- 580');
  const day = { '282_pkmax.sql': ham('dat_nguoi_ban_ghi', 'null;'), [bangPk]: ham('dat_nguoi_ban_ghi', dauPk), [gop]: ham('dat_nguoi_ban_ghi', chenKm(dauPk)) };
  assert.deepStrictEqual(quet(day).viPham, [], 'thân gộp = bản pkmax-bit + đúng khối đã duyệt (chú thích / khoảng trắng khác không sao) → hợp lệ');
  // 1. thân gộp chỉ có phần đội AI (kiểu bản 352 cũ — mất quản lý thành viên của 545)
  assert.ok(k({ ...day, [gop]: ham('dat_nguoi_ban_ghi', 'perform public.kiem_the_mo(p_id);') }, 'KHÁC').length === 1, 'mất thân bản pkmax-bit phải đỏ');
  // 2. thân gộp chỉ chép bản pkmax-bit, thiếu khối đội AI
  assert.ok(k({ ...day, [gop]: ham('dat_nguoi_ban_ghi', dauPk) }, 'KHÁC').length === 1, 'mất khối đội AI phải đỏ');
  // 3. pkmax-bit sửa hàm mà thân gộp không theo → đỏ (cả khi vẫn còn các dấu cũ)
  assert.ok(k({ ...day, [bangPk]: ham('dat_nguoi_ban_ghi', dauPk + '\nperform public.them_buoc_moi(p_id);') }, 'KHÁC').length === 1, 'pkmax-bit đổi thân, thân gộp không theo: phải đỏ');
  assert.ok(k({ ...day, [bangPk]: ham('dat_nguoi_ban_ghi', 'perform 1;') }, 'dat_nguoi_ban_ghi').length >= 1, 'pkmax-bit đổi mất đoạn neo phải đỏ');
  // 4. file đứng sau viết lại hàm → thân gộp không còn là bản cuối
  assert.ok(k({ ...day, '599_sau.sql': ham('dat_nguoi_ban_ghi', dauPk) }, 'viết lại SAU thân gộp').length === 1, 'file sau đè thân gộp phải đỏ');
  // 4b. pkmax-bit có bản mới hơn file chủ đã khai (sau 545, trước 580) → phải đổi file chủ và gộp lại
  assert.ok(k({ ...day, '560_pkmax.sql': ham('dat_nguoi_ban_ghi', dauPk + '\nperform 2;') }, 'bản cuối của pkmax-bit').length === 1, 'có bản pkmax-bit mới hơn file chủ phải đỏ');
  // 5. thay đổi LẠ trong thân gộp (ngoài khối đã duyệt) → đỏ, kể cả đổi một chữ trong chuỗi hay thêm một câu
  assert.ok(k({ ...day, [gop]: ham('dat_nguoi_ban_ghi', chenKm(dauPk) + '\nperform public.lam_gi_do(p_id);') }, 'KHÁC').length === 1, 'chèn câu lạ vào thân gộp phải đỏ');
  assert.ok(k({ ...day, [gop]: ham('dat_nguoi_ban_ghi', chenKm(dauPk).replace('where ban_ghi_id = p_id', 'where ban_ghi_id <> p_id')) }, 'KHÁC').length === 1, 'đổi điều kiện trong thân gộp phải đỏ');
  assert.ok(k({ ...day, [gop]: ham('dat_nguoi_ban_ghi', chenKm(dauPk).replace('mới thêm', 'mới xoá')) }, 'KHÁC').length === 1, 'đổi một chữ trong chuỗi (câu báo lỗi) phải đỏ');

  // ── gui_thong_bao: 529 + `if v_id is null then return; end if;` ngay sau câu insert … returning ──
  const tbPk = "declare v_id uuid; v_nd text; begin insert into public.thong_bao values (1) returning id, noi_dung into v_id, v_nd; begin perform realtime.send(jsonb_build_object('id', v_id, 'noi_dung', v_nd), 'thong_bao', 'nv', true); exception when others then null; end;";
  const tbGop = tbPk.replace('v_id, v_nd;', 'v_id, v_nd; if v_id is null then return; end if;');
  const gTb = '584_du_lieu_khach_nhat_ky_thong_bao.sql';
  const dayTb = { '023_cu.sql': ham('gui_thong_bao', 'null;'), '529_che_sdt_realtime.sql': ham('gui_thong_bao', tbPk), [gTb]: ham('gui_thong_bao', tbGop) };
  assert.deepStrictEqual(k(dayTb, 'gui_thong_bao'), [], 'gui_thong_bao gộp đủ → hợp lệ');
  assert.ok(k({ ...dayTb, [gTb]: ham('gui_thong_bao', tbPk) }, 'KHÁC').length === 1, 'gui_thong_bao thiếu kiểm v_id null phải đỏ');
  assert.ok(k({ ...dayTb, '529_che_sdt_realtime.sql': ham('gui_thong_bao', 'null;') }, 'gui_thong_bao').length >= 1, '529 đổi thân (mất đoạn neo) phải đỏ');
  // ca Codex: đổi payload realtime từ nội dung đã lưu sang p_noi_dung — vẫn đủ mọi dấu cũ nhưng thân khác → đỏ
  assert.ok(k({ ...dayTb, [gTb]: ham('gui_thong_bao', tbGop.replace("'noi_dung', v_nd", "'noi_dung', p_noi_dung")) }, 'KHÁC').length === 1, 'đổi payload realtime sang p_noi_dung phải đỏ');
  // ca Codex: main thêm kiểm quyền vào 529 mà thân gộp đè mất → đỏ
  assert.ok(k({ ...dayTb, '529_che_sdt_realtime.sql': ham('gui_thong_bao', tbPk.replace('begin insert', 'begin perform public.kiem_quyen(p_nv); insert')) }, 'KHÁC').length === 1, 'main thêm kiểm quyền mà thân gộp không theo phải đỏ');
});

// GHI CHÚ (soát vòng 1): file migration MỚI do đội AI viết mà KHÔNG nằm trong DOI_AI_TUONG_MINH và KHÔNG có dòng đầu `-- DOI-AI` bị luật coi là của pkmax-bit (bỏ qua âm thầm).
// Không có cách gọn để phân biệt tự động (số file của hai bên cùng tăng sau 597), nên chỉ IN danh sách file số ≥ 598 chưa được nhận diện để người soát PR đối chiếu.
test('báo cáo file migration số ≥ 598 chưa nhận diện là đội AI (không làm đỏ — người soát PR đối chiếu tác giả)', (t) => {
  const files = docDb();
  const la = Object.keys(files).filter((f) => soDau(f) >= 598 && !laDoiAi(f, files[f])).sort();
  t.diagnostic(`file số ≥ 598 coi là của pkmax-bit (không dấu DOI-AI): ${la.length}${la.length ? ' — ' + la.join(', ') : ''}`);
  assert.ok(Array.isArray(la));
});
