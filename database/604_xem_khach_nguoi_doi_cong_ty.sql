-- DOI-AI
-- 604 (T-454 PR-4; nguyên là 601 của PR-2 cũ, tách khỏi PR-2 sau Codex vòng 2 — luật soát tối đa 2 vòng) (T-454 hậu kiểm PR #29, biên bản .team/kiem-duyet/T-454-hau-kiem-pr29-15-12.md mục A.4): người đổi công ty không đọc hồ sơ khách công ty nhận.
--   Lỗi: xem_duoc_doi_tac (029:98-104) cho mọi người xem được một thẻ đọc hồ sơ khách gắn thẻ đó; vài hàm khác đọc thẳng doi_tac theo quyền xem thẻ.
--   Người đổi công ty giữ dòng Theo dõi chéo (578:89-96) để còn bấm Khôi phục; khi công ty nhận gộp khách (gop_doi_tac 071 / 597) hoặc gắn hồ sơ
--   sẵn có (gan_doi_tac 282:374) vào thẻ, người đổi đọc được tên, SĐT, địa chỉ, ghi chú nội bộ, kênh, thẻ khác… của công ty nhận.
--   Sửa: hàm nội bộ an_khach_nguoi_doi_ct(thẻ) — một điều kiện dùng chung: có lần đổi (ban_ghi_chuyen_ct) của thẻ do chính người gọi, đến công ty
--   đang giữ thẻ, chưa khôi phục, VÀ người gọi là thành viên chéo của thẻ với vai Theo dõi (vai lần đổi đặt, 578). Các lối đã đóng bằng điều kiện này:
--     · xem_duoc_doi_tac (thân 029 chỉ CHÈN một khối, dải 001–045 chế độ báo cáo): RLS doi_tac / doi_tac_kenh, chi_tiet_doi_tac, tim_doi_tac,
--       ds_doi_tac, danh_ba_kenh, chung_tu_doi_tac và mọi hàm khác gọi xem_duoc_doi_tac;
--     · soát vòng 1 — các hàm đọc thẳng doi_tac theo quyền xem thẻ, chỉ CHÈN điều kiện (GOP_THAN trong backend/tests/luatChuHamPkmax.test.js):
--       thong_tin_lap (497, địa chỉ khách), lich_su_kien (257, tên / SĐT / địa chỉ khách của deal gốc), chi_tiet_du_an (285), ds_du_an (287, tên khách).
--   Cách rà (soát vòng 1): grep doi_tac / dia_chi / sdt trên bản mới nhất, rồi quét thực nghiệm trên PGlite — gọi MỌI hàm public authenticated chạy
--   được (tham số đoán theo tên) với vai người đổi, khách của công ty nhận mang dấu riêng: chỉ 4 hàm trên còn trả. Không phải lối: hội thoại
--   (hop_thu_chi_tiet, RLS kh_hoi_thoai — 282 đã chặn thành viên chéo); hàm tiền (chi_tiet_chung_tu, ds_chung_tu, ke_toan_*) cần quyền xem tiền
--   mà vai Theo dõi không có; xem_sdt_lenh_lap chỉ cho thẻ Lắp đặt (lối qua thẻ con: đoạn Codex vòng 1 dưới); không khung nhìn nào đọc doi_tac.
--   KHÔNG che (ngoài phạm vi): tiêu đề / trường của chính thẻ — dữ liệu thẻ, không phải hồ sơ khách.
--   Không đổi: quản trị HST, người tạo khách còn làm ở công ty, thành viên chéo do quản trị HST thêm (282, anh quyết 30/11), người đổi được quản trị
--   HST cố ý đổi vai khác Theo dõi (chỉ quản trị HST đổi được vai dòng chéo — 545), người đổi đã khôi phục, người đổi sau đó vào làm ở công ty nhận.
--   Quản trị HST lưu lại người đổi với vai Theo dõi thì vẫn ẩn (không phân biệt được với dòng lần đổi đặt — đóng khi nghi ngờ).
--   Codex vòng 1 — lối qua THẺ CON: thong_tin_lap và xem_sdt_lenh_lap lấy khách theo deal gốc (the_deal_goc) nhưng kiểm quyền trên thẻ con
--   (Sản xuất / Lắp đặt còn ở công ty cũ): người đổi (kể cả khi công ty nhận đã gỡ khỏi deal) và mọi người khác chỉ xem thẻ con đọc được địa chỉ /
--   SĐT trong hồ sơ riêng của công ty nhận. Sửa: hàm nội bộ an_khach_goc_doi_ct(thẻ) — thẻ deal: như an_khach_nguoi_doi_ct; thẻ con: deal gốc có
--   lần đổi chưa khôi phục (đến công ty đang giữ deal) xảy ra SAU khi thẻ con được lập VÀ người gọi không đọc được chính hồ sơ khách của deal
--   (xem_duoc_doi_tac) → ẩn. Thẻ con công ty nhận lập SAU lần đổi (bàn giao của công ty nhận, 497 / 567) giữ như cũ. Không che: địa chỉ lắp riêng
--   của deal (trường thẻ) và dòng "Địa chỉ lắp" đã bàn giao trong mô tả thẻ Lắp đặt (262 / 298 / 497). Quét lại có thẻ Sản xuất / Lắp đặt lập
--   trước lần đổi: chỉ 2 hàm này trả hồ sơ của công ty nhận qua thẻ con. Hệ quả (SIẾT): đội lắp / xưởng ở công ty cũ không lấy SĐT / địa chỉ hồ
--   sơ khách của công ty nhận qua lệnh lập trước lần đổi (cách mở lại: xem "Đường mở lại" cuối phần này).
--   Không đổi chữ ký. SIẾT, không NỚI (so với main). Lui: 604_xem_khach_nguoi_doi_cong_ty_rollback.sql.
--   Test: database/tests/604_xem_khach_nguoi_doi_cong_ty.test.sql (đỏ trước 604 ở "CA1"; ở PR-2 cũ: trên bản trước soát vòng 1 đỏ ở "CA2b",
--   trên 2bc580a đỏ ở "CA7" — qua thẻ Sản xuất / Lắp đặt; trên bản chép 601 → 604 chưa sửa đỏ ở "CA8" — lệnh lắp A lập sau lần đổi;
--   soát vòng 1 PR-4: trên ea8e593 đỏ ở "CA11" — khách đổi địa chỉ / địa chỉ lắp riêng, và "CA10" — đặt xưởng khác / đổi xưởng sang công ty thứ ba).
--   PR-4 (sửa CHẶN Codex vòng 2 của PR-2 cũ, 636d8a5 dòng 57): điều kiện "thẻ con lập SAU lần đổi = bàn giao của công ty nhận" sai — quản lý
--   công ty cũ vẫn gọi tao_the_ldvc từ thẻ Sản xuất cũ còn ở công ty cũ; lệnh mới lập sau lần đổi nên không bị che: thong_tin_lap / xem_sdt_lenh_lap
--   trả địa chỉ / SĐT hồ sơ riêng của công ty nhận, và tao_the_ldvc chép "Khách: … — Địa chỉ lắp: …" của hồ sơ đó vào mô tả lệnh. Sửa:
--     · bằng chứng bàn giao không còn là mốc thời gian mà là NGƯỜI LẬP (cột ban_ghi.nguoi_tao): thẻ con chỉ là bàn giao của công ty nhận khi chính
--       nó hoặc một thẻ trên chuỗi ngược về deal (không kể deal) do thành viên công ty nhận (thanh_vien còn hiệu lực ngày lập thẻ) hoặc quản trị
--       HST lập — the_con_ban_giao_cua. Mốc thời gian chỉ còn là điều kiện THÊM (lập từ lần đổi trở đi), không bao giờ tự nó mở che;
--     · tao_the_ldvc (thân 573 + 604 chỉ chèn một khối): lệnh lắp mới không phải bàn giao của công ty nhận (người gọi không là thành viên công ty
--       nhận / quản trị HST và thẻ Sản xuất không thuộc chuỗi bàn giao của công ty nhận — lenh_lap_moi_an_khach) thì KHÔNG chép tên viết tắt /
--       địa chỉ hồ sơ khách vào mô tả. Lệnh vẫn lập được (không chặn việc xưởng bàn giao lắp); đội lắp lấy địa chỉ lắp riêng của deal (trường thẻ)
--       qua thong_tin_lap như cũ, địa chỉ / SĐT hồ sơ khách: xem "Đường mở lại";
--     · GHI CHÚ kiem-duyet vòng 2 (ẩn thừa): thẻ con thuộc CHÍNH công ty đang giữ deal, người xem đang làm ở công ty đó → không che (hồ sơ của
--       chính công ty mình, vd. deal đổi A → B rồi về A; hoặc xưởng / đội lắp nằm ở công ty nhận).
--   Soát vòng 1 PR-4 (kiem-duyet + Codex, cùng họ CHẶN trên — chữ đã CHÉP vào thẻ / tin, an_khach_goc_doi_ct không che được):
--     · tao_sx_con (thân 520 + chèn một khối): đặt xưởng khác ở công ty thứ ba từ thẻ Sản xuất không phải bàn giao của công ty đang giữ deal, người
--       bấm không phải người công ty đó (lenh_lap_moi_an_khach) → không chép "Khách: … — Địa chỉ lắp: …" của hồ sơ khách công ty nhận vào mô tả;
--     · doi_ban_giao_sx (thân 568 + chèn một khối): đổi xưởng sang công ty thứ ba, cùng điều kiện → không chép tên / địa chỉ hồ sơ khách và mô tả
--       deal của công ty nhận vào mô tả thẻ (thẻ sang xưởng mới không có mô tả);
--     · doi_dia_chi_the_lap (thân 497 + chèn khối; gọi từ trigger dia_chi_khach_doi và dat_thong_tin_lap): lệnh lắp đang mở không phải bàn giao
--       của công ty đang giữ deal (the_con_an_khach_goc — xét theo lệnh, không theo người sửa) → khách đổi địa chỉ: bỏ qua lệnh đó (không sửa mô
--       tả, không báo); đổi địa chỉ lắp riêng của deal: chỉ chép trường của deal (trống = "chưa có"), tin không mang địa chỉ hồ sơ khách.
--     Rà lại mọi chỗ chép 'Khách: ' / 'Địa chỉ lắp: ' trên bản mới nhất: tao_the_san_xuat (490) chỉ gọi được với quyền Bàn giao của deal (người
--     công ty đang giữ deal); doi_don_vi_lap (528) / doi_doi_lap (496) không chép hồ sơ khách; còn lại là bản cũ đã bị thay.
--   SIẾT còn lại (ghi trong thân PR): thẻ con lập trước lần đổi ở công ty THỨ BA (xưởng / đội lắp không thuộc công ty đang giữ deal) vẫn che với
--   người không đọc được hồ sơ khách; lệnh lắp mới / đơn đặt xưởng khác / thẻ đổi xưởng do công ty cũ làm từ thẻ Sản xuất cũ không có tên / địa
--   chỉ hồ sơ khách trong mô tả.
--   Đường mở lại (soát vòng 1 PR-4, NÊN SỬA kiem-duyet — sửa lời cũ "công ty nhận bàn giao lại"): doi_don_vi_lap (402 / 528) và doi_ban_giao_sx
--   chỉ đổi công ty của thẻ, KHÔNG đổi người lập nên không tính là bàn giao; tao_the_ldvc từ thẻ Sản xuất đã có lệnh lắp bị chặn. Cách mở lại:
--   (1) công ty đang giữ deal đặt địa chỉ lắp riêng của deal (dat_thong_tin_lap) — thong_tin_lap trả và doi_dia_chi_the_lap chép vào mô tả lệnh;
--   (2) khôi phục deal về công ty cũ (603). SĐT hồ sơ khách qua lệnh lập trước lần đổi: không có đường mở lại — đội lắp hỏi công ty đang giữ deal.
begin;

-- Người gọi chỉ còn xem thẻ nhờ dòng Theo dõi chéo do CHÍNH MÌNH đổi công ty thẻ → ẩn hồ sơ khách của công ty nhận. Hàm nội bộ (gọi từ các hàm
--   security definer bên dưới). Dò chỉ mục ban_ghi_chuyen_ct theo thẻ trước; chỉ hỏi vai chéo khi thẻ có lần đổi chưa khôi phục của chính mình.
create function public.an_khach_nguoi_doi_ct(p_the uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select case when exists (select 1 from public.ban_ghi b join public.ban_ghi_chuyen_ct h on h.ban_ghi_id = b.id
                           where b.id = p_the and h.nguoi_id = public.toi() and h.den_cong_ty_id = b.cong_ty_id and h.khoi_phuc_luc is null)
              then coalesce(public.vai_thanh_vien_cheo(p_the, public.toi()) = 'theo_doi', false)
              else false end
$$;
revoke all on function public.an_khach_nguoi_doi_ct(uuid) from public, anon, authenticated;

-- PR-4: người lập p_nguoi tính là người của công ty p_cong_ty vào ngày p_ngay: thành viên còn hiệu lực ngày đó, hoặc quản trị HST của p_hst.
create function public.ban_giao_boi_cong_ty(p_nguoi uuid, p_cong_ty uuid, p_hst uuid, p_ngay date) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_nguoi is not null and (
    exists (select 1 from public.thanh_vien t where t.nhan_vien_id = p_nguoi and t.cong_ty_id = p_cong_ty
            and t.tu_ngay <= p_ngay and (t.den_ngay is null or t.den_ngay >= p_ngay))
    or exists (select 1 from public.quan_tri_he_sinh_thai q where q.he_sinh_thai_id = p_hst and q.nhan_vien_id = p_nguoi))
$$;
revoke all on function public.ban_giao_boi_cong_ty(uuid, uuid, uuid, date) from public, anon, authenticated;

-- PR-4 (sửa CHẶN Codex vòng 2): thẻ con p_the là bàn giao của công ty p_cong_ty khi chính nó hoặc một thẻ trên chuỗi đi ngược liên kết về deal
--   gốc (tối đa 3 bước như the_deal_goc, dừng ở thẻ CRM, không kể deal) do người của công ty đó lập (ban_giao_boi_cong_ty, theo nguoi_tao) VÀ
--   lập từ lúc p_tu (lần đổi) trở đi. Thẻ công ty cũ tự lập từ thẻ cũ của mình (vd. tao_the_ldvc từ thẻ Sản xuất cũ) không phải bàn giao.
create function public.the_con_ban_giao_cua(p_the uuid, p_cong_ty uuid, p_tu timestamptz) returns boolean
language sql stable security definer set search_path = '' as $$
  with recursive c(id, sau) as (
    select p_the, 0
    union all
    select lk.nguon_id, c.sau + 1 from c join public.ban_ghi x on x.id = c.id join public.module mx on mx.id = x.module_id
    join public.ban_ghi_lien_ket lk on lk.dich_id = c.id where c.sau < 3 and mx.ma <> 'crm')
  select exists (select 1 from c join public.ban_ghi b on b.id = c.id join public.module m on m.id = b.module_id
                 where m.ma <> 'crm' and b.tao_luc >= p_tu
                   and public.ban_giao_boi_cong_ty(b.nguoi_tao, p_cong_ty, b.he_sinh_thai_id, b.tao_luc::date))
$$;
revoke all on function public.the_con_ban_giao_cua(uuid, uuid, timestamptz) from public, anon, authenticated;

-- Codex vòng 1 + PR-4: hồ sơ khách đọc theo deal gốc (thong_tin_lap, xem_sdt_lenh_lap). Thẻ deal: như an_khach_nguoi_doi_ct. Thẻ con (Sản xuất /
--   Lắp đặt): deal gốc có lần đổi chưa khôi phục đến công ty đang giữ deal → ẩn, TRỪ KHI (a) thẻ con thuộc chính công ty đang giữ deal và người gọi
--   đang làm ở đó (GHI CHÚ kiem-duyet vòng 2: hồ sơ của chính công ty mình), (b) thẻ con là bàn giao của công ty đang giữ deal (the_con_ban_giao_cua,
--   theo người lập — không theo mốc thời gian như bản 636d8a5), hoặc (c) người gọi đọc được chính hồ sơ khách của deal (xem_duoc_doi_tac).
--   Không dựa vào dòng Theo dõi chéo: người đổi đã bị gỡ khỏi deal vẫn ẩn.
create function public.an_khach_goc_doi_ct(p_the uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare c public.ban_ghi; d public.ban_ghi; v_luc timestamptz;
begin
  select * into c from public.ban_ghi where id = p_the;
  if not found then return false; end if;
  select * into d from public.ban_ghi where id = public.the_deal_goc(p_the);
  if not found then return false; end if;
  if d.id = c.id then return public.an_khach_nguoi_doi_ct(p_the); end if;
  if d.doi_tac_id is null then return false; end if;
  -- lần đổi chưa khôi phục gần nhất đến công ty đang giữ deal; không có → hồ sơ khách vẫn của công ty lập thẻ con, không che
  select max(h.luc) into v_luc from public.ban_ghi_chuyen_ct h
  where h.ban_ghi_id = d.id and h.khoi_phuc_luc is null and h.den_cong_ty_id = d.cong_ty_id;
  if v_luc is null then return false; end if;
  if c.cong_ty_id = d.cong_ty_id and public.dang_lam_o(d.cong_ty_id) then return false; end if;
  if public.the_con_ban_giao_cua(c.id, d.cong_ty_id, v_luc) then return false; end if;
  return not public.xem_duoc_doi_tac(d.doi_tac_id);
end $$;
revoke all on function public.an_khach_goc_doi_ct(uuid) from public, anon, authenticated;

-- PR-4: lệnh lắp p_nguoi sắp lập từ thẻ Sản xuất p_sx có được chép hồ sơ khách (tên viết tắt, địa chỉ) của deal gốc vào mô tả không. Mô tả ai xem
--   lệnh cũng đọc, nên không xét người đọc: deal có lần đổi chưa khôi phục đến công ty đang giữ deal, người lập không phải người của công ty đó
--   (ban_giao_boi_cong_ty) và thẻ Sản xuất không thuộc chuỗi bàn giao của công ty đó (the_con_ban_giao_cua) → true = KHÔNG chép.
--   Soát vòng 1 PR-4: dùng chung cho đơn đặt xưởng khác (tao_sx_con) và thẻ đổi sang xưởng công ty thứ ba (doi_ban_giao_sx) — cùng câu hỏi "người
--   bấm / thẻ Sản xuất có phải bàn giao của công ty đang giữ deal không".
create function public.lenh_lap_moi_an_khach(p_sx uuid, p_nguoi uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare d public.ban_ghi; v_luc timestamptz;
begin
  select * into d from public.ban_ghi where id = public.the_deal_goc(p_sx);
  if not found or d.doi_tac_id is null then return false; end if;
  select max(h.luc) into v_luc from public.ban_ghi_chuyen_ct h
  where h.ban_ghi_id = d.id and h.khoi_phuc_luc is null and h.den_cong_ty_id = d.cong_ty_id;
  if v_luc is null then return false; end if;
  return not (public.ban_giao_boi_cong_ty(p_nguoi, d.cong_ty_id, d.he_sinh_thai_id, current_date)
              or public.the_con_ban_giao_cua(p_sx, d.cong_ty_id, v_luc));
end $$;
revoke all on function public.lenh_lap_moi_an_khach(uuid, uuid) from public, anon, authenticated;

-- Soát vòng 1 PR-4: thẻ con p_the ĐÃ LẬP (Sản xuất / Lắp đặt) có phải bỏ hồ sơ khách của deal gốc khỏi nội dung CHÉP vào thẻ (mô tả, tin báo theo
--   thẻ) không — ai xem thẻ cũng đọc mô tả, nên không xét người đọc: deal gốc có lần đổi chưa khôi phục đến công ty đang giữ deal, thẻ không thuộc
--   công ty đó và không là bàn giao của công ty đó (the_con_ban_giao_cua) → true. Dùng ở doi_dia_chi_the_lap (khách đổi địa chỉ / đổi địa chỉ lắp).
create function public.the_con_an_khach_goc(p_the uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare c public.ban_ghi; d public.ban_ghi; v_luc timestamptz;
begin
  select * into c from public.ban_ghi where id = p_the;
  if not found then return false; end if;
  select * into d from public.ban_ghi where id = public.the_deal_goc(p_the);
  if not found or d.id = c.id or d.doi_tac_id is null then return false; end if;
  select max(h.luc) into v_luc from public.ban_ghi_chuyen_ct h
  where h.ban_ghi_id = d.id and h.khoi_phuc_luc is null and h.den_cong_ty_id = d.cong_ty_id;
  if v_luc is null or c.cong_ty_id = d.cong_ty_id then return false; end if;
  return not public.the_con_ban_giao_cua(c.id, d.cong_ty_id, v_luc);
end $$;
revoke all on function public.the_con_an_khach_goc(uuid) from public, anon, authenticated;

-- xem_duoc_doi_tac (thân 029 + 604 chỉ chèn khối, đánh dấu /* 604 */ hoặc "-- 604"): nhánh "qua thẻ" bỏ thẻ mà người gọi chỉ còn xem nhờ dòng Theo dõi chéo do chính mình đổi công ty (an_khach_nguoi_doi_ct)
create or replace function public.xem_duoc_doi_tac(p_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.doi_tac d where d.id = p_id and (
    d.he_sinh_thai_id in (select public.hst_toi_quan_tri())
    or (d.tao_boi = public.toi() and public.dang_lam_o(d.cong_ty_id))
    or exists (select 1 from public.ban_ghi b where b.doi_tac_id = d.id and public.co_quyen_ban_ghi(b.id, 'xem')
               -- 604: thẻ mình chỉ còn xem nhờ dòng Theo dõi chéo do chính mình đổi công ty (572 / 578) thì không mở hồ sơ khách ở công ty nhận
               and not public.an_khach_nguoi_doi_ct(b.id))))
$$;
revoke execute on function public.xem_duoc_doi_tac(uuid) from public, anon;
grant execute on function public.xem_duoc_doi_tac(uuid) to authenticated;

-- thong_tin_lap (thân 497 + 604 chỉ chèn khối, đánh dấu /* 604 */ hoặc "-- 604"): người đổi công ty, và người chỉ xem thẻ con lập trước lần đổi deal gốc (an_khach_goc_doi_ct), không nhận địa chỉ hồ sơ khách của công ty nhận qua tab lịch lắp
create or replace function public.thong_tin_lap(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_ma text; d public.ban_ghi; v_khach text;
begin
  select m.ma into v_ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_the;
  if not found or not public.co_quyen_ban_ghi(p_the, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  if v_ma not in ('crm', 'san_xuat', 'ldvc') then raise exception 'Chỉ có ở deal, thẻ Sản xuất, thẻ Lắp đặt'; end if;
  select * into d from public.ban_ghi where id = public.the_deal_goc(p_the);
  if not found then return null; end if;
  select nullif(dia_chi, '') into v_khach from public.doi_tac where id = d.doi_tac_id;
  -- 604: người đổi công ty chỉ còn xem deal nhờ dòng Theo dõi chéo do mình đổi; hoặc (Codex vòng 1) thẻ con lập trước lần đổi deal gốc mà
  --      người gọi không đọc được hồ sơ khách của deal → không trả địa chỉ hồ sơ khách của công ty nhận (an_khach_goc_doi_ct)
  if public.an_khach_goc_doi_ct(p_the) then v_khach := null; end if;
  return jsonb_build_object('dia_chi_lap', coalesce(d.dia_chi_lap, v_khach), 'rieng', d.dia_chi_lap is not null, 'so_do', d.so_do, 'ma_mau', d.ma_mau)
    || case when v_ma = 'crm' then jsonb_build_object('dia_chi_khach', v_khach, 'co_lich', exists (select 1 from public.ld_cua_deal(d.id)),
                                                      'sua', public.co_quyen_ban_ghi(p_the, 'sua')) else '{}' end;
end $$;
revoke execute on function public.thong_tin_lap(uuid) from public, anon;
grant execute on function public.thong_tin_lap(uuid) to authenticated;

-- xem_sdt_lenh_lap (thân 298 + 604 chỉ chèn khối, đánh dấu /* 604 */ hoặc "-- 604"): lệnh lắp lập trước lần đổi deal gốc: người không đọc được hồ sơ khách của công ty nhận không lấy SĐT khách (an_khach_goc_doi_ct)
create or replace function public.xem_sdt_lenh_lap(p_the uuid) returns text
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; v_dt uuid; v_sdt text;
begin
  select * into b from public.ban_ghi where id = p_the;
  if not found or not public.co_quyen_ban_ghi(p_the, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'ldvc' then raise exception 'Chỉ xem SĐT khách từ lệnh lắp đặt'; end if;
  if b.ket_thuc_luc is not null and not public.co_quyen_ban_ghi(p_the, 'chot') then
    raise exception 'Lệnh lắp đã xong — không xem SĐT khách nữa' using errcode = '42501';
  end if;
  select d.doi_tac_id into v_dt from public.ban_ghi d where d.id = public.the_deal_goc(p_the);
  select nullif(sdt, '') into v_sdt from public.doi_tac where id = v_dt;
  -- 604 (Codex vòng 1): lệnh lắp lập trước lần đổi deal gốc, người gọi không đọc được hồ sơ khách của deal → không trả SĐT của công ty nhận
  if public.an_khach_goc_doi_ct(p_the) then v_sdt := null; end if;
  if v_sdt is null then return null; end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'doi_tac', p_the::text, 'XEM', jsonb_build_object('cot', 'sdt', 'doi_tac_id', v_dt), b.cong_ty_id, b.he_sinh_thai_id,
          'Xem SĐT khách của lệnh lắp');
  return v_sdt;
end $function$;
revoke execute on function public.xem_sdt_lenh_lap(uuid) from public, anon;
grant execute on function public.xem_sdt_lenh_lap(uuid) to authenticated;

-- lich_su_kien (thân 257 + 604 chỉ chèn khối, đánh dấu /* 604 */ hoặc "-- 604"): lịch lắp lấy khách theo deal gốc: deal người gọi chỉ còn xem nhờ lần mình đổi công ty (an_khach_nguoi_doi_ct) thì không trả tên / SĐT / địa chỉ khách
create or replace function public.lich_su_kien(p_cong_ty uuid, p_tu date, p_den date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_m uuid; v_loai uuid; v_gio uuid; v_gio_kt uuid; v_dd uuid; v_toi uuid := public.toi();
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if p_tu is null or p_den is null or p_den < p_tu then raise exception 'Khoảng ngày không hợp lệ'; end if;
  if p_den - p_tu > 800 then raise exception 'Khoảng ngày tối đa 800 ngày'; end if;
  select m.id into v_m from public.module m join public.cong_ty c on c.he_sinh_thai_id = m.he_sinh_thai_id and c.id = p_cong_ty where m.ma = 'su_kien';
  if v_m is null then return '[]'; end if;
  select id into v_loai from public.module_truong where module_id = v_m and kieu = 'chon_mot' order by thu_tu limit 1;
  select id into v_gio from public.module_truong where module_id = v_m and ten ilike 'giờ%' and ten not ilike 'giờ kết thúc%' order by thu_tu limit 1;
  select id into v_gio_kt from public.module_truong where module_id = v_m and ten ilike 'giờ kết thúc%' order by thu_tu limit 1;
  select id into v_dd from public.module_truong where module_id = v_m and ten ilike 'địa điểm%' order by thu_tu limit 1;
  return (select coalesce(jsonb_agg(jsonb_build_object(
      'id', s.id, 'so', s.so, 'tieu_de', s.tieu_de, 'ngay', s.han_chot, 'mo_ta', s.mo_ta, 'ly_do', s.ly_do_ket_thuc,
      'gio', coalesce(nullif(s.truong ->> v_gio::text, ''), to_char(s.han_gio, 'HH24:MI')),
      'gio_ket_thuc', nullif(s.truong ->> v_gio_kt::text, ''),
      'loai', s.truong ->> v_loai::text, 'dia_diem', s.truong ->> v_dd::text,
      'buoc_id', s.buoc_id, 'buoc', mb.ten, 'buoc_loai', mb.loai, 'phu_trach_id', s.phu_trach_id, 'phu_trach', pt.ho_ten,
      'nguoi_tao_id', s.nguoi_tao, 'nguoi_tao', (select n.ho_ten from public.nhan_vien n where n.id = s.nguoi_tao), 'tao_luc', s.tao_luc,
      'duoc_sua', public.co_quyen_ban_ghi(s.id, 'sua'),
      'so_binh_luan', (select count(*) from public.ban_ghi_binh_luan bl where bl.ban_ghi_id = s.id and not coalesce(bl.rieng, false)),
      'tham_gia', (select coalesce(jsonb_agg(jsonb_build_object('id', n.nhan_vien_id, 'ho_ten', x.ho_ten, 'phan_hoi', ph.trang_thai) order by x.ho_ten), '[]')
                   from public.ban_ghi_nguoi n join public.nhan_vien x on x.id = n.nhan_vien_id
                   left join public.su_kien_phan_hoi ph on ph.ban_ghi_id = s.id and ph.nhan_vien_id = n.nhan_vien_id
                   where n.ban_ghi_id = s.id and n.nhan_vien_id is distinct from s.phu_trach_id),
      'phu_trach_phan_hoi', (select ph.trang_thai from public.su_kien_phan_hoi ph where ph.ban_ghi_id = s.id and ph.nhan_vien_id = s.phu_trach_id),
      'toi_trong', s.phu_trach_id = v_toi or exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = s.id and n.nhan_vien_id = v_toi),
      'toi_phan_hoi', (select ph.trang_thai from public.su_kien_phan_hoi ph where ph.ban_ghi_id = s.id and ph.nhan_vien_id = v_toi),
      'goc', case when g.id is not null then jsonb_build_object('id', g.id, 'so', g.so, 'tieu_de', g.tieu_de, 'module', gm.ma, 'module_ten', gm.ten,
        'sale', (select n.ho_ten from public.nhan_vien n where n.id = g.phu_trach_id)) end,
      'khach', case when kh.id is not null then jsonb_build_object('ten', kh.ten, 'sdt', kh.sdt, 'dia_chi', kh.dia_chi) end)
      order by s.han_chot, coalesce(nullif(s.truong ->> v_gio::text, ''), to_char(s.han_gio, 'HH24:MI')) nulls last, s.so), '[]')
    from (select * from public.ban_ghi x where x.module_id = v_m and x.cong_ty_id = p_cong_ty and x.da_xoa_luc is null
            and x.han_chot between p_tu and p_den and public.co_quyen_ban_ghi(x.id, 'xem')
          order by x.han_chot limit 2000) s
    left join public.module_buoc mb on mb.id = s.buoc_id
    left join public.nhan_vien pt on pt.id = s.phu_trach_id
    left join lateral (select b.* from public.ban_ghi_lien_ket lk join public.ban_ghi b on b.id = lk.nguon_id
                       where lk.dich_id = s.id and b.da_xoa_luc is null order by lk.tao_luc limit 1) g on true
    left join public.module gm on gm.id = g.module_id
    left join lateral (select d.* from public.doi_tac d
                       where d.id = coalesce(s.doi_tac_id, case when g.id is not null and public.co_quyen_ban_ghi(g.id, 'xem') /* 604 */ and not public.an_khach_nguoi_doi_ct(g.id)  then g.doi_tac_id end)) kh on true);
end $$;
revoke execute on function public.lich_su_kien(uuid, date, date) from public, anon;
grant execute on function public.lich_su_kien(uuid, date, date) to authenticated;

-- chi_tiet_du_an (thân 285 + 604 chỉ chèn khối, đánh dấu /* 604 */ hoặc "-- 604"): tên khách của dự án không trả cho người đổi công ty chỉ còn xem deal nhờ lần mình đổi (an_khach_nguoi_doi_ct)
create or replace function public.chi_tiet_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare d public.ban_ghi; v_xem boolean := false; v_the uuid[]; v_duoc uuid[];
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  select b.* into d from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm' where b.id = p_deal and b.da_xoa_luc is null;
  if d.id is not null then
    v_xem := public.co_quyen_ban_ghi(p_deal, 'xem');
    with recursive c(id, sau, duong, tao_luc) as (
      select lk.dich_id, 1, array[p_deal, lk.dich_id], lk.tao_luc from public.ban_ghi_lien_ket lk
      where lk.nguon_id = p_deal and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
      union all
      select lk.dich_id, c.sau + 1, c.duong || lk.dich_id, lk.tao_luc from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
      where c.sau < 4 and lk.dich_id <> all (c.duong) and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem')))
    select array_agg(x.id order by x.sau, x.tao_luc) into v_the
    from (select distinct on (c.id) c.id, c.sau, c.tao_luc from c join public.ban_ghi b on b.id = c.id and b.da_xoa_luc is null order by c.id, c.sau) x;
  end if;
  v_the := coalesce(v_the, '{}');
  -- thẻ mình xem ĐỦ (không phải tóm tắt): mọi phần chi tiết bên dưới chỉ lấy từ các thẻ này
  select coalesce(array_agg(i), '{}') into v_duoc from unnest(v_the) i where public.co_quyen_ban_ghi(i, 'xem');
  if v_xem then v_duoc := p_deal || v_duoc; end if;
  if cardinality(v_duoc) = 0 then raise exception 'Không có quyền xem dự án này' using errcode = '42501'; end if;

  return (
    with the as (
      select u.id, u.tt, u.id = any (v_duoc) as xem, b.module_id, b.buoc_id, b.phu_trach_id, cur.pipeline_id, cur.nhom, cur.ma_chuan
      from unnest(p_deal || v_the) with ordinality u(id, tt)
      join public.ban_ghi b on b.id = u.id left join public.module_buoc cur on cur.id = b.buoc_id
    ), tt as (   -- tóm tắt + (thẻ xem được) các cột của pipeline thẻ đang đi, cùng nhóm, trừ huỷ — cho thanh bước
      select t.id, t.tt, public.tom_tat_the(t.id) || jsonb_build_object('buoc_ds', case when t.xem then
          (select coalesce(jsonb_agg(jsonb_build_object('ten', g.ten, 'loai', g.loai, 'dang', g.id = t.buoc_id) order by g.thu_tu), '[]')
           from public.module_buoc g where g.pipeline_id = t.pipeline_id and g.nhom is not distinct from t.nhom
             and (g.id = t.buoc_id or (g.dang_hoat_dong and g.loai <> 'huy'))) end) as j
      from the t)
    select jsonb_build_object(
      'deal', (select tt.j from tt where tt.tt = 1) || jsonb_build_object('xem', v_xem) || case when v_xem then jsonb_build_object(
          'khach', (select dt.ten from public.doi_tac dt where dt.id = d.doi_tac_id /* 604 */ and not public.an_khach_nguoi_doi_ct(d.id) ),
          'gio_lap', to_char(d.gio_lap, 'HH24:MI'), 'so_ngay_lap', d.so_ngay_lap,
          'ke_hoach', public.co_quyen_ban_ghi(p_deal, 'ban_giao')) else '{}'::jsonb end,
      'the', (select coalesce(jsonb_agg(tt.j order by tt.tt), '[]') from tt where tt.tt > 1),
      'viec', (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'ban_ghi_id', v.ban_ghi_id, 'tieu_de', v.tieu_de, 'nguoi_lam', nv.ho_ten,
            'han', v.han, 'han_gio', to_char(v.han_gio, 'HH24:MI'), 'xong', v.xong_luc is not null, 'xong_luc', v.xong_luc, 'uu_tien', v.uu_tien,
            'chan_chuyen', v.chan_chuyen,
            -- đang chặn chuyển cột: cùng điều kiện với viec_chan (240) ở cột thẻ đang đứng
            'dang_chan', coalesce(v.chan_chuyen and v.xong_luc is null and coalesce(v.ma_chuan, t.ma_chuan) = t.ma_chuan, false),
            'phat_sinh', v.ps_nguon is not null) order by t.tt, v.xong_luc is not null, v.han nulls last, v.tao_luc), '[]')
          from the t join public.ban_ghi_viec v on v.ban_ghi_id = t.id left join public.nhan_vien nv on nv.id = v.nguoi_lam_id
          where t.xem and public.viec_dung_bo(v.ban_ghi_id, v.ma_chuan, v.ps_nguon)),
      'tep', (select coalesce(jsonb_agg(x.j order by x.tao_luc desc), '[]') from (
          select f.tao_luc, jsonb_build_object('id', f.id, 'ban_ghi_id', f.ban_ghi_id, 'duong', f.duong, 'ten', f.ten, 'loai', f.loai, 'co', f.co,
                   'nhom', f.nhom, 'nguoi_tao', nv.ho_ten, 'tao_luc', f.tao_luc) j
          from the t join public.ban_ghi_tep f on f.ban_ghi_id = t.id left join public.nhan_vien nv on nv.id = f.tao_boi
          where t.xem order by f.tao_luc desc limit 500) x),
      -- phát sinh: việc phát sinh (245) + sổ phát sinh của thẻ (130); số tiền KHÔNG trả, chỉ cờ co_phi
      'phat_sinh', (select coalesce(jsonb_agg(x.j order by x.xong, x.han nulls last, x.tao_luc), '[]') from (
          select v.xong_luc is not null as xong, v.han, v.tao_luc, jsonb_build_object('kieu', 'viec', 'id', v.id, 'ban_ghi_id', v.ban_ghi_id,
                   'tieu_de', v.tieu_de, 'loai', l.ten, 'co_phi', coalesce(l.co_phi, false), 'nguon', v.ps_nguon, 'khoi', v.ps_khoi,
                   'nguoi', nv.ho_ten, 'han', v.han, 'xong', v.xong_luc is not null) j
          from the t join public.ban_ghi_viec v on v.ban_ghi_id = t.id and v.ps_nguon is not null
          left join public.module_phat_sinh_loai l on l.id = v.ps_loai_id left join public.nhan_vien nv on nv.id = v.nguoi_lam_id
          where t.xem
          union all
          select true, p.ngay, p.tao_luc, jsonb_build_object('kieu', 'so', 'id', p.id, 'ban_ghi_id', p.ban_ghi_id,
                   'tieu_de', p.loai_ten, 'loai', p.loai_ten, 'co_phi', p.co_phi, 'ghi_chu', p.ghi_chu, 'nguoi', nv.ho_ten, 'han', p.ngay)
          from the t join public.ban_ghi_phat_sinh p on p.ban_ghi_id = t.id left join public.nhan_vien nv on nv.id = p.nguoi_tao
          where t.xem) x),
      'thanh_vien', (select coalesce(jsonb_agg(x.j order by x.tt, x.vt, x.ho_ten), '[]') from (
          select t.tt, 0 as vt, nv.ho_ten, jsonb_build_object('ban_ghi_id', t.id, 'id', nv.id, 'ho_ten', nv.ho_ten, 'vai', 'phu_trach') j
          from the t join public.nhan_vien nv on nv.id = t.phu_trach_id where t.xem
          union all
          select t.tt, 1, nv.ho_ten, jsonb_build_object('ban_ghi_id', t.id, 'id', nv.id, 'ho_ten', nv.ho_ten, 'vai', n.vai)
          from the t join public.ban_ghi_nguoi n on n.ban_ghi_id = t.id join public.nhan_vien nv on nv.id = n.nhan_vien_id where t.xem) x),
      -- nhật ký: như phần lịch sử của chi_tiet_ban_ghi (không gồm bình luận, không gồm dòng giá trị tiền), mới nhất trước
      'lich_su', (select coalesce(jsonb_agg(x.j order by x.luc desc), '[]') from (
          select k.luc, jsonb_build_object('ban_ghi_id', k.ban_ghi_id, 'loai', case
                     when k.hanh_dong = 'INSERT' and k.bang = 'ban_ghi' then 'tao'
                     when k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id') then 'buoc'
                     when k.bang = 'ban_ghi_nguoi' then 'nguoi' else 'sua' end,
                   'luc', k.luc, 'nguoi', nv.ho_ten, 'ly_do', k.ly_do,
                   'tu_buoc', (select ten from public.module_buoc where id = (k.truoc ->> 'buoc_id')::uuid),
                   'den_buoc', (select ten from public.module_buoc where id = (k.sau ->> 'buoc_id')::uuid),
                   'han_cu', case when (k.truoc ->> 'han_chot') is distinct from (k.sau ->> 'han_chot') then k.truoc -> 'han_chot' end,
                   'han_moi', case when (k.truoc ->> 'han_chot') is distinct from (k.sau ->> 'han_chot') then k.sau -> 'han_chot' end,
                   'phu_trach_moi', case when k.bang = 'ban_ghi' and (k.truoc ->> 'phu_trach_id') is distinct from (k.sau ->> 'phu_trach_id')
                     then (select ho_ten from public.nhan_vien where id = (k.sau ->> 'phu_trach_id')::uuid) end) j
          from public.nhat_ky k left join public.nhan_vien nv on nv.auth_user_id = k.nguoi
          where k.ban_ghi_id = any (v_duoc::text[]) and k.bang in ('ban_ghi', 'ban_ghi_nguoi') and k.hanh_dong <> 'XEM'
            and not (k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE'
                     and (k.sau - 'luong_phien_ban_id' - 'luong_nut' - 'cap_nhat_luc') = (k.truoc - 'luong_phien_ban_id' - 'luong_nut' - 'cap_nhat_luc'))
          order by k.luc desc limit 200) x)));
end $$;
revoke execute on function public.chi_tiet_du_an(uuid) from public, anon;
grant execute on function public.chi_tiet_du_an(uuid) to authenticated;

-- ds_du_an (thân 287 + 604 chỉ chèn khối, đánh dấu /* 604 */ hoặc "-- 604"): danh sách dự án không trả tên khách của deal người gọi chỉ còn xem nhờ lần mình đổi công ty (an_khach_nguoi_doi_ct)
create or replace function public.ds_du_an(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  v_nguy_co int := (public.nguong_du_an(p_cong_ty) ->> 'nguy_co')::int;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(x.j order by x.dang_chay desc, x.tre desc, x.ngay_lap nulls last, x.so desc), '[]') from (
    select d.so, d.ngay_lap, (t.dang_chay or d.ket_thuc_luc is null) as dang_chay, (t.tre or d.qua_han) as tre,
      public.tom_tat_the(d.id) || jsonb_build_object('khach', dt.ten, 'ngay_lap', d.ngay_lap, 'dang_chay', t.dang_chay or d.ket_thuc_luc is null,
        'tre', t.tre or d.qua_han, 'the', t.the, 'phat_sinh_mo', t.ps + (select count(*) from public.ban_ghi_viec v where v.ban_ghi_id = d.id and v.ps_nguon is not null and v.xong_luc is null),
        'tien_do', jsonb_build_object('xong', t.v_xong + dv.xong, 'tong', t.v_tong + dv.tong), 'chang', k.chang, 'han_dang_chay', k.han,
        'du_bao', case when k.chang = 'xong' then null when k.han is null then 'chua_han' when k.han < v_nay then 'tre'
                       when k.han - v_nay <= v_nguy_co then 'nguy_co' else 'dung' end,
        'so_ngay', case when k.chang <> 'xong' then abs(k.han - v_nay) end,
        -- 287: hành trình 7 chặng
        'chang7', c7.chang7, 'xuong', t.xuong, 'doi_lap', t.doi_lap,
        'cho_tu_luc', case c7.chang7 when 'cho_ban_giao' then coalesce(d.ket_thuc_luc, d.chuyen_khach_luc, d.cap_nhat_luc)   -- shortcut: chưa có sổ ghi lúc chốt, deal chưa đóng lấy lúc sửa gần nhất
                        when 'cho_xuong_nhan' then t.sx_tao when 'san_xuat' then t.sx_nhan when 'cho_giao' then coalesce(t.sx_xong, t.ld_tao)
                        when 'giao_lap' then greatest(t.ld_nhan, t.sx_xong) when 'cho_thu_tien' then t.ld_xong
                        else greatest(t.ld_xong, t.sx_xong, d.ket_thuc_luc) end) as j   -- xong: xong từ lúc nào (để đếm "xong tháng này")
    from (select b.*, b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date as qua_han
          from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
          left join public.module_buoc g on g.id = b.buoc_id
          where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and coalesce(g.loai, '') <> 'huy'
            and (exists (select 1 from public.ban_ghi_lien_ket lk where lk.nguon_id = b.id) or public.da_chot_de_ban_giao(b.id))
            and public.co_quyen_ban_ghi(b.id, 'xem')
          order by b.cap_nhat_luc desc limit 300) d
    left join public.doi_tac dt on dt.id = d.doi_tac_id /* 604 */ and not public.an_khach_nguoi_doi_ct(d.id) 
    cross join lateral (
      with recursive c(id, sau, duong, tao_luc) as (
        select lk.dich_id, 1, array[d.id, lk.dich_id], lk.tao_luc from public.ban_ghi_lien_ket lk
        where lk.nguon_id = d.id and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
        union all
        select lk.dich_id, c.sau + 1, c.duong || lk.dich_id, lk.tao_luc from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
        where c.sau < 4 and lk.dich_id <> all (c.duong) and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
      ), the as (select distinct on (id) id, sau, tao_luc from c order by id, sau)
      select coalesce(jsonb_agg(public.tom_tat_the(b.id) || jsonb_build_object('ngay_giao', b.ngay_giao, 'ngay_lap', b.ngay_lap,
               'da_tiep_nhan', b.tiep_nhan_luc is not null, 'sau', the.sau) order by the.sau, the.tao_luc), '[]') as the,
             coalesce(bool_or(b.ket_thuc_luc is null), false) as dang_chay,
             coalesce(bool_or(b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date), false) as tre,
             coalesce(sum((select count(*) from public.ban_ghi_viec v where v.ban_ghi_id = b.id and v.ps_nguon is not null and v.xong_luc is null
                           and public.co_quyen_ban_ghi(b.id, 'xem'))), 0)::int as ps,
             -- 284: việc chỉ đếm trên thẻ mình xem được; chặng và hạn theo thẻ Sản xuất / Lắp đặt trong chuỗi
             coalesce(sum(vc.xong), 0)::int as v_xong, coalesce(sum(vc.tong), 0)::int as v_tong,
             coalesce(bool_or(mm.ma = 'san_xuat'), false) as co_sx, coalesce(bool_or(mm.ma = 'ldvc'), false) as co_ld,
             coalesce(bool_or(mm.ma = 'san_xuat' and b.ket_thuc_luc is null), false) as sx_mo,
             coalesce(bool_or(mm.ma = 'ldvc' and b.ket_thuc_luc is null), false) as ld_mo,
             min(coalesce(b.ngay_xong_kh, coalesce(b.ngay_lap, d.ngay_lap) - 2)) filter (where mm.ma = 'san_xuat' and b.ket_thuc_luc is null) as han_sx,
             min(coalesce(b.ngay_lap, d.ngay_lap)) filter (where mm.ma = 'ldvc' and b.ket_thuc_luc is null) as han_ld,
             -- 287: mốc của 7 chặng
             coalesce(bool_or(mm.ma = 'san_xuat' and b.tiep_nhan_luc is not null), false) as sx_da_nhan,
             coalesce(bool_or(mm.ma = 'ldvc' and b.ket_thuc_luc is null and b.tiep_nhan_luc is not null and b.ngay_giao is not null), false) as ld_san,
             (array_agg(cc.ten order by the.sau, the.tao_luc) filter (where mm.ma = 'san_xuat'))[1] as xuong,
             (array_agg(cc.ten order by the.sau, the.tao_luc) filter (where mm.ma = 'ldvc'))[1] as doi_lap,
             min(b.tao_luc) filter (where mm.ma = 'san_xuat' and b.ket_thuc_luc is null) as sx_tao,
             min(b.tiep_nhan_luc) filter (where mm.ma = 'san_xuat') as sx_nhan,
             max(b.ket_thuc_luc) filter (where mm.ma = 'san_xuat') as sx_xong,
             min(b.tao_luc) filter (where mm.ma = 'ldvc' and b.ket_thuc_luc is null) as ld_tao,
             min(b.tiep_nhan_luc) filter (where mm.ma = 'ldvc' and b.ket_thuc_luc is null) as ld_nhan,
             max(b.ket_thuc_luc) filter (where mm.ma = 'ldvc') as ld_xong
      from the join public.ban_ghi b on b.id = the.id and b.da_xoa_luc is null
      join public.module mm on mm.id = b.module_id
      join public.cong_ty cc on cc.id = b.cong_ty_id
      left join lateral (select count(*) filter (where v.xong_luc is not null) as xong, count(*) as tong from public.ban_ghi_viec v
                         where v.ban_ghi_id = b.id and public.viec_dung_bo(v.ban_ghi_id, v.ma_chuan, v.ps_nguon)) vc on public.co_quyen_ban_ghi(b.id, 'xem')) t
    cross join lateral (select count(*) filter (where v.xong_luc is not null) as xong, count(*) as tong from public.ban_ghi_viec v
                        where v.ban_ghi_id = d.id and public.viec_dung_bo(v.ban_ghi_id, v.ma_chuan, v.ps_nguon)) dv
    cross join lateral (select case when t.ld_mo then 'ldvc' when t.sx_mo then 'san_xuat' when t.co_ld then 'xong'
                                    when not (t.dang_chay or d.ket_thuc_luc is null) then 'xong' when t.co_sx then 'ldvc' else 'crm' end as chang) c0
    cross join lateral (select c0.chang, case c0.chang when 'san_xuat' then t.han_sx when 'ldvc' then coalesce(t.han_ld, d.ngay_lap) end as han) k
    -- còn phải thu: hoá đơn chưa huỷ của deal trừ khoản đã thu (cùng cách tính tien_du_an 286) — chỉ ra cờ, và chỉ cho người xem được tiền của deal
    cross join lateral (select case
        when t.sx_mo then case when t.sx_da_nhan then 'san_xuat' else 'cho_xuong_nhan' end
        when t.ld_mo then case when t.ld_san then 'giao_lap' else 'cho_giao' end
        when t.co_ld then case when public.co_quyen_ban_ghi(d.id, 'xem_nhay_cam') and coalesce((
            select sum(ct.tong_tien) - coalesce(sum((select sum(kt.so_tien) from public.khoan_thu kt where kt.chung_tu_id = ct.id)), 0)
            from public.chung_tu ct where ct.ban_ghi_id = d.id and ct.loai = 'hoa_don' and ct.trang_thai <> 'huy'), 0) > 0 then 'cho_thu_tien' else 'xong' end
        when t.co_sx then 'cho_giao'
        when d.ket_thuc_luc is null or public.da_chot_de_ban_giao(d.id) then 'cho_ban_giao' else 'xong' end as chang7) c7) x);
end $$;
revoke execute on function public.ds_du_an(uuid) from public, anon;
grant execute on function public.ds_du_an(uuid) to authenticated;

-- tao_the_ldvc (thân 573 + 604 chỉ chèn khối, đánh dấu "-- 604"): sửa CHẶN Codex vòng 2 PR-2 cũ — lệnh lắp công ty cũ lập từ thẻ Sản xuất cũ sau lần
--   đổi deal không chép tên / địa chỉ hồ sơ khách của công ty nhận vào mô tả (dl.doi_tac_id chỉ dùng cho mô tả; phần sau hàm không đọc)
CREATE OR REPLACE FUNCTION public.tao_the_ldvc(p_sx uuid, p_cong_ty uuid DEFAULT NULL::uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.ban_ghi; dl public.ban_ghi; v_ld uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_giao date;
        v_so_ngay int; v_nguoi uuid[]; n uuid; v_deal uuid; v_ghi_chu text; v_tu_deal boolean; v_gio time;
        v_lap date; v_gio_lap time; v_so_ngay_lap int;   -- 530
        v_chon uuid;   -- 573
begin
  select * into s from public.ban_ghi where id = p_sx for update;
  -- 271: ke_hoach_ldvc đã kiểm quyền sửa deal rồi đặt cờ phiên = id thẻ Sản xuất (không gọi được qua API: chỉ hàm public lộ ra)
  -- coalesce: cờ chưa đặt thì current_setting trả null — so sánh null làm lệnh kiểm quyền dưới bị bỏ qua
  v_tu_deal := found and coalesce(current_setting('app.ldvc_tu_deal', true) = p_sx::text, false);
  if not found or not (v_tu_deal or (public.co_quyen_ban_ghi(p_sx, 'sua') and not public.toi_la_thanh_vien_cheo(p_sx))) then raise exception 'Cần quyền sửa thẻ Sản xuất để bàn giao Lắp đặt' using errcode = '42501'; end if;
  if (select ma from public.module where id = s.module_id) <> 'san_xuat' then raise exception 'Chỉ bàn giao Lắp đặt từ thẻ Sản xuất'; end if;
  if exists (select 1 from public.module_buoc where id = s.buoc_id and loai = 'huy') then raise exception 'Thẻ Sản xuất đã huỷ'; end if;
  if public.the_ldvc_cua(p_sx) is not null then raise exception 'Thẻ Sản xuất này đã bàn giao Lắp đặt'; end if;
  if p_du_lieu is null or jsonb_typeof(p_du_lieu) <> 'object' then raise exception 'Dữ liệu bàn giao không hợp lệ'; end if;
  v_ct := coalesce(p_cong_ty, s.cong_ty_id);
  select m.id into v_ld from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = s.he_sinh_thai_id
  where m.he_sinh_thai_id = s.he_sinh_thai_id and m.ma = 'ldvc' and m.dang_hoat_dong;
  if v_ld is null then raise exception 'Công ty này chưa dùng module Lắp đặt – Vận chuyển'; end if;
  begin v_giao := nullif(p_du_lieu ->> 'ngay_giao', '')::date; exception when others then raise exception 'Ngày giao không hợp lệ'; end;
  if v_giao is null then raise exception 'Chọn ngày giao hàng'; end if;
  v_ghi_chu := nullif(left(trim(coalesce(p_du_lieu ->> 'ghi_chu', '')), 1000), '');
  begin v_gio := nullif(p_du_lieu ->> 'gio_giao', '')::time; exception when others then raise exception 'Giờ lấy hàng không hợp lệ'; end;   -- 298
  v_deal := public.the_deal_goc(p_sx);
  select * into dl from public.ban_ghi where id = v_deal;
  -- 604 (PR-4): deal gốc đã đổi công ty, lệnh này không phải bàn giao của công ty nhận (lenh_lap_moi_an_khach) → không chép hồ sơ khách vào mô tả
  if dl.id is not null and public.lenh_lap_moi_an_khach(p_sx, coalesce(public.toi(), s.nguoi_tao)) then dl.doi_tac_id := null; end if;
  -- 279: lấy hàng không ở quá khứ, không sau ngày lắp
  if v_giao < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lấy hàng % đã qua — chọn ngày từ hôm nay', to_char(v_giao, 'DD/MM/YYYY'); end if;
  -- 530: đơn làm lại có ngày lắp riêng (520) → lịch lắp của chính thẻ đó; còn lại theo deal như 526
  if s.lap_rieng then
    v_lap := s.ngay_lap; v_gio_lap := s.gio_lap; v_so_ngay_lap := s.so_ngay_lap;
  else
    v_lap := coalesce(dl.ngay_lap, s.ngay_lap); v_gio_lap := coalesce(dl.gio_lap, s.gio_lap); v_so_ngay_lap := coalesce(dl.so_ngay_lap, s.so_ngay_lap);
  end if;
  if v_giao > v_lap then
    raise exception 'Ngày lấy hàng % sau ngày lắp % — chọn ngày từ ngày lắp trở về trước', to_char(v_giao, 'DD/MM/YYYY'), to_char(v_lap, 'DD/MM/YYYY');
  end if;

  v_buoc := public.buoc_bat_dau(v_ld, v_ct, null);
  if v_buoc is null then raise exception 'Module Lắp đặt chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
  -- 573 (vòng 12 L1): người lắp chọn ở hộp bàn giao đứng đầu (phụ trách); người mặc định của cột vẫn vào thẻ làm Tham gia
  begin v_chon := nullif(p_du_lieu ->> 'phu_trach_id', '')::uuid; exception when others then raise exception 'Người lắp không hợp lệ'; end;
  if v_chon is not null then
    if not public.la_nguoi_lap(v_ct, v_chon) then raise exception 'Người lắp không thuộc đơn vị lắp đặt này hoặc chưa có quyền xem Lắp đặt'; end if;
    v_nguoi := array[v_chon] || array_remove(coalesce(v_nguoi, '{}'), v_chon);
  end if;
  v_pt := v_nguoi[1];
  if v_pt is not null then
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
  end if;
  select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
  perform pg_advisory_xact_lock(hashtext(v_ct::text || v_ld::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, ngay_giao, gio_lap, so_ngay_lap, gio_giao)
  values (s.he_sinh_thai_id, v_ct, v_ld, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_ld), 0) + 1,
          s.tieu_de,
          -- 298 (docs/13 TT6 luật 6): đội lắp chỉ thấy tên viết tắt + địa chỉ lắp; SĐT xem qua xem_sdt_lenh_lap (có nhật ký); không chép mô tả deal
          -- 497: địa chỉ lắp riêng của deal, trống thì địa chỉ khách
          nullif(concat_ws(E'\n\n',
            case when dl.id is not null then (select nullif(concat_ws(' — ', 'Khách: ' || public.ten_viet_tat(d.ten),
                                                     'Địa chỉ lắp: ' || coalesce(nullif(dl.dia_chi_lap, ''), nullif(d.dia_chi, ''))), '')
                                                 from public.doi_tac d where d.id = dl.doi_tac_id)
                 else s.mo_ta end,
            'Ghi chú VC: ' || v_ghi_chu), ''),
          v_pt, tv.phong_ban_id, tv.khu_vuc_id, coalesce(s.ngay_lap - v_so_ngay, v_giao), s.uu_tien, coalesce(public.toi(), s.nguoi_tao),
          null, v_lap, v_giao, v_gio_lap, v_so_ngay_lap, v_gio)   -- 530   -- 298: không gắn khách (RLS doi_tac mở theo thẻ gắn khách)
  returning id into v_id;
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
  on conflict do nothing;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_sx, v_id, 'tay:ldvc', null, 'tom_tat');
  -- 279: người lắp (phụ trách + người mặc định) vào thành viên deal nếu thuộc công ty của deal (như QLCV1 thêm người VC vào deal)
  if dl.id is not null then
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai, do_lap_dat)   -- 526: đánh dấu dòng do giao đội lắp thêm
    select distinct dl.id, x, 'tham_gia', v_id from unnest(coalesce(v_nguoi, '{}') || v_pt) x
    where x is not null and x is distinct from dl.phu_trach_id and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x and t.cong_ty_id = dl.cong_ty_id
      and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
    on conflict do nothing;
  end if;
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.ban_ghi_dong d where d.ban_ghi_id = p_sx;
  foreach n in array coalesce(v_nguoi, '{}') loop
    perform public.gui_thong_bao(s.he_sinh_thai_id, n,
      case when v_tu_deal
        then 'Kế hoạch lắp đặt ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
             || ' — xưởng đang sản xuất, dự kiến lấy hàng ngày ' || to_char(v_giao, 'DD/MM/YYYY') || '. Bấm "Tiếp nhận" khi nhận lệnh.'
        else 'Lệnh lắp đặt mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
             || ' — giao ngày ' || to_char(v_giao, 'DD/MM/YYYY') || '. Bấm "Tiếp nhận" khi nhận lệnh.' end, v_id);
  end loop;
  -- tạo từ kế hoạch deal: người lập là Sale của deal — không tự báo cho mình
  if dl.id is not null and not v_tu_deal then
    perform public.gui_thong_bao(dl.he_sinh_thai_id, dl.phu_trach_id, public.nhan_ban_ghi(dl) || ' đã bàn giao lắp đặt cho '
      || (select ten from public.cong_ty where id = v_ct) || ', giao ngày ' || to_char(v_giao, 'DD/MM/YYYY'), dl.id);
  end if;
  if nullif(p_du_lieu ->> 'buoc_id', '') is not null then perform public.chuyen_buoc(p_sx, (p_du_lieu ->> 'buoc_id')::uuid, null); end if;
  if dl.id is not null then perform public.dong_bo_lich_hen_ke_hoach(dl.id); end if;   -- 279
  return v_id;
end $function$;
revoke execute on function public.tao_the_ldvc(uuid, uuid, jsonb) from public, anon;
grant execute on function public.tao_the_ldvc(uuid, uuid, jsonb) to authenticated;

-- tao_sx_con (thân 520 + 604 chỉ chèn khối, đánh dấu "-- 604"): soát vòng 1 PR-4 — đặt xưởng khác ở công ty thứ ba từ thẻ Sản xuất không phải bàn
--   giao của công ty đang giữ deal (deal đã đổi công ty) không chép tên / địa chỉ hồ sơ khách của công ty nhận vào mô tả
CREATE OR REPLACE FUNCTION public.tao_sx_con(p_sx uuid, p_kieu text, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.ban_ghi; dl public.ban_ghi; v_sx uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_ten text; v_ghi text;
        v_dong uuid[]; v_nguoi uuid[]; n uuid; v_so_ngay int; d jsonb := coalesce(p_du_lieu, '{}'); v_lap date;
        v_lap_rieng date; v_han date; v jsonb; v_i int := 0; v_tt int;
begin
  select * into s from public.ban_ghi where id = p_sx;
  -- 296: từ deal — quyền bàn giao của deal, chỉ đơn phát sinh, trên thẻ Sản xuất của deal
  if found and (select ma from public.module where id = s.module_id) = 'crm' then
    if not public.co_quyen_ban_ghi(p_sx, 'ban_giao') then raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501'; end if;
    if p_kieu is distinct from 'phat_sinh' then raise exception 'Từ deal chỉ tạo được đơn phát sinh — đặt xưởng khác do xưởng làm'; end if;
    p_sx := public.the_sx_cua_deal(p_sx);
    if p_sx is null then raise exception 'Deal chưa bàn giao Sản xuất'; end if;
    select * into s from public.ban_ghi where id = p_sx for update;
  else
    perform 1 from public.ban_ghi where id = p_sx for update;
    if not found or not public.co_quyen_ban_ghi(p_sx, 'dat_xuong') then raise exception 'Cần quyền "Đơn phát sinh / Đặt xưởng khác" của thẻ Sản xuất' using errcode = '42501'; end if;
  end if;
  if (select ma from public.module where id = s.module_id) <> 'san_xuat' then raise exception 'Chỉ tạo đơn phát sinh / đặt xưởng khác từ thẻ Sản xuất'; end if;
  if exists (select 1 from public.module_buoc where id = s.buoc_id and loai = 'huy') then raise exception 'Thẻ Sản xuất đã huỷ'; end if;
  if p_kieu is null or p_kieu not in ('phat_sinh', 'xuong_khac') then raise exception 'Kiểu không hợp lệ'; end if;
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  v_ten := nullif(trim(coalesce(d ->> 'tieu_de', '')), '');
  v_ghi := nullif(left(trim(coalesce(d ->> 'ghi_chu', '')), 1000), '');
  if p_kieu = 'phat_sinh' then
    v_ct := s.cong_ty_id; v_ten := coalesce(v_ten, 'Phát sinh — ' || s.tieu_de);
  else
    v_ct := nullif(d ->> 'cong_ty_id', '')::uuid; v_ten := coalesce(v_ten, s.tieu_de);
    if v_ct is null or v_ct = s.cong_ty_id then raise exception 'Chọn xưởng khác với xưởng đang làm'; end if;
  end if;
  -- 491: cả đơn phát sinh / làm lại chọn hạng mục của thẻ gốc (dong_ids) và thêm dòng mới (dong); ngày lắp + hạn riêng
  if jsonb_typeof(coalesce(d -> 'dong_ids', '[]')) <> 'array' or jsonb_typeof(coalesce(d -> 'dong', '[]')) <> 'array' then raise exception 'Hạng mục không hợp lệ'; end if;
  if jsonb_array_length(coalesce(d -> 'dong', '[]')) > 50 then raise exception 'Tối đa 50 dòng hạng mục mới'; end if;
  begin
    select array_agg(x::uuid) into v_dong from jsonb_array_elements_text(coalesce(d -> 'dong_ids', '[]')) x;
    v_lap_rieng := nullif(d ->> 'ngay_lap', '')::date;
    v_han := nullif(d ->> 'han_chot', '')::date;
  exception when invalid_text_representation or invalid_datetime_format or datetime_field_overflow then
    raise exception 'Hạng mục, ngày lắp hoặc hạn không hợp lệ';
  end;
  if exists (select 1 from unnest(v_dong) x where not exists (select 1 from public.ban_ghi_dong g where g.id = x and g.ban_ghi_id = p_sx)) then
    raise exception 'Hạng mục không thuộc thẻ Sản xuất này';
  end if;
  if v_lap_rieng < (now() at time zone 'Asia/Ho_Chi_Minh')::date or v_han < (now() at time zone 'Asia/Ho_Chi_Minh')::date then
    raise exception 'Ngày lắp / hạn đã qua — chọn từ hôm nay';
  end if;
  if length(v_ten) > 300 then raise exception 'Tên tối đa 300 ký tự'; end if;
  select m.id into v_sx from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = s.he_sinh_thai_id
  where m.he_sinh_thai_id = s.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong;
  if v_sx is null then raise exception 'Công ty này chưa dùng module Sản xuất'; end if;
  select * into dl from public.ban_ghi where id = public.the_deal_goc(p_sx);
  -- 604 (soát vòng 1 PR-4): đặt xưởng khác ở công ty thứ ba, deal gốc đã đổi công ty và đơn này không phải bàn giao của công ty nhận
  --      (lenh_lap_moi_an_khach) → không chép tên / địa chỉ hồ sơ khách của công ty nhận vào mô tả (dl.doi_tac_id chỉ dùng cho mô tả ở nhánh này)
  if p_kieu = 'xuong_khac' and dl.id is not null and v_ct is distinct from dl.cong_ty_id and public.lenh_lap_moi_an_khach(p_sx, coalesce(public.toi(), s.nguoi_tao)) then dl.doi_tac_id := null; end if;
  -- 296: ngày lắp theo deal; 491: đơn làm lại có ngày lắp lần 2 riêng; 520: đơn con của thẻ có ngày riêng lấy ngày của thẻ đó
  v_lap := coalesce(v_lap_rieng, case when s.lap_rieng then s.ngay_lap end, dl.ngay_lap, s.ngay_lap);
  if v_han > v_lap then raise exception 'Hạn xưởng xong phải trước hoặc bằng ngày lắp'; end if;

  v_buoc := public.buoc_bat_dau(v_sx, v_ct, null);
  if v_buoc is null then raise exception 'Module Sản xuất chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
  v_pt := case when p_kieu = 'phat_sinh' then coalesce(s.phu_trach_id, v_nguoi[1]) else v_nguoi[1] end;
  if v_pt is not null then
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
  end if;
  select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
  perform pg_advisory_xact_lock(hashtext(v_ct::text || v_sx::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, truong, lap_rieng)
  values (s.he_sinh_thai_id, v_ct, v_sx, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_sx), 0) + 1,
          v_ten,
          nullif(concat_ws(E'\n\n',
            case when p_kieu = 'phat_sinh' or dl.id is null then s.mo_ta
                 when v_ct = dl.cong_ty_id then dl.mo_ta
                 else (select nullif(concat_ws(' — ', 'Khách: ' || dt.ten, 'Địa chỉ lắp: ' || nullif(dt.dia_chi, '')), '') from public.doi_tac dt where dt.id = dl.doi_tac_id) end,
            'Ghi chú: ' || v_ghi), ''),
          -- 491: hạn = hạn nhập, hoặc theo cột đầu, hoặc ngày hoàn thiện (lắp − 2, lùi ngày nghỉ — như 466); trước: không hạn
          v_pt, tv.phong_ban_id, tv.khu_vuc_id, coalesce(v_han, v_lap - v_so_ngay, public.lui_ve_ngay_lam(v_ct, v_lap - 2)), s.uu_tien, coalesce(public.toi(), s.nguoi_tao),
          case when p_kieu = 'phat_sinh' then s.doi_tac_id when dl.id is not null and v_ct = dl.cong_ty_id then dl.doi_tac_id end,
          v_lap, s.truong, case when v_lap_rieng is not null or s.lap_rieng then true end)   -- 520
  returning id into v_id;
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
  on conflict do nothing;
  -- khoá chính liên kết là (nguồn, canh_id): mỗi đơn con một canh riêng để một đơn có nhiều phát sinh / nhiều xưởng khác
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_sx, v_id, 'tay:' || p_kieu || ':' || v_id, null, 'tom_tat');
  update public.ban_ghi set ngay_xong_kh = coalesce(v_han, public.lui_ve_ngay_lam(v_ct, v_lap - 2)) where id = v_id and v_lap is not null;   -- 491
  -- hạng mục (giá 0): đặt xưởng khác không chọn = cả thẻ gốc (như trước); đơn phát sinh / làm lại: dòng đã chọn (491)
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, mau_vat_lieu)
  select v_id, x.thu_tu, x.hang_hoa_id, x.ten, x.don_vi, x.so_luong, 0, 0, 0, x.mo_ta, x.nhom, x.quy_cach, x.he_so, x.tang, x.mau_vat_lieu
  from public.ban_ghi_dong x where x.ban_ghi_id = p_sx
    and case when p_kieu = 'xuong_khac' then v_dong is null or x.id = any (v_dong) else x.id = any (coalesce(v_dong, '{}')) end;
  select coalesce(max(thu_tu), 0) into v_tt from public.ban_ghi_dong where ban_ghi_id = v_id;
  for v in select * from jsonb_array_elements(coalesce(d -> 'dong', '[]')) loop
    v_i := v_i + 1;
    begin
      insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, don_vi, so_luong, don_gia, quy_cach, mau_vat_lieu)
      values (v_id, v_tt + v_i, trim(v ->> 'ten'), coalesce(nullif(trim(v ->> 'don_vi'), ''), 'cái'), coalesce((v ->> 'so_luong')::numeric, 1), 0,
              nullif(trim(v ->> 'quy_cach'), ''), nullif(trim(v ->> 'mau_vat_lieu'), ''));
    exception when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range then
      raise exception 'Dòng mới %: cần tên (≤ 255 ký tự), số lượng > 0, đơn vị ≤ 30, quy cách ≤ 200, màu / mã vật liệu ≤ 100 ký tự', v_i;
    end;
  end loop;
  foreach n in array (coalesce(v_nguoi, '{}') || case when v_pt is not null and not v_pt = any (coalesce(v_nguoi, '{}')) then array[v_pt] else '{}'::uuid[] end) loop
    continue when n = public.toi();
    perform public.gui_thong_bao(s.he_sinh_thai_id, n, 'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
      || case when p_kieu = 'phat_sinh' then ' — đơn phát sinh của ' else ' — đặt từ xưởng ' || (select ten from public.cong_ty where id = s.cong_ty_id) || ', đơn ' end
      || public.nhan_ban_ghi(s) || '. Bấm "Tiếp nhận" khi nhận lệnh.', v_id);
  end loop;
  -- 491 (#6): thẻ mới chưa có phụ trách → báo quản lý Sản xuất của xưởng (466) để giao người
  if v_pt is null then
    foreach n in array array(select public.nguoi_quan_ly_module(v_ct, 'san_xuat')) loop
      continue when n is not distinct from public.toi();
      perform public.gui_thong_bao(s.he_sinh_thai_id, n, 'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
        || case when p_kieu = 'phat_sinh' then ' — đơn phát sinh của ' else ' — đặt từ xưởng ' || (select ten from public.cong_ty where id = s.cong_ty_id) || ', đơn ' end
        || public.nhan_ban_ghi(s) || ' chưa có người phụ trách. Giao người phụ trách để xưởng nhận lệnh.', v_id);
    end loop;
  end if;
  return v_id;
end $function$;
revoke execute on function public.tao_sx_con(uuid, text, jsonb) from public, anon;
grant execute on function public.tao_sx_con(uuid, text, jsonb) to authenticated;

-- doi_ban_giao_sx (thân 568 + 604 chỉ chèn khối, đánh dấu "-- 604"): soát vòng 1 PR-4 — đổi xưởng sang công ty thứ ba do người không phải của công ty
--   đang giữ deal, thẻ không phải bàn giao của công ty đó (deal đã đổi công ty) → không chép tên / địa chỉ hồ sơ khách, mô tả deal của công ty nhận
CREATE OR REPLACE FUNCTION public.doi_ban_giao_sx(p_deal uuid, p_cong_ty uuid, p_phan_loai text, p_ly_do text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare d public.ban_ghi; s public.ban_ghi; v_sx uuid; v_ly text := trim(coalesce(p_ly_do, '')); v_pl text := nullif(trim(p_phan_loai), '');
  v_ct uuid; v_f uuid; v_truong jsonb; v_buoc uuid; v_so_ngay int; v_pt uuid; v_pb uuid; v_nguoi uuid[]; v_cu uuid[]; v_ld uuid; v_fld uuid;
  v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_tin text; n uuid; v_yc int := 0;
  v_sale boolean; v_xuong boolean; v_giu_cot boolean;
begin
  select * into d from public.ban_ghi where id = p_deal for update;
  -- 567: Sale (quyền Bàn giao của deal) hoặc người quản lý thẻ Sản xuất của deal
  v_sx := case when d.id is not null then public.the_sx_cua_deal(p_deal) end;
  v_sale := d.id is not null and public.co_quyen_ban_ghi(p_deal, 'ban_giao');
  v_xuong := v_sx is not null and public.quan_ly_thanh_vien_the(v_sx);
  if not (v_sale or v_xuong) then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal, hoặc là phụ trách / quản lý thẻ Sản xuất' using errcode = '42501';
  end if;
  if v_sx is null then raise exception 'Deal chưa bàn giao Sản xuất'; end if;
  select * into s from public.ban_ghi where id = v_sx for update;
  if s.tiep_nhan_luc is not null and not v_xuong then
    raise exception 'Xưởng đã tiếp nhận lệnh — nhờ phụ trách / quản lý xưởng bấm "Đổi xưởng / loại" trên thẻ Sản xuất';
  end if;
  if s.ket_thuc_luc is not null then raise exception 'Thẻ Sản xuất đã kết thúc'; end if;
  -- 568: không chặn vì việc đã xong — việc xong luôn giữ lại (567), chỉ việc chưa xong bị bỏ
  if length(v_ly) < 3 then raise exception 'Ghi lý do đổi'; end if;
  v_ct := coalesce(p_cong_ty, s.cong_ty_id);
  if not exists (select 1 from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = s.module_id
                 where c.id = v_ct and c.he_sinh_thai_id = s.he_sinh_thai_id) then
    raise exception 'Công ty này chưa dùng module Sản xuất';
  end if;
  select id into v_f from public.module_truong where module_id = s.module_id and ten = 'Phân loại' order by thu_tu limit 1;
  if v_pl is not null and not exists (select 1 from public.module_truong where id = v_f and lua_chon ? v_pl) then
    raise exception 'Phân loại không có trong trường "Phân loại"';
  end if;
  v_truong := coalesce(s.truong, '{}') || case when v_pl is not null then jsonb_build_object(v_f::text, v_pl) else '{}' end;
  if v_ct = s.cong_ty_id and v_truong = coalesce(s.truong, '{}') then raise exception 'Chưa đổi xưởng hay phân loại'; end if;
  -- 522: xưởng cũ đã đặt / nhận / đưa vào đơn mua vật tư của thẻ → không tự chuyển (hàng, kho, đơn mua thuộc xưởng cũ)
  if v_ct <> s.cong_ty_id and exists (select 1 from public.yeu_cau_vat_tu y where y.ban_ghi_id = v_sx
       and (y.trang_thai in ('da_dat', 'da_ve') or exists (select 1 from public.don_mua_dong l join public.don_mua m on m.id = l.don_mua_id
                                                           where l.yeu_cau_id = y.id and m.trang_thai <> 'huy'))) then
    raise exception 'Xưởng cũ đã đặt mua / nhận vật tư cho thẻ này — nhờ xưởng cũ huỷ đơn mua (hoặc bỏ dòng khỏi đơn nháp) trước khi đổi xưởng';
  end if;
  -- 567: đã tiếp nhận, chỉ đổi loại → giữ cột (cùng mã ở pipeline loại mới) và hạn
  v_giu_cot := s.tiep_nhan_luc is not null and v_ct = s.cong_ty_id;

  -- cột bắt đầu ở chỗ mới (công ty + loại, 292) và người mặc định của cột đó
  select id, so_ngay_truoc_lap into v_buoc, v_so_ngay from public.module_buoc
  where pipeline_id = public.pipeline_cua_loai(s.module_id, v_ct, null, public.phan_loai_cua(s.module_id, v_truong))
    and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
  if v_buoc is null then raise exception 'Pipeline Sản xuất của công ty này chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = v_ct and t.tu_ngay <= v_hom and (t.den_ngay is null or t.den_ngay >= v_hom));
  v_pt := case when v_ct = s.cong_ty_id then s.phu_trach_id else v_nguoi[1] end;
  select phong_ban_id into v_pb from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
    and tu_ngay <= v_hom and (den_ngay is null or den_ngay >= v_hom) order by tu_ngay desc limit 1;
  v_cu := array(select distinct x from unnest(array[s.phu_trach_id] || array(select nhan_vien_id from public.ban_ghi_nguoi where ban_ghi_id = v_sx)) x
                where x is not null);

  perform set_config('app.ly_do', left('Đổi bàn giao Sản xuất: ' || v_ly, 200), true);
  -- 567: cờ cho trigger chan_doi_cong_ty_the_sx — chỉ hàm này đổi công ty thẻ Sản xuất của deal
  perform set_config('app.doi_ban_giao_sx', v_sx::text, true);
  -- 604 (soát vòng 1 PR-4): đổi xưởng sang công ty thứ ba, deal đã đổi công ty và người đổi không phải người công ty nhận, thẻ không phải bàn
  --      giao của công ty nhận (lenh_lap_moi_an_khach) → không chép tên / địa chỉ hồ sơ khách và mô tả deal của công ty nhận (d.doi_tac_id, d.mo_ta
  --      chỉ dùng cho mô tả ở nhánh này)
  if v_ct <> s.cong_ty_id and v_ct is distinct from d.cong_ty_id and public.lenh_lap_moi_an_khach(v_sx, coalesce(public.toi(), s.nguoi_tao))
    then d.doi_tac_id := null; d.mo_ta := null; end if;
  -- việc chưa xong + bộ đã gắn bỏ trước khi cập nhật; sau cập nhật sinh bộ tự động theo chỗ + loại mới (291). 567: việc đã xong giữ
  delete from public.ban_ghi_viec where ban_ghi_id = v_sx and xong_luc is null;
  delete from public.ban_ghi_viec_bo where ban_ghi_id = v_sx;
  if v_ct <> s.cong_ty_id then
    delete from public.ban_ghi_nguoi where ban_ghi_id = v_sx;
    perform pg_advisory_xact_lock(hashtext(v_ct::text || s.module_id::text));
  end if;
  update public.ban_ghi set
    cong_ty_id = v_ct,
    so = case when v_ct = s.cong_ty_id then s.so
              else coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = s.module_id), 0) + 1 end,
    khu_vuc_id = case when v_ct = s.cong_ty_id then s.khu_vuc_id end,
    phong_ban_id = case when v_ct = s.cong_ty_id then s.phong_ban_id else v_pb end,
    phu_trach_id = v_pt,
    -- như tao_the_san_xuat: khách thuộc công ty bán — xưởng khác công ty không gắn hồ sơ khách, chỉ ghi tên + địa chỉ lắp (không SĐT)
    doi_tac_id = case when v_ct = d.cong_ty_id then d.doi_tac_id end,
    mo_ta = case when v_ct = s.cong_ty_id then s.mo_ta when v_ct = d.cong_ty_id then d.mo_ta else nullif(concat_ws(E'\n\n',
      (select nullif(concat_ws(' — ', 'Khách: ' || k.ten, 'Địa chỉ lắp: ' || nullif(k.dia_chi, '')), '') from public.doi_tac k where k.id = d.doi_tac_id),
      d.mo_ta), '') end,
    truong = v_truong,
    buoc_id = case when v_giu_cot then s.buoc_id else v_buoc end,   -- 567
    han_chot = case when v_giu_cot then s.han_chot else coalesce(s.ngay_lap - v_so_ngay, s.han_chot) end,
    -- 567: sang xưởng khác thì xưởng mới phải tiếp nhận lại
    tiep_nhan_luc = case when v_ct = s.cong_ty_id then s.tiep_nhan_luc end,
    tiep_nhan_boi = case when v_ct = s.cong_ty_id then s.tiep_nhan_boi end,
    cap_nhat_luc = now()
  where id = v_sx;
  perform set_config('app.doi_ban_giao_sx', '', true);
  perform public.sinh_viec_tu_mau(v_sx);   -- cột không đổi (chỉ đổi loại) thì sinh_viec_mau không chạy; gọi lại không sinh trùng (on conflict)
  if v_ct <> s.cong_ty_id then
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select v_sx, x, 'tham_gia' from unnest(coalesce(v_nguoi, '{}')) x where x is distinct from v_pt on conflict do nothing;
    -- 522: yêu cầu vật tư thuộc công ty của thẻ (268 / 299) → đi theo thẻ; hàng hoá riêng của xưởng cũ bỏ liên kết (giữ tên)
    update public.yeu_cau_vat_tu set cong_ty_id = v_ct, cap_nhat_luc = now(),
      hang_hoa_id = case when hang_hoa_id is not null and public.hang_cua_ct(hang_hoa_id, v_ct) then hang_hoa_id end
    where ban_ghi_id = v_sx;
    get diagnostics v_yc = row_count;
  end if;

  -- thẻ Lắp đặt (nếu có) nhận phân loại mới — dung_pipeline (292) dời pipeline theo
  v_ld := public.the_ldvc_cua(v_sx);
  if v_ld is not null and v_pl is not null then
    select t.id into v_fld from public.module_truong t join public.ban_ghi l on l.module_id = t.module_id
    where l.id = v_ld and t.ten = 'Phân loại' and t.lua_chon ? v_pl order by t.thu_tu limit 1;
    if v_fld is not null then
      update public.ban_ghi set truong = coalesce(truong, '{}') || jsonb_build_object(v_fld::text, v_pl), cap_nhat_luc = now() where id = v_ld;
    end if;
  end if;

  -- báo: người xưởng cũ (lệnh chuyển đi / đổi loại), người xưởng mới (nhận lệnh). 567: ai đổi (Sale / Xưởng), báo cả Sale của deal
  select concat_ws(' — ', case when s.tiep_nhan_luc is null and v_sale then 'Sale' else 'Xưởng' end || ' đổi bàn giao Sản xuất',
    (select ten from public.cong_ty where id = s.cong_ty_id) || ' → ' || (select ten from public.cong_ty where id = v_ct),
    case when v_pl is not null then 'phân loại ' || v_pl end, 'lý do: ' || v_ly, public.nhan_ban_ghi(b),
    case when v_yc > 0 then v_yc || ' yêu cầu vật tư chuyển theo thẻ' end,
    case when v_ct <> s.cong_ty_id and s.tiep_nhan_luc is not null then 'xưởng mới cần tiếp nhận lại' end) into v_tin
  from public.ban_ghi b where b.id = v_sx;
  -- 522: thẻ không phụ trách → quản lý Sản xuất xưởng mới; xưởng cũ chưa ai trên thẻ → quản lý Sản xuất xưởng cũ (466)
  foreach n in array array(select distinct x from unnest(v_cu || array[v_pt, d.phu_trach_id] || coalesce(v_nguoi, '{}')
      || case when v_pt is null then array(select public.nguoi_quan_ly_module(v_ct, 'san_xuat')) else '{}'::uuid[] end
      || case when v_ct <> s.cong_ty_id and cardinality(v_cu) = 0 then array(select public.nguoi_quan_ly_module(s.cong_ty_id, 'san_xuat')) else '{}'::uuid[] end) x
      where x is not null) loop
    continue when n is null or n = public.toi();
    perform public.gui_thong_bao(s.he_sinh_thai_id, n, left(v_tin, 500), v_sx);
  end loop;
  return v_sx;
end $$;

-- doi_dia_chi_the_lap (thân 497 + 604 chỉ chèn khối, đánh dấu "-- 604"): soát vòng 1 PR-4 (Codex) — khách của công ty nhận đổi địa chỉ, hoặc công ty
--   nhận đổi địa chỉ lắp riêng của deal: lệnh lắp không phải bàn giao của công ty đang giữ deal (the_con_an_khach_goc) không nhận địa chỉ hồ sơ khách
--   vào mô tả, tin báo không mang địa chỉ cũ / mới của hồ sơ khách. Địa chỉ lắp riêng của deal (trường deal) vẫn chép như cũ.
create or replace function public.doi_dia_chi_the_lap(p_deal uuid, p_cu text, p_moi text, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare l public.ban_ghi; r record; v_tin text; v_ly_cu text := current_setting('app.ly_do', true);
        v_dong text := 'Địa chỉ lắp: ' || coalesce(nullif(p_moi, ''), 'chưa có'); v_an boolean; v_dl text;   -- 604
begin
  for l in select x.* from public.ban_ghi x where x.id in (select public.ld_cua_deal(p_deal)) loop
    -- 604 (soát vòng 1 PR-4): lệnh lắp không phải bàn giao của công ty đang giữ deal (deal đã đổi công ty — the_con_ban_giao_cua) không nhận
    --      địa chỉ hồ sơ khách của công ty nhận: khách đổi địa chỉ (trigger) → bỏ qua lệnh này; đổi địa chỉ lắp riêng của deal → chỉ chép
    --      trường của deal (trống = "chưa có")
    v_an := public.the_con_an_khach_goc(l.id);
    select nullif(dia_chi_lap, '') into v_dl from public.ban_ghi where id = p_deal;
    continue when v_an and v_dl is null and pg_trigger_depth() > 0;
    v_dong := 'Địa chỉ lắp: ' || coalesce(nullif(case when v_an then v_dl else p_moi end, ''), 'chưa có');
    perform set_config('app.ly_do', left('Đổi địa chỉ lắp' || coalesce(': ' || p_ly_do, ''), 500), true);
    update public.ban_ghi set cap_nhat_luc = now(),
      mo_ta = case when mo_ta like '%Địa chỉ lắp: %' then regexp_replace(mo_ta, 'Địa chỉ lắp: [^\n]*', replace(v_dong, '\', '\\'))
                   else concat_ws(E'\n\n', v_dong, mo_ta) end
    where id = l.id;
    v_tin := left('Địa chỉ lắp của ' || public.nhan_ban_ghi(l) || ' đổi: ' || coalesce(nullif(p_cu, ''), 'chưa có') || ' → '
      || coalesce(nullif(p_moi, ''), 'chưa có') || coalesce('. Lý do: ' || p_ly_do, '') || '. Kiểm lại phí vận chuyển.', 500);
    -- 604: tin cho lệnh đó không mang địa chỉ cũ / mới của hồ sơ khách
    if v_an then v_tin := left('Địa chỉ lắp của ' || public.nhan_ban_ghi(l) || ' đổi thành: ' || coalesce(v_dl, 'chưa có') || coalesce('. Lý do: ' || p_ly_do, '') || '. Kiểm lại phí vận chuyển.', 500); end if;
    for r in
      select distinct x.nv from (
        select l.phu_trach_id nv
        union all select n.nhan_vien_id from public.ban_ghi_nguoi n where n.ban_ghi_id = l.id
        union all select y from public.nguoi_theo_vai(l.cong_ty_id, 'dieu_phoi_vc') y
      ) x where x.nv is not null and x.nv is distinct from public.toi()
    loop
      perform public.gui_thong_bao(l.he_sinh_thai_id, r.nv, v_tin, l.id);
    end loop;
  end loop;
  perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true);
end $$;
revoke execute on function public.doi_dia_chi_the_lap(uuid, text, text, text) from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('604_xem_khach_nguoi_doi_cong_ty');

commit;
