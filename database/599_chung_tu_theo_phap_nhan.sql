-- DOI-AI
-- 599 (T-454 hậu kiểm PR #29, biên bản .team/kiem-duyet/T-454-hau-kiem-pr29-15-12.md mục A.1): chứng từ thuộc pháp nhân lập.
--   Lỗi: mọi cửa đọc / ghi chứng từ kiểm quyền theo công ty HIỆN TẠI của thẻ (kiem_quyen_tien 086:98-113). Thẻ đổi A → B thì chứng từ, sổ thu của A
--   vẫn giữ cong_ty_id = A trên thẻ, nên người B dùng quyền của B đọc / sửa / đảo thu chứng từ của A (560:45, :80, :116, :147; 566:208; 515:32; 481:41;
--   461:24; 191:130; 192:63,67; 483:131-138); kế toán A lại mất quyền xem chứng từ của chính A.
--   Sửa: hai hàm nội bộ mới kiem_quyen_chung_tu (cổng: chứng từ cùng công ty thẻ → kiem_quyen_tien như cũ; khác công ty → chỉ người xem tiền TOÀN công ty
--   của chứng từ / quản trị HST được ĐỌC, mọi lệnh ghi 42501) và khach_cua_chung_tu (khách theo ảnh chụp lúc thẻ rời công ty của chứng từ).
--   12 hàm của pkmax-bit gộp thân từ bản mới nhất trên main (560 ×5, 566, 515, 481, 461, 191, 192, 483) và CHỈ CHÈN khối (đánh dấu /* 599 */ hoặc
--   "-- 599"; đăng ký GOP_THAN: luật so toàn bộ thân với bản pkmax-bit + khối đã duyệt). Không đổi chữ ký; revoke/grant tường minh như bản gốc.
--   Các hàm tổng hợp (ke_toan_*, tien_du_an, dot_con_thieu…) không sửa: chỉ cộng chứng từ chưa huỷ, và chứng từ công ty cũ luôn ở Từ chối / Huỷ
--   (578:75-82) — bất biến này nay được giữ vì mọi cửa ghi chứng từ, khoản thu lên chứng từ công ty cũ đều bị chặn. CÒN NỢ (T-486): luu_dot_tt (481)
--   vẫn kiểm quyền theo công ty đang giữ thẻ, nên công ty nhận thẻ sửa / xoá được đợt thanh toán mà khoản thu của công ty cũ đang gắn dot_id.
--   Vòng 1 (soát PR-1): chứng từ công ty cũ không trả / không tìm theo tiêu đề thẻ (tiêu đề hiện tại do công ty đang giữ thẻ đặt, ảnh chụp 578 không có
--   tiêu đề) — ds_chung_tu trả tieu_de null, chi_tiet_chung_tu trả the.tieu_de null; tìm theo tên khách dùng khách ảnh chụp (dcu) như khi hiển thị.
--   Cần 598 (B lập báo giá trên thẻ vừa nhận). Lui: 599_chung_tu_theo_phap_nhan_rollback.sql. Test: database/tests/599_chung_tu_theo_phap_nhan.test.sql.
begin;

-- Khách của chứng từ: cùng công ty thẻ → khách của thẻ; chứng từ công ty cũ → khách trong ảnh chụp lúc thẻ rời công ty đó (578:101-102), không lộ khách
-- của công ty đang giữ thẻ. Hàm nội bộ.
create function public.khach_cua_chung_tu(p_ct uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select case when b.cong_ty_id = c.cong_ty_id then b.doi_tac_id else (
      select (h.truoc ->> 'doi_tac_id')::uuid from public.ban_ghi_chuyen_ct h
      where h.ban_ghi_id = c.ban_ghi_id and h.tu_cong_ty_id = c.cong_ty_id order by h.luc desc limit 1) end
  from public.chung_tu c join public.ban_ghi b on b.id = c.ban_ghi_id where c.id = p_ct
$$;
revoke all on function public.khach_cua_chung_tu(uuid) from public, anon, authenticated;

-- Cổng quyền của MỘT chứng từ. Cùng công ty thẻ (hoặc không thấy thẻ): kiem_quyen_tien như cũ (câu lỗi cũ).
-- Chứng từ công ty cũ của thẻ: người xem tiền TOÀN công ty của chứng từ (co_quyen_toan_cong_ty — gồm quản trị HST, người đã rời công ty thì không)
-- chỉ ĐỌC (p_them null → trả thẻ); p_them sua / chot → 42501 "chỉ xem". Người khác nhận câu cũ 'Cần quyền "Xem giá trị tiền"…' (không lộ chứng từ có tồn tại).
create function public.kiem_quyen_chung_tu(c public.chung_tu, p_them text) returns public.ban_ghi
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = c.ban_ghi_id;
  if not found or b.cong_ty_id = c.cong_ty_id then return public.kiem_quyen_tien(c.ban_ghi_id, p_them); end if;
  if public.co_quyen_toan_cong_ty(c.cong_ty_id, (select m.ma from public.module m where m.id = b.module_id) || '.xem_nhay_cam') then
    if p_them is null then return b; end if;
    raise exception 'Chứng từ % thuộc công ty cũ của thẻ (thẻ đã đổi công ty) — chỉ xem, không sửa / chuyển / xoá / ghi thu được',
      public.ma_chung_tu(c.loai, c.so, c.phien_ban) using errcode = '42501';
  end if;
  raise exception 'Cần quyền "Xem giá trị tiền" của thẻ này' using errcode = '42501';
end $$;
revoke all on function public.kiem_quyen_chung_tu(public.chung_tu, text) from public, anon, authenticated;

-- ds_chung_tu_ban_ghi (thân 560 của pkmax-bit + 599 chỉ chèn khối, đánh dấu /* 599 */ hoặc "-- 599"): khối chứng từ của thẻ chỉ còn chứng từ (và sổ thu, tiền đã thu theo đợt) của công ty đang giữ thẻ
create or replace function public.ds_chung_tu_ban_ghi(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi;
begin
  b := public.kiem_quyen_tien(p_ban_ghi, null);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', 'the:' || p_ban_ghi, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  return (with ct as (
      select c.*, public.ma_chung_tu(c.loai, c.so, c.phien_ban) ma,
        coalesce((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id), 0) da_thu
      from public.chung_tu c where c.ban_ghi_id = p_ban_ghi /* 599 */ and c.cong_ty_id = b.cong_ty_id )
    select jsonb_build_object(
      'chung_tu', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'loai', loai, 'ma', ma, 'phien_ban', phien_ban, 'goc_id', goc_id,
          'trang_thai', trang_thai, 'ngay', ngay, 'han', han, 'tong_tien', tong_tien, 'da_thu', da_thu,
          'het_han', public.bao_gia_het_han(loai, trang_thai, han),
          'con_no', case when loai = 'hoa_don' and trang_thai <> 'huy' then tong_tien - da_thu end,
          'co_tiep', exists (select 1 from public.chung_tu x where x.goc_id = ct.id and x.trang_thai <> 'huy'))
          order by loai, so, phien_ban desc) from ct), '[]'),
      'dot', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'ten', d.ten, 'so_tien', d.so_tien, 'han', d.han,
          'da_thu', coalesce((select sum(k.so_tien) from public.khoan_thu k /* 599 */ join public.chung_tu x on x.id = k.chung_tu_id and x.cong_ty_id = b.cong_ty_id  where k.dot_id = d.id), 0)) order by d.thu_tu)
          from public.ban_ghi_dot_tt d where d.ban_ghi_id = p_ban_ghi), '[]'),
      'thu', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'hoa_don_id', k.chung_tu_id, 'hoa_don', ct.ma, 'dot', d.ten, 'so_tien', k.so_tien,
          'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'ghi_chu', k.ghi_chu, 'nguoi', nv.ho_ten, 'dao_cua_id', k.dao_cua_id, 'ly_do', k.ly_do, 'da_dao', exists (select 1 from public.khoan_thu z where z.dao_cua_id = k.id)) order by k.ngay desc, k.tao_luc desc)
          from public.khoan_thu k join ct on ct.id = k.chung_tu_id left join public.ban_ghi_dot_tt d on d.id = k.dot_id
          left join public.nhan_vien nv on nv.id = k.nguoi_tao), '[]'),
      'tong_hoa_don', coalesce((select sum(tong_tien) from ct where loai = 'hoa_don' and trang_thai <> 'huy'), 0),
      'da_thu', coalesce((select sum(da_thu) from ct where loai = 'hoa_don' and trang_thai <> 'huy'), 0),
      'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(p_ban_ghi, 'sua'), 'chot', public.co_quyen_ban_ghi(p_ban_ghi, 'chot'))));
end $function$;
revoke execute on function public.ds_chung_tu_ban_ghi(uuid) from public, anon;
grant execute on function public.ds_chung_tu_ban_ghi(uuid) to authenticated;

-- chi_tiet_chung_tu (thân 560 của pkmax-bit + 599 chỉ chèn khối, đánh dấu /* 599 */ hoặc "-- 599"): chứng từ công ty cũ: đọc qua kiem_quyen_chung_tu (chỉ đọc), thẻ/khách theo ảnh chụp, quyen/xoa_duoc = false; gốc / tiếp cùng công ty
create or replace function public.chi_tiet_chung_tu(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c public.chung_tu; b public.ban_ghi; /* 599 */ v_cu boolean := false; v_truoc jsonb; 
begin
  select * into c from public.chung_tu where id = p_id;
  if not found then raise exception 'Không có chứng từ này'; end if;
  -- 599: chứng từ thuộc công ty cũ của thẻ (thẻ đã đổi công ty): chỉ người xem tiền toàn công ty của chứng từ (hoặc quản trị HST) đọc,
  --      chỉ đọc; số thẻ / phụ trách / khách lấy theo ảnh chụp lúc thẻ rời công ty đó (bản sao cục bộ của b, không ghi CSDL)
  v_cu := exists (select 1 from public.ban_ghi x where x.id = c.ban_ghi_id and x.cong_ty_id <> c.cong_ty_id);
  if v_cu then
    b := public.kiem_quyen_chung_tu(c, null);
    select h.truoc into v_truoc from public.ban_ghi_chuyen_ct h where h.ban_ghi_id = b.id and h.tu_cong_ty_id = c.cong_ty_id order by h.luc desc limit 1;
    b.so := (v_truoc ->> 'so')::int; b.phu_trach_id := (v_truoc ->> 'phu_trach_id')::uuid; b.doi_tac_id := public.khach_cua_chung_tu(c.id);
    b.tieu_de := null;   -- 599 vòng 1: ảnh chụp không có tiêu đề; tiêu đề hiện tại là của công ty đang giữ thẻ (có thể chứa tên / SĐT khách của họ)
  else
  b := public.kiem_quyen_tien(c.ban_ghi_id, null);
  end if;   -- 599
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'XEM', c.cong_ty_id, c.he_sinh_thai_id);
  return to_jsonb(c) || jsonb_build_object(
    'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban),
    'het_han', public.bao_gia_het_han(c.loai, c.trang_thai, c.han),
    'xoa_duoc', /* 599 */ not v_cu and  c.loai = 'bao_gia' and c.trang_thai = 'nhap' and public.co_quyen_ban_ghi(b.id, 'sua'),
    'goc', (select jsonb_build_object('id', g.id, 'loai', g.loai, 'ma', public.ma_chung_tu(g.loai, g.so, g.phien_ban)) from public.chung_tu g where g.id = c.goc_id /* 599 */ and g.cong_ty_id = c.cong_ty_id ),
    'tiep', (select jsonb_agg(jsonb_build_object('id', x.id, 'loai', x.loai, 'ma', public.ma_chung_tu(x.loai, x.so, x.phien_ban), 'trang_thai', x.trang_thai))
             from public.chung_tu x where x.goc_id = c.id /* 599 */ and x.cong_ty_id = c.cong_ty_id ),
    'nguoi_tao_ten', (select ho_ten from public.nhan_vien where id = c.nguoi_tao),
    'cong_ty', (select jsonb_build_object('ten', ct.ten, 'ma_so_thue', ct.ma_so_thue, 'dia_chi', ct.dia_chi, 'so_dien_thoai', ct.so_dien_thoai, 'email', ct.email, 'mau_in', ct.mau_in)
                from public.cong_ty ct where ct.id = c.cong_ty_id),
    'khach', (select jsonb_build_object('ten', d.ten, 'sdt', d.sdt, 'email', d.email, 'dia_chi', d.dia_chi, 'ma_so_thue', d.ma_so_thue, 'ten_cong_ty', d.ten_cong_ty) from public.doi_tac d where d.id = b.doi_tac_id),
    'the', jsonb_build_object('id', b.id, /* 599 */ 'cong_ty_khac', v_cu,  'so', b.so, 'tieu_de', b.tieu_de, 'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
             'module', (select ma from public.module where id = b.module_id)),
    'dong', coalesce((select jsonb_agg(jsonb_build_object('ten', d.ten, 'mo_ta', d.mo_ta, 'don_vi', d.don_vi, 'so_luong', d.so_luong, 'don_gia', d.don_gia,
             'chiet_khau', d.chiet_khau, 'thue', d.thue, 'thanh_tien', d.thanh_tien, 'tien_thue', d.tien_thue, 'ma', h.ma, 'nhom', d.nhom, 'quy_cach', d.quy_cach, 'he_so', d.he_so, 'tang', d.tang, 'thanh_tien_khoa', d.thanh_tien_khoa, 'gia_von', d.gia_von) order by d.thu_tu)
             from public.chung_tu_dong d left join public.hang_hoa h on h.id = d.hang_hoa_id where d.chung_tu_id = p_id), '[]'),
    'thu', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'so_tien', k.so_tien, 'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'ghi_chu', k.ghi_chu, 'dao_cua_id', k.dao_cua_id, 'ly_do', k.ly_do, 'da_dao', exists (select 1 from public.khoan_thu z where z.dao_cua_id = k.id))
             order by k.ngay, k.tao_luc) from public.khoan_thu k where k.chung_tu_id = p_id), '[]'),
    'da_thu', coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p_id), 0),
    'quyen', jsonb_build_object('sua', /* 599 */ not v_cu and  public.co_quyen_ban_ghi(b.id, 'sua'), 'chot', /* 599 */ not v_cu and  public.co_quyen_ban_ghi(b.id, 'chot')));
end $function$;
revoke execute on function public.chi_tiet_chung_tu(uuid) from public, anon;
grant execute on function public.chi_tiet_chung_tu(uuid) to authenticated;

-- doi_trang_thai_chung_tu (thân 560 của pkmax-bit + 599 chỉ chèn khối, đánh dấu /* 599 */ hoặc "-- 599"): cổng 599 trước kiem_quyen_tien: chứng từ công ty cũ không đổi trạng thái được
create or replace function public.doi_trang_thai_chung_tu(p_id uuid, p_trang_thai text) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu;
begin
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if; /* 599 */ perform public.kiem_quyen_chung_tu(c, case c.loai when 'bao_gia' then 'sua' else 'chot' end); 
  perform public.kiem_quyen_tien(c.ban_ghi_id, case c.loai when 'bao_gia' then 'sua' else 'chot' end);
  if c.loai = 'hoa_don' then
    if p_trang_thai <> 'huy' then raise exception 'Trạng thái hoá đơn tự tính theo khoản thu'; end if;
    -- 560: khoản thu đã đảo hết (tổng 0) thì huỷ được; dòng thu và dòng đảo vẫn ở lại sổ
    if coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p_id), 0) <> 0 then
      raise exception 'Hoá đơn còn khoản thu — đảo khoản thu trước khi huỷ';
    end if;
    if exists (select 1 from public.ban_ghi_phat_sinh p where p.hoa_don_id = p_id
               and exists (select 1 from public.ban_ghi_phat_sinh g where g.dao_id = p.id)) then
      raise exception 'Phát sinh của hoá đơn này đã bị đảo bằng phát sinh giảm — xoá phát sinh giảm trước';
    end if;
  end if;
  if c.loai = 'don_hang' and p_trang_thai = 'huy' and exists (select 1 from public.chung_tu where goc_id = p_id and trang_thai <> 'huy') then
    raise exception 'Đơn đã có hoá đơn — huỷ hoá đơn trước';
  end if;
  begin
    update public.chung_tu set trang_thai = p_trang_thai, cap_nhat_luc = now() where id = p_id;
  exception when check_violation then raise exception 'Trạng thái không hợp lệ cho loại chứng từ này'; end;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'UPDATE', jsonb_build_object('trang_thai', c.trang_thai), jsonb_build_object('trang_thai', p_trang_thai),
          c.cong_ty_id, c.he_sinh_thai_id);
end $$;
revoke execute on function public.doi_trang_thai_chung_tu(uuid, text) from public, anon;
grant execute on function public.doi_trang_thai_chung_tu(uuid, text) to authenticated;

-- dao_khoan_thu (thân 560 của pkmax-bit + 599 chỉ chèn khối, đánh dấu /* 599 */ hoặc "-- 599"): cổng 599: không đảo khoản thu của công ty cũ
create or replace function public.dao_khoan_thu(p_id uuid, p_ly_do text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; k public.khoan_thu; b public.ban_ghi; v_ly text := nullif(trim(coalesce(p_ly_do, '')), ''); v_id uuid;
begin
  select * into k from public.khoan_thu where id = p_id;
  if not found then raise exception 'Không có khoản thu này'; end if;
  select * into c from public.chung_tu where id = k.chung_tu_id for update; /* 599 */ perform public.kiem_quyen_chung_tu(c, 'chot'); 
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if k.dao_cua_id is not null then raise exception 'Đây là dòng đảo, không đảo lại được'; end if;
  if length(coalesce(v_ly, '')) < 10 then raise exception 'Đảo khoản thu cần ghi lý do (từ 10 ký tự)'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  perform pg_advisory_xact_lock(hashtext('khoan_thu:' || c.ban_ghi_id::text));   -- cùng khoá với ghi_khoan_thu (461)
  if exists (select 1 from public.khoan_thu where dao_cua_id = p_id) then raise exception 'Khoản thu này đã đảo rồi'; end if;
  insert into public.khoan_thu (chung_tu_id, dot_id, so_tien, ngay, hinh_thuc, nguoi_tao, dao_cua_id, ly_do)
  values (k.chung_tu_id, k.dot_id, -k.so_tien, (now() at time zone 'Asia/Ho_Chi_Minh')::date, k.hinh_thuc, public.toi(), p_id, v_ly)
  returning id into v_id;
  perform public.cap_nhat_tt_hoa_don(c.id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'khoan_thu', v_id::text, 'INSERT',
          jsonb_build_object('hoa_don', c.id, 'ma_hoa_don', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'the', c.ban_ghi_id, 'khoan_goc', k.id,
            'so_tien', k.so_tien, 'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'dot_id', k.dot_id,
            'dot', (select ten from public.ban_ghi_dot_tt where id = k.dot_id), 'ghi_chu', k.ghi_chu, 'nguoi_tao', k.nguoi_tao, 'tao_luc', k.tao_luc),
          jsonb_build_object('hoa_don', c.id, 'dao_cua_id', k.id, 'so_tien', -k.so_tien, 'ly_do', v_ly), c.cong_ty_id, c.he_sinh_thai_id);
  select * into b from public.ban_ghi where id = c.ban_ghi_id;
  if found then
    perform public.bao_nguoi_chot_tien(b, 'Đảo một khoản thu của hoá đơn ' || public.ma_chung_tu(c.loai, c.so, c.phien_ban) || ' — ' || public.nhan_ban_ghi(b)
      || '. Lý do: ' || v_ly, true);
  end if;
  return v_id;
end $$;
revoke execute on function public.dao_khoan_thu(uuid, text) from public, anon;
grant execute on function public.dao_khoan_thu(uuid, text) to authenticated;

-- xoa_phat_sinh (thân 560 của pkmax-bit + 599 chỉ chèn khối, đánh dấu /* 599 */ hoặc "-- 599"): phát sinh gắn hoá đơn của công ty cũ: không xoá (không huỷ hộ hoá đơn công ty khác)
create or replace function public.xoa_phat_sinh(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; b public.ban_ghi;
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_id;
  if not found then raise exception 'Không có phát sinh này'; end if;
  select * into b from public.ban_ghi where id = p.ban_ghi_id for update;
  if not public.co_quyen_ban_ghi(b.id, 'sua') then raise exception 'Cần quyền sửa thẻ để xoá phát sinh' using errcode = '42501'; end if;
  if p.co_phi then perform public.kiem_quyen_tien(b.id, 'chot'); end if;
  if exists (select 1 from public.ban_ghi_phat_sinh where dao_id = p_id) then
    raise exception 'Phát sinh này đã bị đảo bằng phát sinh giảm — xoá phát sinh giảm đảo nó trước';
  end if;
  if p.hoa_don_id is not null then /* 599 */ if exists (select 1 from public.chung_tu x where x.id = p.hoa_don_id and x.cong_ty_id <> b.cong_ty_id) then raise exception 'Phát sinh này đã lập hoá đơn ở công ty cũ của thẻ — giữ làm vết, không xoá được' using errcode = '42501'; end if; 
    if coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p.hoa_don_id), 0) <> 0 then   -- 560: đã đảo hết thì qua
      raise exception 'Hoá đơn của phát sinh này còn khoản thu — đảo khoản thu trước';
    end if;
    update public.chung_tu set trang_thai = 'huy', cap_nhat_luc = now() where id = p.hoa_don_id and trang_thai <> 'huy';
  end if;
  delete from public.ban_ghi_phat_sinh where id = p_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_phat_sinh', b.id::text, 'DELETE', jsonb_build_object('id', p_id, 'loai', p.loai_ten, 'co_phi', p.co_phi),
          b.cong_ty_id, b.he_sinh_thai_id);
end $$;
revoke execute on function public.xoa_phat_sinh(uuid) from public, anon;
grant execute on function public.xoa_phat_sinh(uuid) to authenticated;

-- ds_chung_tu (thân 566 của pkmax-bit + 599 chỉ chèn khối, đánh dấu /* 599 */ hoặc "-- 599"): quyền theo công ty của chứng từ; công ty cũ chỉ người xem tiền toàn công ty; khách/phụ trách/số thẻ theo ảnh chụp, không lộ khách / người của công ty đang giữ thẻ
CREATE OR REPLACE FUNCTION public.ds_chung_tu(p_cong_ty uuid, p_loai text, p_loc jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_tim text := lower(nullif(trim(p_loc ->> 'tim'), ''));
begin
  if p_loai not in ('bao_gia', 'don_hang', 'hoa_don') then raise exception 'Loại chứng từ không hợp lệ'; end if;
  select coalesce(jsonb_agg(x order by x ->> 'ngay' desc, x ->> 'ma' desc), '[]') into v from (
    select jsonb_build_object('id', c.id, 'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'trang_thai', c.trang_thai, 'ngay', c.ngay, 'han', c.han, 'het_han', public.bao_gia_het_han(c.loai, c.trang_thai, c.han),
        'tong_tien', c.tong_tien, 'da_thu', t.thu, 'con_no', case when c.loai = 'hoa_don' and c.trang_thai <> 'huy' then c.tong_tien - t.thu end,
        'ban_ghi_id', b.id, 'the_so', b.so, 'tieu_de', b.tieu_de, 'module', m.ma, 'khach', d.ten, 'phu_trach', nv.ho_ten,
        -- 533: nhãn đảo (493) + hạn / số quá hạn theo đợt của deal (566: trừ dần theo thứ tự đợt, dot_con_thieu)
        'dao', case when exists (select 1 from public.ban_ghi_phat_sinh p where p.hoa_don_id = c.id and p.dao_id is not null) then 'dao'
                    when exists (select 1 from public.ban_ghi_phat_sinh p join public.ban_ghi_phat_sinh g on g.dao_id = p.id where p.hoa_don_id = c.id) then 'bi_dao' end,
        'dot_han', case when c.loai = 'hoa_don' then dt.han end, 'dot_qua_han', case when c.loai = 'hoa_don' then dt.qua end)
        -- 599: chứng từ của công ty cũ của thẻ: số thẻ / khách / phụ trách theo ảnh chụp lúc rời công ty đó; không lấy đợt của công ty đang giữ thẻ
        --      (vòng 1: tiêu đề = null — ảnh chụp không có tiêu đề, tiêu đề hiện tại do công ty đang giữ thẻ đặt)
        || case when c.cong_ty_id <> b.cong_ty_id then jsonb_build_object('the_so', (cu.truoc ->> 'so')::int, 'tieu_de', null, 'khach', dcu.ten, 'phu_trach', nvcu.ho_ten,
                  'cong_ty_khac', true, 'dot_han', null, 'dot_qua_han', null) else jsonb_build_object('cong_ty_khac', false) end x
    from public.chung_tu c
    join public.ban_ghi b on b.id = c.ban_ghi_id
    join public.module m on m.id = b.module_id
    left join public.doi_tac d on d.id = b.doi_tac_id /* 599 */ and c.cong_ty_id = b.cong_ty_id 
    left join public.nhan_vien nv on nv.id = b.phu_trach_id and c.cong_ty_id = b.cong_ty_id
    -- 599: ảnh chụp lúc thẻ rời công ty của chứng từ (chỉ khi chứng từ khác công ty đang giữ thẻ)
    left join lateral (select h.truoc from public.ban_ghi_chuyen_ct h where c.cong_ty_id <> b.cong_ty_id and h.ban_ghi_id = b.id
                       and h.tu_cong_ty_id = c.cong_ty_id order by h.luc desc limit 1) cu on true
    left join public.doi_tac dcu on dcu.id = (cu.truoc ->> 'doi_tac_id')::uuid
    left join public.nhan_vien nvcu on nvcu.id = (cu.truoc ->> 'phu_trach_id')::uuid
    cross join lateral (select coalesce(sum(k.so_tien), 0) thu from public.khoan_thu k where k.chung_tu_id = c.id) t
    -- 566: đợt của deal — hạn đợt có hạn còn thiếu sớm nhất; tổng phần thiếu của các đợt đã quá hạn
    cross join lateral (
      select min(f.han) filter (where f.thieu > 0) han,
             coalesce(sum(f.thieu) filter (where f.han < (now() at time zone 'Asia/Ho_Chi_Minh')::date), 0) qua
      from public.dot_con_thieu(b.id) f) dt
    where c.cong_ty_id = p_cong_ty and c.loai = p_loai
      and (nullif(p_loc ->> 'trang_thai', '') is null or c.trang_thai = p_loc ->> 'trang_thai')
      and (nullif(p_loc ->> 'tu', '') is null or c.ngay >= (p_loc ->> 'tu')::date)
      and (nullif(p_loc ->> 'den', '') is null or c.ngay <= (p_loc ->> 'den')::date)
      and (coalesce((p_loc ->> 'het_han')::boolean, false) = false or public.bao_gia_het_han(c.loai, c.trang_thai, c.han))
      and (coalesce((p_loc ->> 'con_no')::boolean, false) = false or (c.trang_thai <> 'huy' and c.tong_tien <> t.thu))
      and (v_tim is null or lower(public.ma_chung_tu(c.loai, c.so, c.phien_ban)) like '%' || v_tim || '%'
           or lower(b.tieu_de) like '%' || v_tim || '%' /* 599 */ and c.cong_ty_id = b.cong_ty_id  or lower(coalesce(d.ten, /* 599 */ dcu.ten,  '')) like '%' || v_tim || '%')
      -- 599 vòng 1: chứng từ công ty cũ không tìm theo tiêu đề (của công ty đang giữ thẻ); tìm theo tên khách dùng đúng khách đang hiển thị (ảnh chụp dcu)
      -- 599: chứng từ công ty cũ của thẻ chỉ người xem tiền TOÀN công ty của chứng từ (hoặc quản trị HST) thấy; cùng công ty: như cũ
      and (c.cong_ty_id <> b.cong_ty_id and public.co_quyen_toan_cong_ty(c.cong_ty_id, m.ma || '.xem_nhay_cam') or c.cong_ty_id = b.cong_ty_id
      and public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
      )   -- 599
    order by c.ngay desc limit 1000) s;
  if jsonb_array_length(v) > 0 then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'chung_tu', 'ds:' || p_loai, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return v;
end $function$;
revoke execute on function public.ds_chung_tu(uuid, text, jsonb) from public, anon;
grant execute on function public.ds_chung_tu(uuid, text, jsonb) to authenticated;

-- chuyen_chung_tu (thân 515 của pkmax-bit + 599 chỉ chèn khối, đánh dấu /* 599 */ hoặc "-- 599"): cổng 599: không lập đơn / hoá đơn từ chứng từ công ty cũ
create or replace function public.chuyen_chung_tu(p_id uuid, p_han date default null, p_ghi_chu text default null, p_dieu_khoan text default null,
                                       p_ly_do text default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; b public.ban_ghi; v_loai text; v_ly text := trim(coalesce(p_ly_do, '')); v_id uuid;
begin
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if; /* 599 */ perform public.kiem_quyen_chung_tu(c, 'chot'); 
  b := public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if c.loai = 'hoa_don' then raise exception 'Hoá đơn là chứng từ cuối'; end if;
  if c.trang_thai in ('tu_choi', 'huy') then raise exception 'Chứng từ đã từ chối / huỷ, không chuyển tiếp được'; end if;
  v_loai := case c.loai when 'bao_gia' then 'don_hang' else 'hoa_don' end;
  if exists (select 1 from public.chung_tu where goc_id = p_id and trang_thai <> 'huy') then
    raise exception 'Chứng từ này đã có % — huỷ cái đó trước nếu muốn lập lại', case v_loai when 'don_hang' then 'đơn hàng' else 'hoá đơn' end;
  end if;
  -- 489: báo giá hết hạn → bắt lý do
  if public.bao_gia_het_han(c.loai, c.trang_thai, c.han) then
    if length(v_ly) < 10 then
      raise exception 'Báo giá % hết hạn từ % — ghi lý do chuyển thành đơn (ít nhất 10 ký tự)',
        public.ma_chung_tu(c.loai, c.so, c.phien_ban), to_char(c.han, 'DD/MM/YYYY');
    end if;
    if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
    perform set_config('app.bg_het_han', p_id::text, true);   -- 515
  else
    v_ly := '';
  end if;
  if c.loai = 'bao_gia' then
    update public.chung_tu set trang_thai = 'chap_nhan', cap_nhat_luc = now() where id = p_id;
  end if;
  v_id := public.tao_chung_tu(b, v_loai, p_id, jsonb_build_object('han', p_han, 'ghi_chu', coalesce(nullif(trim(p_ghi_chu), ''), c.ghi_chu),
    'dieu_khoan', coalesce(nullif(trim(p_dieu_khoan), ''), c.dieu_khoan), 'chiet_khau', c.chiet_khau, 'chiet_khau_kieu', c.chiet_khau_kieu));
  if v_ly <> '' then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'chung_tu', p_id::text, 'UPDATE', jsonb_build_object('ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'het_han', c.han,
            'chuyen_sang', v_id, 'ly_do', v_ly), b.cong_ty_id, b.he_sinh_thai_id);
    insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung)
    values (b.id, public.toi(), left('Chuyển báo giá ' || public.ma_chung_tu(c.loai, c.so, c.phien_ban) || ' đã hết hạn (' || to_char(c.han, 'DD/MM/YYYY')
            || ') thành đơn hàng. Lý do: ' || v_ly, 5000));
  end if;
  return v_id;
end $$;
revoke execute on function public.chuyen_chung_tu(uuid, date, text, text, text) from public, anon;
grant execute on function public.chuyen_chung_tu(uuid, date, text, text, text) to authenticated;

-- sua_chung_tu (thân 481 của pkmax-bit + 599 chỉ chèn khối, đánh dấu /* 599 */ hoặc "-- 599"): cổng 599: không sửa chứng từ công ty cũ
create or replace function public.sua_chung_tu(p_id uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; d jsonb := coalesce(p_du_lieu, '{}'); v jsonb; h public.hang_hoa; v_i int := 0; v_thu numeric; v_tong numeric;
  v_truoc jsonb; r public.chung_tu_dong; v_ly text := trim(coalesce(p_du_lieu ->> 'ly_do', '')); v_ha boolean := false; b public.ban_ghi;
begin
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if; /* 599 */ perform public.kiem_quyen_chung_tu(c, 'chot'); 
  b := public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if c.loai = 'bao_gia' then raise exception 'Báo giá không sửa trực tiếp — sửa dòng hàng của thẻ rồi tạo báo giá phiên bản mới'; end if;
  if c.trang_thai = 'huy' then raise exception 'Chứng từ đã huỷ — không sửa được'; end if;
  if c.loai = 'don_hang' and c.trang_thai = 'hoan_thanh' then raise exception 'Đơn đã hoàn thành — chuyển về "Đang làm" rồi mới sửa'; end if;
  if c.loai = 'don_hang' and (d ? 'dong' or d ? 'chiet_khau' or d ? 'chiet_khau_kieu')
     and exists (select 1 from public.chung_tu x where x.goc_id = p_id and x.trang_thai <> 'huy') then
    raise exception 'Đơn đã lập hoá đơn — sửa dòng hàng ở hoá đơn, hoặc huỷ hoá đơn trước';
  end if;
  v_truoc := jsonb_build_object('han', c.han, 'ngay', c.ngay, 'ghi_chu', c.ghi_chu, 'dieu_khoan', c.dieu_khoan,
    'chiet_khau_kieu', c.chiet_khau_kieu, 'chiet_khau', c.chiet_khau, 'tong_tien', c.tong_tien);

  if d ? 'han' then c.han := nullif(d ->> 'han', '')::date; end if;
  if d ? 'ngay' then c.ngay := coalesce(nullif(d ->> 'ngay', '')::date, c.ngay); end if;
  if d ? 'ghi_chu' then c.ghi_chu := nullif(trim(d ->> 'ghi_chu'), ''); end if;
  if d ? 'dieu_khoan' then c.dieu_khoan := nullif(trim(d ->> 'dieu_khoan'), ''); end if;
  if length(c.ghi_chu) > 2000 or length(c.dieu_khoan) > 2000 then raise exception 'Ghi chú / điều khoản tối đa 2000 ký tự'; end if;
  if d ? 'chiet_khau_kieu' then c.chiet_khau_kieu := coalesce(nullif(d ->> 'chiet_khau_kieu', ''), 'tien'); end if;
  if d ? 'chiet_khau' then c.chiet_khau := coalesce((d ->> 'chiet_khau')::numeric, 0); end if;
  if c.chiet_khau_kieu not in ('tien', 'phan_tram') or c.chiet_khau < 0 or (c.chiet_khau_kieu = 'phan_tram' and c.chiet_khau > 100)
     or (c.chiet_khau_kieu = 'tien' and c.chiet_khau <> round(c.chiet_khau)) then
    raise exception 'Chiết khấu tổng không hợp lệ (số tiền ≥ 0 hoặc 0–100%%)';
  end if;
  update public.chung_tu set han = c.han, ngay = c.ngay, ghi_chu = c.ghi_chu, dieu_khoan = c.dieu_khoan,
    chiet_khau_kieu = c.chiet_khau_kieu, chiet_khau = c.chiet_khau, cap_nhat_luc = now() where id = p_id;

  if d ? 'dong' then
    if jsonb_typeof(d -> 'dong') <> 'array' then raise exception 'Danh sách dòng hàng không hợp lệ'; end if;
    if jsonb_array_length(d -> 'dong') = 0 then raise exception 'Chứng từ phải có ít nhất một dòng hàng'; end if;
    if jsonb_array_length(d -> 'dong') > 200 then raise exception 'Mỗi chứng từ tối đa 200 dòng hàng'; end if;
    delete from public.chung_tu_dong where chung_tu_id = p_id;
    for v in select * from jsonb_array_elements(d -> 'dong') loop
      v_i := v_i + 1;
      h := null;
      if nullif(v ->> 'hang_hoa_id', '') is not null then
        select * into h from public.hang_hoa where id = (v ->> 'hang_hoa_id')::uuid
          and he_sinh_thai_id = c.he_sinh_thai_id and (cong_ty_id is null or cong_ty_id = c.cong_ty_id);
        if not found then raise exception 'Dòng %: hàng không có trong danh mục của công ty này', v_i; end if;
      end if;
      begin
        -- chung_tu_dong chỉ có vài ràng buộc (dòng vốn chép từ ban_ghi_dong đã kiểm) → kiểm ở đây đủ như ban_ghi_dong
        r.ten := coalesce(nullif(trim(v ->> 'ten'), ''), h.ten);
        r.don_vi := coalesce(nullif(trim(v ->> 'don_vi'), ''), h.don_vi, 'cái');
        r.so_luong := (v ->> 'so_luong')::numeric;
        r.don_gia := coalesce((v ->> 'don_gia')::numeric, h.gia_ban, 0);
        r.chiet_khau := coalesce((v ->> 'chiet_khau')::numeric, 0);
        r.thue := coalesce((v ->> 'thue')::numeric, 0);
        r.mo_ta := nullif(trim(v ->> 'mo_ta'), '');
        if coalesce(length(r.ten), 0) not between 1 and 255 or length(r.don_vi) > 30 or not coalesce(r.so_luong > 0, false) or r.don_gia < 0
           or r.chiet_khau not between 0 and 100 or r.thue not between 0 and 100 or length(r.mo_ta) > 1000 then
          raise check_violation;
        end if;
        insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta,
                                          nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von)
        values (p_id, v_i, h.id, r.ten, r.don_vi, r.so_luong, r.don_gia, r.chiet_khau, r.thue, r.mo_ta,
          nullif(trim(v ->> 'nhom'), ''), nullif(trim(v ->> 'quy_cach'), ''), coalesce((v ->> 'he_so')::numeric, 1),
          coalesce((v ->> 'tang')::boolean, false), (v ->> 'thanh_tien_khoa')::numeric,
          case when v ? 'gia_von' then nullif((v ->> 'gia_von'), '')::numeric else h.gia_von end);   -- 258
      exception when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range or invalid_parameter_value then
        raise exception 'Dòng %: dữ liệu không hợp lệ (cần tên, số lượng > 0, đơn giá ≥ 0, chiết khấu / thuế 0–100%%, diễn giải ≤ 1000 ký tự, nhóm / quy cách ≤ 200 ký tự, hệ số > 0, thành tiền khoá ≥ 0)', v_i;
      end;
    end loop;
  end if;

  perform public.tinh_tong_chung_tu(p_id);
  select tong_tien into v_tong from public.chung_tu where id = p_id;
  if c.loai = 'hoa_don' then
    select coalesce(sum(so_tien), 0) into v_thu from public.khoan_thu where chung_tu_id = p_id;
    if v_thu > v_tong then
      raise exception 'Tổng mới (% đ) nhỏ hơn số đã thu (% đ) — xoá bớt khoản thu trước', to_char(v_tong, 'FM999G999G999G999'), to_char(v_thu, 'FM999G999G999G999');
    end if;
    -- 481: hạ tổng hoá đơn đã thu tiền = viết lại doanh thu → bắt lý do, báo người chốt tiền
    v_ha := v_thu > 0 and v_tong < c.tong_tien;
    if v_ha and length(v_ly) < 10 then
      raise exception 'Cần lý do — hoá đơn đã có khoản thu mà tổng mới nhỏ hơn tổng cũ: ghi lý do ít nhất 10 ký tự';
    end if;
    perform public.cap_nhat_tt_hoa_don(p_id);
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'UPDATE', v_truoc,
          jsonb_build_object('han', c.han, 'ngay', c.ngay, 'ghi_chu', c.ghi_chu, 'dieu_khoan', c.dieu_khoan, 'chiet_khau_kieu', c.chiet_khau_kieu,
            'chiet_khau', c.chiet_khau, 'tong_tien', v_tong, 'sua_dong', d ? 'dong')
            || case when v_ha then jsonb_build_object('ly_do', left(v_ly, 500)) else '{}' end, c.cong_ty_id, c.he_sinh_thai_id);
  if v_ha then
    perform public.bao_nguoi_chot_tien(b, 'Sửa giảm hoá đơn ' || public.ma_chung_tu(c.loai, c.so, c.phien_ban) || ' của ' || public.nhan_ban_ghi(b)
      || ' sau khi đã thu tiền. Lý do: ' || left(v_ly, 300), true);
  end if;
end $$;
revoke execute on function public.sua_chung_tu(uuid, jsonb) from public, anon;
grant execute on function public.sua_chung_tu(uuid, jsonb) to authenticated;

-- ghi_khoan_thu (thân 461 của pkmax-bit + 599 chỉ chèn khối, đánh dấu /* 599 */ hoặc "-- 599"): cổng 599: không ghi thu vào hoá đơn công ty cũ
create or replace function public.ghi_khoan_thu(p_hoa_don uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; v_tien numeric; v_con numeric; v_con_the numeric; v_dot uuid; v_id uuid;
begin
  select * into c from public.chung_tu where id = p_hoa_don and loai = 'hoa_don' for update;
  if not found then raise exception 'Không có hoá đơn này'; end if; /* 599 */ perform public.kiem_quyen_chung_tu(c, 'chot'); 
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if c.trang_thai = 'huy' then raise exception 'Hoá đơn đã huỷ'; end if;
  v_tien := (p_du_lieu ->> 'so_tien')::numeric;
  if v_tien is null or v_tien <= 0 then raise exception 'Số tiền thu phải lớn hơn 0'; end if;
  perform pg_advisory_xact_lock(hashtext('khoan_thu:' || c.ban_ghi_id::text));
  v_con := c.tong_tien - coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p_hoa_don), 0);
  if v_tien > v_con then raise exception 'Thu vượt số còn nợ của hoá đơn (còn % đ)', to_char(v_con, 'FM999G999G999G999'); end if;
  -- 461: còn phải thu của cả deal (hoá đơn giảm âm trừ vào) — cùng cách tính tien_du_an / ghi_phat_sinh 425
  select coalesce(sum(x.tong_tien), 0) - coalesce(sum((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = x.id)), 0) into v_con_the
  from public.chung_tu x where x.ban_ghi_id = c.ban_ghi_id and x.loai = 'hoa_don' and x.trang_thai <> 'huy';
  if v_tien > v_con_the then
    raise exception 'Thu vượt số còn phải thu của deal (còn % đ, đã trừ hoá đơn giảm)', to_char(greatest(v_con_the, 0), 'FM999G999G999G999');
  end if;
  v_dot := nullif(p_du_lieu ->> 'dot_id', '')::uuid;
  if v_dot is not null and not exists (select 1 from public.ban_ghi_dot_tt where id = v_dot and ban_ghi_id = c.ban_ghi_id) then
    raise exception 'Đợt thanh toán không thuộc thẻ này';
  end if;
  begin
    insert into public.khoan_thu (chung_tu_id, dot_id, so_tien, ngay, hinh_thuc, ghi_chu, nguoi_tao)
    values (p_hoa_don, v_dot, v_tien, coalesce((p_du_lieu ->> 'ngay')::date, (now() at time zone 'Asia/Ho_Chi_Minh')::date),
            coalesce(p_du_lieu ->> 'hinh_thuc', 'chuyen_khoan'), nullif(trim(p_du_lieu ->> 'ghi_chu'), ''), public.toi())
    returning id into v_id;
  exception when check_violation or invalid_datetime_format then raise exception 'Khoản thu không hợp lệ (ngày, hình thức)'; end;
  perform public.cap_nhat_tt_hoa_don(p_hoa_don);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'khoan_thu', v_id::text, 'INSERT', jsonb_build_object('hoa_don', p_hoa_don), c.cong_ty_id, c.he_sinh_thai_id);
  return v_id;
end $$;
revoke execute on function public.ghi_khoan_thu(uuid, jsonb) from public, anon;
grant execute on function public.ghi_khoan_thu(uuid, jsonb) to authenticated;

-- xoa_bao_gia_nhap (thân 191 của pkmax-bit + 599 chỉ chèn khối, đánh dấu /* 599 */ hoặc "-- 599"): cổng 599: không xoá báo giá nháp của công ty cũ
create or replace function public.xoa_bao_gia_nhap(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu;
begin
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if; /* 599 */ perform public.kiem_quyen_chung_tu(c, 'sua'); 
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'sua');
  if c.loai <> 'bao_gia' or c.trang_thai <> 'nhap' then raise exception 'Chỉ xoá được báo giá còn nháp (chưa gửi khách)'; end if;
  if exists (select 1 from public.chung_tu where goc_id = p_id) then raise exception 'Báo giá đã có đơn hàng — không xoá được'; end if;
  delete from public.chung_tu where id = p_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'DELETE', jsonb_build_object('ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'the', c.ban_ghi_id,
          'tong_tien', c.tong_tien), c.cong_ty_id, c.he_sinh_thai_id);
end $$;
revoke execute on function public.xoa_bao_gia_nhap(uuid) from public, anon;
grant execute on function public.xoa_bao_gia_nhap(uuid) to authenticated;

-- chung_tu_doi_tac (thân 192 của pkmax-bit + 599 chỉ chèn khối, đánh dấu /* 599 */ hoặc "-- 599"): hồ sơ khách chỉ hiện chứng từ của pháp nhân giữ hồ sơ
create or replace function public.chung_tu_doi_tac(p_doi_tac uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare d public.doi_tac; v jsonb;
begin
  select * into d from public.doi_tac where id = p_doi_tac;
  if not found or not public.xem_duoc_doi_tac(p_doi_tac) then return null; end if;
  if not public.co_quyen(d.cong_ty_id, 'crm.xem_nhay_cam') then return jsonb_build_object('xem_tien', false); end if;
  with the as (
    select b.id, b.so, m.ma module, public.co_quyen_ban_ghi(b.id, 'xem_nhay_cam') duoc
    from public.ban_ghi b join public.module m on m.id = b.module_id
    where b.doi_tac_id = p_doi_tac and exists (select 1 from public.chung_tu c where c.ban_ghi_id = b.id /* 599 */ and c.cong_ty_id = d.cong_ty_id )
  ), ct as (
    select c.*, the.so the_so, the.module, public.ma_chung_tu(c.loai, c.so, c.phien_ban) ma,
      coalesce((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id), 0) da_thu
    from public.chung_tu c join the on the.id = c.ban_ghi_id where the.duoc /* 599 */ and c.cong_ty_id = d.cong_ty_id 
  )
  select jsonb_build_object('xem_tien', true,
    'chung_tu', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'loai', loai, 'ma', ma, 'trang_thai', trang_thai, 'ngay', ngay, 'han', han,
        'het_han', public.bao_gia_het_han(loai, trang_thai, han), 'tong_tien', tong_tien, 'da_thu', da_thu,
        'con_no', case when loai = 'hoa_don' and trang_thai <> 'huy' then tong_tien - da_thu end,
        'ban_ghi_id', ban_ghi_id, 'the_so', the_so, 'module', module) order by ngay desc, loai, so desc, phien_ban desc) from ct), '[]'),
    'tong_hoa_don', coalesce((select sum(tong_tien) from ct where loai = 'hoa_don' and trang_thai <> 'huy'), 0),
    'da_thu', coalesce((select sum(da_thu) from ct where loai = 'hoa_don' and trang_thai <> 'huy'), 0),
    'an_the', (select count(*) from the where not duoc)) into v;
  v := v || jsonb_build_object('con_no', (v ->> 'tong_hoa_don')::numeric - (v ->> 'da_thu')::numeric);
  if jsonb_array_length(v -> 'chung_tu') > 0 then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'chung_tu', 'khach:' || p_doi_tac, 'XEM', d.cong_ty_id, d.he_sinh_thai_id);
  end if;
  return v;
end $$;
revoke execute on function public.chung_tu_doi_tac(uuid) from public, anon;
grant execute on function public.chung_tu_doi_tac(uuid) to authenticated;

-- ds_phat_sinh_ban_ghi (thân 483 của pkmax-bit + 599 chỉ chèn khối, đánh dấu /* 599 */ hoặc "-- 599"): phát sinh gắn hoá đơn công ty cũ: không hiện số tiền / hoá đơn (cờ hoa_don_cong_ty_cu), không cộng vào tổng có phí
create or replace function public.ds_phat_sinh_ban_ghi(p_ban_ghi uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_tien boolean;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  v_tien := public.co_quyen_ban_ghi(p_ban_ghi, 'xem_nhay_cam');
  if v_tien and exists (select 1 from public.ban_ghi_phat_sinh where ban_ghi_id = p_ban_ghi and co_phi) then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_phat_sinh', p_ban_ghi::text, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  end if;
  return jsonb_build_object(
    'ds', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'loai', p.loai_ten, 'co_phi', p.co_phi, 'ngay', p.ngay, 'ghi_chu', p.ghi_chu,
              'nguoi', nv.ho_ten, 'tao_luc', p.tao_luc, 'so_ngay_han', p.so_ngay_han, 'cho_khach', p.cho_khach)
            || case when v_tien /* 599 */ and (p.hoa_don_id is null or c.id is not null)  then jsonb_build_object('so_tien', p.so_tien, 'hoa_don', case when c.id is not null then jsonb_build_object(
                 'id', c.id, 'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'trang_thai', c.trang_thai,
                 'da_thu', coalesce((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id), 0)) end) /* 599 */ when v_tien then jsonb_build_object('hoa_don_cong_ty_cu', true)  else '{}' end
            order by p.ngay desc, p.tao_luc desc)
          from public.ban_ghi_phat_sinh p left join public.chung_tu c on c.id = p.hoa_don_id /* 599 */ and c.cong_ty_id = b.cong_ty_id  left join public.nhan_vien nv on nv.id = p.nguoi_tao
          where p.ban_ghi_id = p_ban_ghi), '[]'),
    'tong_co_phi', case when v_tien then coalesce((select sum(p.so_tien) from public.ban_ghi_phat_sinh p
                     left join public.chung_tu c on c.id = p.hoa_don_id /* 599 */ and c.cong_ty_id = b.cong_ty_id  where p.ban_ghi_id = p_ban_ghi and p.co_phi and not p.cho_khach /* 599 */ and (p.hoa_don_id is null or c.id is not null) 
                     and c.trang_thai is distinct from 'huy'), 0) end,
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(p_ban_ghi, 'sua'), 'chot', public.co_quyen_ban_ghi(p_ban_ghi, 'chot'), 'xem_tien', v_tien));
end $$;
revoke execute on function public.ds_phat_sinh_ban_ghi(uuid) from public, anon;
grant execute on function public.ds_phat_sinh_ban_ghi(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('599_chung_tu_theo_phap_nhan');

commit;
