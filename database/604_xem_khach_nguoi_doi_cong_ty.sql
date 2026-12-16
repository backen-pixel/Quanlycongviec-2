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
--   sơ khách của công ty nhận qua lệnh lập trước lần đổi — công ty nhận bàn giao lại nếu cần.
--   Không đổi chữ ký. SIẾT, không NỚI (so với main). Lui: 604_xem_khach_nguoi_doi_cong_ty_rollback.sql.
--   Test: database/tests/604_xem_khach_nguoi_doi_cong_ty.test.sql (đỏ trước 604 ở "CA1"; ở PR-2 cũ: trên bản trước soát vòng 1 đỏ ở "CA2b",
--   trên 2bc580a đỏ ở "CA7" — qua thẻ Sản xuất / Lắp đặt; trên bản chép 601 → 604 chưa sửa đỏ ở "CA8" — lệnh lắp A lập sau lần đổi).
--   PR-4 (sửa CHẶN Codex vòng 2 của PR-2 cũ, 636d8a5 dòng 57): điều kiện "thẻ con lập SAU lần đổi = bàn giao của công ty nhận" sai — quản lý
--   công ty cũ vẫn gọi tao_the_ldvc từ thẻ Sản xuất cũ còn ở công ty cũ; lệnh mới lập sau lần đổi nên không bị che: thong_tin_lap / xem_sdt_lenh_lap
--   trả địa chỉ / SĐT hồ sơ riêng của công ty nhận, và tao_the_ldvc chép "Khách: … — Địa chỉ lắp: …" của hồ sơ đó vào mô tả lệnh. Sửa:
--     · bằng chứng bàn giao không còn là mốc thời gian mà là NGƯỜI LẬP (cột ban_ghi.nguoi_tao): thẻ con chỉ là bàn giao của công ty nhận khi chính
--       nó hoặc một thẻ trên chuỗi ngược về deal (không kể deal) do thành viên công ty nhận (thanh_vien còn hiệu lực ngày lập thẻ) hoặc quản trị
--       HST lập — the_con_ban_giao_cua. Mốc thời gian chỉ còn là điều kiện THÊM (lập từ lần đổi trở đi), không bao giờ tự nó mở che;
--     · tao_the_ldvc (thân 573 + 604 chỉ chèn một khối): lệnh lắp mới không phải bàn giao của công ty nhận (người gọi không là thành viên công ty
--       nhận / quản trị HST và thẻ Sản xuất không thuộc chuỗi bàn giao của công ty nhận — lenh_lap_moi_an_khach) thì KHÔNG chép tên viết tắt /
--       địa chỉ hồ sơ khách vào mô tả. Lệnh vẫn lập được (không chặn việc xưởng bàn giao lắp); đội lắp lấy địa chỉ lắp riêng của deal (trường thẻ)
--       qua thong_tin_lap như cũ, địa chỉ / SĐT hồ sơ khách thì công ty nhận bàn giao lại;
--     · GHI CHÚ kiem-duyet vòng 2 (ẩn thừa): thẻ con thuộc CHÍNH công ty đang giữ deal, người xem đang làm ở công ty đó → không che (hồ sơ của
--       chính công ty mình, vd. deal đổi A → B rồi về A; hoặc xưởng / đội lắp nằm ở công ty nhận).
--   SIẾT còn lại (ghi trong thân PR): thẻ con lập trước lần đổi ở công ty THỨ BA (xưởng / đội lắp không thuộc công ty đang giữ deal) vẫn che với
--   người không đọc được hồ sơ khách — công ty nhận bàn giao lại nếu cần; lệnh lắp mới do công ty cũ lập từ thẻ Sản xuất cũ không có tên / địa
--   chỉ hồ sơ khách trong mô tả.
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

insert into public.schema_migrations (ten) values ('604_xem_khach_nguoi_doi_cong_ty');

commit;
