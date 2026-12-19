-- 645: ĐƠN CỦA CÔNG TY KHÁC VÀO CRM CỦA XƯỞNG TRƯỚC, XƯỞNG CHỐT ĐƠN MỚI SINH LỆNH SẢN XUẤT ("CRM hứa, ERP thực hiện").
--   Đặc tả: docs/modules/don-qua-crm-xuong.md [pkmax-bit 18/12 "Sửa mã luôn"].
--   Trước: deal công ty bán bấm "Bàn giao Sản xuất" sang xưởng công ty khác → thẻ Sản xuất sinh ngay ở xưởng; lời xưởng hứa với bên đặt
--   (giá sỉ, ngày giao) không ghi ở đâu. Nay, khi xưởng là công ty KHÁC với deal (công ty nào cũng có mục CRM — 020; không có công tắc,
--   pkmax-bit 18/12 "Bỏ công tắc"):
--     1. Bàn giao sang xưởng khác công ty → sinh THẺ ĐƠN ở CRM của xưởng (khách = công ty đặt; tiêu đề = mã đơn, KHÔNG tên / SĐT / địa chỉ /
--        mô tả khách lẻ; hạng mục giá 0 để xưởng ghi giá sỉ). tao_the_san_xuat trả null — deal chưa chuyển cột (như đường có nút duyệt).
--        Bàn giao lại khi đơn còn chờ = cập nhật đơn (ngày lắp, trường); hạng mục KHÔNG chép lại (xưởng có thể đã ghi giá).
--     2. Người CRM xưởng bấm nút "Lệnh sản xuất" trên thẻ đơn (gọi tao_the_san_xuat với thẻ đơn; nút = xác nhận đơn, không đòi thẻ tới
--        cột chốt; hộp "Bàn giao Sản xuất" cũ trên thẻ đơn cũng đi đường này) → thẻ Sản xuất sinh ra, VẪN nối từ deal gốc của
--        bên đặt (liên kết "tay:san_xuat" như cũ — cả chuỗi dự án của bên đặt chạy như trước); hạng mục chép từ thẻ đơn; người giữ deal được báo.
--     3. the_sx_cua_deal(thẻ đơn) trả lệnh sinh từ đơn → thẻ đơn vào được cột "Bàn giao Sản xuất", không sinh lệnh lần hai.
--   Xưởng cùng công ty với deal: không đổi gì. Công ty xưởng đã bị bỏ mục CRM (dat_cong_ty_module): không có nơi nhận đơn, thẻ sinh ngay như cũ.
--   Bảng mới don_dat_xuong: RLS bật, không policy — chỉ đọc / ghi qua hàm. Hàm mới: gui_don_dat_xuong, chep_hang_muc_khong_gia (nội bộ),
--   don_cho_xuong (hộp bàn giao đọc trạng thái đơn), don_cua_the (thẻ đơn: có hiện nút "Lệnh sản xuất" không). Thay thân: tao_the_san_xuat (thân 490), the_sx_cua_deal (thân 294).
--   Không sửa 5 hàm chung (chuyen_buoc, luong_den chỉ được gọi như cũ).
--   NỚI: người có quyền Bàn giao trên thẻ đơn (CRM xưởng) sinh được lệnh ở chính công ty mình và, qua the_sx_cua_deal, dùng được hộp
--   kế hoạch của lệnh đó. SIẾT: xưởng công ty khác không còn nhận lệnh khi CRM của xưởng chưa chốt đơn; thẻ đơn không mang dữ liệu khách lẻ.
--   Hoàn tác: 645_don_qua_crm_xuong_rollback.sql.
begin;

create table public.don_dat_xuong (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  deal_mua_id uuid not null references public.ban_ghi(id) on delete cascade,          -- deal của công ty đặt
  deal_ban_id uuid not null unique references public.ban_ghi(id) on delete cascade,   -- thẻ đơn ở CRM của xưởng
  du_lieu jsonb not null default '{}',                                                -- dữ liệu hộp bàn giao bên đặt gửi (trường, ưu tiên, đội)
  the_sx_id uuid references public.ban_ghi(id) on delete set null,                    -- lệnh sinh ra khi xưởng chốt đơn
  tao_luc timestamptz not null default now(),
  cap_nhat_luc timestamptz not null default now()
);
create index don_dat_xuong_mua_idx on public.don_dat_xuong (deal_mua_id);
create index don_dat_xuong_sx_idx on public.don_dat_xuong (the_sx_id) where the_sx_id is not null;
alter table public.don_dat_xuong enable row level security;
revoke all on table public.don_dat_xuong from public, anon, authenticated;

-- thân 294 + thẻ đơn (CRM xưởng) → lệnh sinh từ đơn
create or replace function public.the_sx_cua_deal(p_deal uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select coalesce(
    (select d.id from public.ban_ghi_lien_ket lk join public.ban_ghi d on d.id = lk.dich_id join public.module m on m.id = d.module_id
     where lk.nguon_id = p_deal and m.ma = 'san_xuat' and d.da_xoa_luc is null order by lk.tao_luc limit 1),
    (select x.id from public.don_dat_xuong o join public.ban_ghi x on x.id = o.the_sx_id where o.deal_ban_id = p_deal and x.da_xoa_luc is null))
$$;

-- Chép hạng mục KHÔNG giá từ một thẻ CRM sang thẻ khác: hoá đơn chính mới nhất chưa huỷ (bỏ hoá đơn phát sinh / giảm) → đơn hàng mới nhất
-- chưa huỷ → dòng hàng của thẻ (đúng thứ tự của 490). Hàm nội bộ.
create function public.chep_hang_muc_khong_gia(p_tu uuid, p_den uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_dh uuid;
begin
  select c.id into v_dh from public.chung_tu c where c.ban_ghi_id = p_tu and c.loai = 'hoa_don' and c.trang_thai <> 'huy'
    and not exists (select 1 from public.ban_ghi_phat_sinh p where p.hoa_don_id = c.id)
    and exists (select 1 from public.chung_tu_dong d where d.chung_tu_id = c.id)
  order by c.tao_luc desc limit 1;
  if v_dh is null then
    select c.id into v_dh from public.chung_tu c where c.ban_ghi_id = p_tu and c.loai = 'don_hang' and c.trang_thai <> 'huy' order by c.tao_luc desc limit 1;
  end if;
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
  select p_den, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.chung_tu_dong d where v_dh is not null and d.chung_tu_id = v_dh
  union all
  select p_den, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.ban_ghi_dong d where v_dh is null and d.ban_ghi_id = p_tu;
end $$;
revoke execute on function public.chep_hang_muc_khong_gia(uuid, uuid) from public, anon, authenticated;

-- Đơn đang chờ của một deal: chưa sinh lệnh (hoặc lệnh đã xoá), thẻ đơn còn sống và không ở cột huỷ. Hàm nội bộ.
create function public.don_dang_cho(p_deal uuid) returns public.don_dat_xuong
language sql stable security definer set search_path = '' as $$
  select o.* from public.don_dat_xuong o join public.ban_ghi y on y.id = o.deal_ban_id
  where o.deal_mua_id = p_deal and y.da_xoa_luc is null
    and not exists (select 1 from public.ban_ghi s where s.id = o.the_sx_id and s.da_xoa_luc is null)
    and not exists (select 1 from public.module_buoc g where g.id = y.buoc_id and g.loai = 'huy')
  order by o.tao_luc desc limit 1
$$;
revoke execute on function public.don_dang_cho(uuid) from public, anon, authenticated;

-- Gửi (hoặc cập nhật) đơn sang CRM của xưởng. Người gọi đã được tao_the_san_xuat kiểm quyền Bàn giao trên deal. Hàm nội bộ.
create function public.gui_don_dat_xuong(p_deal uuid, p_cong_ty uuid, p_crm uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; dd public.don_dat_xuong; x public.ban_ghi; v_ban public.cong_ty; v_buoc uuid; v_nguoi uuid[]; v_pt uuid;
        tv public.thanh_vien; v_kh uuid; v_tin text; n uuid;
begin
  select * into b from public.ban_ghi where id = p_deal;
  select * into v_ban from public.cong_ty where id = b.cong_ty_id;
  dd := public.don_dang_cho(p_deal);
  if dd.id is not null then
    update public.don_dat_xuong set du_lieu = p_du_lieu, cap_nhat_luc = now() where id = dd.id;
    update public.ban_ghi set ngay_lap = b.ngay_lap, gio_lap = b.gio_lap, so_ngay_lap = b.so_ngay_lap, cap_nhat_luc = now() where id = dd.deal_ban_id
    returning * into x;   -- tao_the_san_xuat đã chặn gửi sang xưởng khác khi đơn còn chờ
    v_tin := v_ban.ten || ' gửi lại đơn ' || public.nhan_ban_ghi(x) || coalesce(' — ngày lắp ' || to_char(b.ngay_lap, 'DD/MM/YYYY'), '') || '.';
    v_nguoi := case when x.phu_trach_id is not null then array[x.phu_trach_id] end;
  else
    -- cột nhận đơn: cột Deal đầu tiên của pipeline CRM xưởng; pipeline không chia Lead / Deal thì cột bắt đầu
    v_buoc := coalesce(
      (select g.id from public.module_buoc g where g.pipeline_id = public.pipeline_cua(p_crm, p_cong_ty, null) and g.dang_hoat_dong
         and g.nhom = 'deal' and g.loai <> 'huy' order by g.thu_tu limit 1),
      public.buoc_bat_dau(p_crm, p_cong_ty, null));
    if v_buoc is null then raise exception 'CRM của xưởng chưa có giai đoạn để nhận đơn'; end if;
    select array_agg(m.nhan_vien_id order by m.thu_tu) into v_nguoi from public.module_buoc_nguoi m
    where m.buoc_id = v_buoc and m.cong_ty_id = p_cong_ty and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = m.nhan_vien_id
      and t.cong_ty_id = p_cong_ty and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
    v_pt := v_nguoi[1];
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = p_cong_ty
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    -- khách của thẻ đơn = công ty đặt (xưởng coi công ty chị em như khách ngoài)
    -- shortcut: nhận ra theo tên công ty, đổi tên công ty thì sinh hồ sơ khách mới; cần chắc hơn thì thêm cột doi_tac.cong_ty_noi_bo_id
    select id into v_kh from public.doi_tac where cong_ty_id = p_cong_ty and loai = 'khach' and ten = v_ban.ten order by tao_luc limit 1;
    if v_kh is null then
      insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, nguon) values (b.he_sinh_thai_id, p_cong_ty, 'khach', v_ban.ten, 'noi_bo')
      returning id into v_kh;
    end if;
    perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || p_crm::text));
    insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, phong_ban_id, khu_vuc_id,
                                uu_tien, nguoi_tao, doi_tac_id, ngay_lap, gio_lap, so_ngay_lap, chuyen_deal_luc)
    values (b.he_sinh_thai_id, p_cong_ty, p_crm, v_buoc,
            coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = p_crm), 0) + 1,
            -- mã đơn chung hai bên: <mã công ty đặt>-<số deal>. Không tên, SĐT, địa chỉ, mô tả của khách lẻ.
            'Đơn ' || v_ban.ma || '-' || b.so || ' — ' || v_ban.ten,
            v_pt, case when v_pt is not null then tv.phong_ban_id end, tv.khu_vuc_id,
            coalesce(nullif(p_du_lieu ->> 'uu_tien', ''), b.uu_tien), coalesce(public.toi(), b.nguoi_tao), v_kh, b.ngay_lap, b.gio_lap, b.so_ngay_lap,
            case when (select nhom from public.module_buoc where id = v_buoc) in ('deal', 'khach') then now() end)
    returning * into x;
    perform public.chep_hang_muc_khong_gia(p_deal, x.id);
    insert into public.don_dat_xuong (he_sinh_thai_id, deal_mua_id, deal_ban_id, du_lieu) values (b.he_sinh_thai_id, p_deal, x.id, p_du_lieu);
    v_tin := 'Đơn đặt mới ' || public.nhan_ban_ghi(x) || coalesce(' — lắp ngày ' || to_char(b.ngay_lap, 'DD/MM/YYYY'), '')
      || '. Ghi giá rồi bấm "Lệnh sản xuất" để đưa xuống xưởng.';
  end if;
  -- chưa có ai nhận ở cột đó → người quản lý CRM của xưởng
  foreach n in array coalesce(v_nguoi, array(select public.nguoi_quan_ly_module(p_cong_ty, 'crm'))) loop
    perform public.gui_thong_bao(b.he_sinh_thai_id, n, v_tin, x.id);
  end loop;
  return x.id;
end $$;
revoke execute on function public.gui_don_dat_xuong(uuid, uuid, uuid, jsonb) from public, anon, authenticated;

-- Hộp bàn giao đọc: bên đặt — đơn đang ở đâu; xưởng (mở trên thẻ đơn) — lệnh theo ngày lắp của bên đặt. null = không có gì để báo.
-- Chỉ người bàn giao được thẻ đó.
create function public.don_cho_xuong(p_deal uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare dd public.don_dat_xuong; o public.don_dat_xuong; y public.ban_ghi;
begin
  if not public.co_quyen_ban_ghi(p_deal, 'ban_giao') or public.the_sx_cua_deal(p_deal) is not null then return null; end if;
  select * into o from public.don_dat_xuong where deal_ban_id = p_deal;
  if o.id is not null then   -- thẻ đơn ở CRM xưởng
    select * into y from public.ban_ghi where id = o.deal_mua_id;
    return 'Thẻ này là đơn của ' || (select ten from public.cong_ty where id = y.cong_ty_id) || ': lệnh sản xuất sinh tại công ty mình, theo ngày lắp bên đặt đã hẹn khách'
      || coalesce(' (' || to_char(y.ngay_lap, 'DD/MM/YYYY') || ')', '') || '. Ngày lắp nhập ở đây không dùng.';
  end if;
  dd := public.don_dang_cho(p_deal);
  if dd.id is not null then
    select * into y from public.ban_ghi where id = dd.deal_ban_id;
    return 'Đơn đã gửi sang CRM của ' || (select ten from public.cong_ty where id = y.cong_ty_id) || ' lúc '
      || to_char(dd.tao_luc at time zone 'Asia/Ho_Chi_Minh', 'HH24:MI DD/MM/YYYY') || ', đang chờ xưởng tạo lệnh sản xuất. Thẻ Sản xuất sinh khi xưởng bấm "Lệnh sản xuất"; bàn giao lại là cập nhật đơn.';
  end if;
  -- đơn gần nhất bị xưởng đưa vào cột huỷ
  select * into o from public.don_dat_xuong where deal_mua_id = p_deal and the_sx_id is null order by tao_luc desc limit 1;
  select * into y from public.ban_ghi where id = o.deal_ban_id and da_xoa_luc is null;
  if y.id is not null then
    return (select ten from public.cong_ty where id = y.cong_ty_id) || ' đã từ chối đơn gửi lúc '
      || to_char(o.tao_luc at time zone 'Asia/Ho_Chi_Minh', 'HH24:MI DD/MM/YYYY') || coalesce(': ' || nullif(trim(y.ly_do_ket_thuc), ''), '') || '. Bàn giao lại sẽ gửi đơn mới.';
  end if;
  return null;
end $$;
revoke execute on function public.don_cho_xuong(uuid) from public, anon;
grant execute on function public.don_cho_xuong(uuid) to authenticated;

-- Thẻ CRM này có phải đơn của công ty khác không → giao diện hiện nút "Lệnh sản xuất". null = thẻ thường, hoặc người gọi không bàn giao được thẻ.
create function public.don_cua_the(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare o public.don_dat_xuong; y public.ban_ghi;
begin
  if not public.co_quyen_ban_ghi(p_the, 'ban_giao') then return null; end if;
  select * into o from public.don_dat_xuong where deal_ban_id = p_the;
  if o.id is null then return null; end if;
  select * into y from public.ban_ghi where id = o.deal_mua_id;
  return jsonb_build_object('cong_ty_dat', (select ten from public.cong_ty where id = y.cong_ty_id), 'ngay_lap', y.ngay_lap,
    'co_lenh', public.the_sx_cua_deal(p_the) is not null);
end $$;
revoke execute on function public.don_cua_the(uuid) from public, anon;
grant execute on function public.don_cua_the(uuid) to authenticated;

-- Lệnh sinh từ đơn đã qua CRM của xưởng: không đổi xưởng tại chỗ (295 / 604 đổi cong_ty_id của thẻ Sản xuất) — đơn sẽ lệch khỏi lệnh.
create function public.don_dat_giu_xuong() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from public.don_dat_xuong o where o.the_sx_id = new.id) then
    raise exception 'Lệnh này sinh từ đơn đã qua CRM của xưởng — không đổi xưởng tại chỗ. Nhờ xưởng huỷ đơn rồi đặt xưởng khác.';
  end if;
  return new;
end $$;
revoke execute on function public.don_dat_giu_xuong() from public, anon, authenticated;
create trigger don_dat_giu_xuong before update of cong_ty_id on public.ban_ghi
  for each row when (old.cong_ty_id is distinct from new.cong_ty_id) execute function public.don_dat_giu_xuong();

-- thân 490 + đơn qua CRM của xưởng (các chỗ ghi "645")
CREATE OR REPLACE FUNCTION public.tao_the_san_xuat(p_deal uuid, p_cong_ty uuid DEFAULT NULL::uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_sx uuid; v_ct uuid; v_pb uuid; v_canh jsonb; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid;
        v_ngay date; v_gio time; v_so_ngay_lap int; v_truong jsonb; v_so_ngay int; v_dh uuid; v_nguoi uuid[]; n uuid; v_tay boolean := true;
        v_doi uuid[]; v_coc text; dd public.don_dat_xuong; v_goi uuid := p_deal; v_xn boolean := false; v_crm uuid;   -- 645
         v_ly_coc text := nullif(trim(coalesce(p_du_lieu ->> 'ly_do_coc', '')), ''); v_tin text;
begin
  select * into b from public.ban_ghi where id = p_deal for update;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Chỉ tạo thẻ Sản xuất từ thẻ CRM'; end if;
  if exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy') then raise exception 'Deal đã huỷ'; end if;
  if public.the_sx_cua_deal(p_deal) is not null then raise exception 'Deal này đã có thẻ Sản xuất'; end if;
  if p_du_lieu is null or jsonb_typeof(p_du_lieu) <> 'object' then raise exception 'Dữ liệu bàn giao không hợp lệ'; end if;
  -- 645: p_deal là ĐƠN ĐẶT XƯỞNG (thẻ CRM của xưởng, công ty bán gửi sang) → xưởng bấm "Lệnh sản xuất" = sinh lệnh cho deal gốc của bên đặt.
  --      Từ đây b / p_deal là deal của bên đặt; v_goi vẫn là thẻ đơn. Ngày / giờ / số ngày lắp theo deal bên đặt (lời hứa của họ với khách).
  select * into dd from public.don_dat_xuong where deal_ban_id = p_deal;
  if found then
    if p_cong_ty is not null and p_cong_ty <> b.cong_ty_id then raise exception 'Đơn đặt xưởng sản xuất tại công ty nhận đơn — không chọn xưởng khác'; end if;
    v_xn := true; v_ct := b.cong_ty_id;   -- bấm "Lệnh sản xuất" chính là xác nhận đơn: không đòi thẻ đơn tới cột chốt
    select * into b from public.ban_ghi where id = dd.deal_mua_id for update;
    if not found or b.da_xoa_luc is not null or exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy') then
      raise exception 'Deal của bên đặt đã huỷ hoặc đã xoá — không sinh lệnh sản xuất';
    end if;
    if public.the_sx_cua_deal(b.id) is not null then raise exception 'Deal của bên đặt đã có thẻ Sản xuất'; end if;
    p_deal := b.id;
    p_du_lieu := (dd.du_lieu - 'buoc_id') || (p_du_lieu - 'ngay_lap' - 'gio_lap' - 'so_ngay_lap' - 'ly_do_coc' - 'truong')
      || jsonb_build_object('truong', coalesce(dd.du_lieu -> 'truong', '{}') || coalesce(p_du_lieu -> 'truong', '{}'))
      || jsonb_strip_nulls(jsonb_build_object('ngay_lap', b.ngay_lap, 'gio_lap', to_char(b.gio_lap, 'HH24:MI'), 'so_ngay_lap', b.so_ngay_lap));
  else
    v_ct := coalesce(p_cong_ty, b.cong_ty_id);
  end if;
  select m.id into v_sx from public.module m
  join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = b.he_sinh_thai_id
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong;
  if v_sx is null then raise exception 'Công ty này chưa dùng module Sản xuất'; end if;
  begin
    v_ngay := nullif(p_du_lieu ->> 'ngay_lap', '')::date;
  exception when others then raise exception 'Ngày lắp không hợp lệ';
  end;
  -- 279: ngày lắp không ở quá khứ; giờ lắp + số ngày lắp (nhiều ngày liền)
  if v_ngay < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lắp % đã qua — chọn ngày từ hôm nay', to_char(v_ngay, 'DD/MM/YYYY'); end if;
  -- 280: quy định 7 ngày (QLCV1): kế hoạch ≥ 1 · gia công 2 · hoàn thiện 2 · giao hàng 1 · lắp → ngày lắp sớm nhất = hôm nay + 6
  if v_ngay < (now() at time zone 'Asia/Ho_Chi_Minh')::date + 6 then
    raise exception 'Quy định 7 ngày: ngày lắp sớm nhất % (kế hoạch ≥ 1 ngày · gia công 2 · hoàn thiện 2 · giao hàng 1) — lùi ngày lắp%', to_char((now() at time zone 'Asia/Ho_Chi_Minh')::date + 6, 'DD/MM/YYYY'),
      case when v_xn then ' (nhờ bên đặt gửi lại đơn với ngày lắp mới)' else '' end;   -- 645
  end if;
  begin
    v_gio := nullif(p_du_lieu ->> 'gio_lap', '')::time; v_so_ngay_lap := nullif(p_du_lieu ->> 'so_ngay_lap', '')::int;
  exception when others then raise exception 'Giờ / số ngày lắp không hợp lệ';
  end;
  if v_so_ngay_lap is not null and (v_so_ngay_lap < 1 or v_so_ngay_lap > 30) then raise exception 'Số ngày lắp 1–30'; end if;
  -- 281: đèn ưu tiên cho xưởng (QLCV1): Đỏ = cao, Xanh = thấp; trống = theo deal
  if nullif(p_du_lieu ->> 'uu_tien', '') not in ('thap', 'thuong', 'cao') then raise exception 'Mức ưu tiên không hợp lệ'; end if;
  -- 293: thành viên dự án CRM giữ lại (mảng id); không gửi = cả đội của xưởng
  if p_du_lieu ? 'thanh_vien' and jsonb_typeof(p_du_lieu -> 'thanh_vien') <> 'array' then raise exception 'Danh sách thành viên không hợp lệ'; end if;
  v_truong := public.chuan_truong(v_sx, '{}', coalesce(p_du_lieu -> 'truong', '{}'), true);
  -- 279: chỉ bàn giao khi deal đã chốt (hộp kéo vào cột có cờ gửi buoc_id — chuyen_buoc kiểm bước đó)
  if not v_xn and nullif(p_du_lieu ->> 'buoc_id', '') is null and not public.da_chot_de_ban_giao(p_deal) then
    raise exception 'Deal chưa chốt — bàn giao Sản xuất khi deal tới cột "%"', coalesce(public.cot_ban_giao(p_deal), 'Thắng');
  end if;
  -- 490 (#2): đợt đã tới hạn chưa thu đủ (thường là Cọc) → không chặn, bắt lý do; báo người xem tiền công ty bán + dòng thời gian deal
  v_coc := case when not v_xn then public.coc_chua_thu(p_deal) end;   -- 645: đã hỏi lúc bên đặt gửi đơn
  if v_coc is not null then
    if coalesce(length(v_ly_coc), 0) < 3 then
      raise exception 'Chưa thu cọc: % — vẫn bàn giao được, ghi lý do (từ 3 ký tự); người xem tiền của công ty được báo', v_coc;
    end if;
    if length(v_ly_coc) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
    v_tin := left('Bàn giao Sản xuất ' || public.nhan_ban_ghi(b) || ' khi ' || v_coc || '. Lý do: ' || v_ly_coc, 500);
    foreach n in array array(select public.nguoi_xem_tien_cong_ty(b.cong_ty_id)) loop
      continue when n is not distinct from public.toi();
      perform public.gui_thong_bao(b.he_sinh_thai_id, n, v_tin, p_deal);
    end loop;
    insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung) select p_deal, public.toi(), v_tin where public.toi() is not null;
  end if;

  -- 645 ("CRM hứa, ERP thực hiện"): xưởng là công ty KHÁC (công ty nào cũng có CRM — 020) → đơn vào CRM của xưởng trước; người CRM xưởng
  --      bấm "Lệnh sản xuất" mới sinh thẻ Sản xuất. Trả null như đường có nút duyệt: deal chưa chuyển cột.
  --      Công ty xưởng đã bị bỏ mục CRM (không có nơi nhận đơn): như cũ, thẻ sinh ngay.
  if not v_xn then
    dd := public.don_dang_cho(p_deal);
    if dd.id is not null and (select y.cong_ty_id from public.ban_ghi y where y.id = dd.deal_ban_id) <> v_ct then
      raise exception 'Đơn đang chờ % tạo lệnh sản xuất — nhờ xưởng đó huỷ đơn rồi mới bàn giao xưởng khác',
        (select c.ten from public.ban_ghi y join public.cong_ty c on c.id = y.cong_ty_id where y.id = dd.deal_ban_id);
    end if;
  end if;
  if not v_xn and v_ct <> b.cong_ty_id then
    select m.id into v_crm from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
    where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'crm' and m.dang_hoat_dong;
    if v_crm is not null then
      if v_ngay is not null then   -- deal giữ ngày lắp (lời hứa với khách) ngay lúc gửi đơn
        update public.ban_ghi set ngay_lap = v_ngay, gio_lap = coalesce(v_gio, gio_lap), so_ngay_lap = coalesce(v_so_ngay_lap, so_ngay_lap) where id = p_deal;
      end if;
      perform public.gui_don_dat_xuong(p_deal, v_ct, v_crm, p_du_lieu - 'buoc_id' - 'ly_do_coc');
      return null;
    end if;
  end if;

  -- Quy trình đang chạy có đường nối CRM → Sản xuất (cùng công ty): đi đúng đường đó (bản deal đã gắn trước, rồi bản phát hành mới nhất)
  if v_ct = b.cong_ty_id then
    select pb.id, c into v_pb, v_canh
    from public.luong l
    join lateral (select p.* from public.luong_phien_ban p where p.luong_id = l.id
                  order by (p.id = b.luong_phien_ban_id) desc, p.so desc limit 1) pb on true
    cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n1
    cross join lateral jsonb_array_elements(pb.do_thi -> 'canh') c
    cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n2
    where l.he_sinh_thai_id = b.he_sinh_thai_id and l.dang_hoat_dong
      and n1 ->> 'loai' = 'module' and n1 ->> 'module_id' = b.module_id::text
      and c ->> 'den' = n2 ->> 'id' and n2 ->> 'loai' = 'module' and n2 ->> 'module_id' = v_sx::text
      -- đường vào Sản xuất đi thẳng từ nút CRM, hoặc qua nút duyệt / thông báo / rẽ nhánh (nguồn vẫn là deal)
      and (c ->> 'tu' = n1 ->> 'id' or exists (select 1 from jsonb_array_elements(pb.do_thi -> 'nut') nt where nt ->> 'id' = c ->> 'tu' and nt ->> 'loai' <> 'module'))
    order by (pb.id = b.luong_phien_ban_id) desc, (c ->> 'tu' = n1 ->> 'id') desc, l.tao_luc
    limit 1;
  end if;
  if v_canh is not null then
    perform public.luong_den(p_deal, v_pb, v_canh);
    select dich_id into v_id from public.ban_ghi_lien_ket where nguon_id = p_deal and canh_id = v_canh ->> 'id';
    v_tay := false;
    if v_id is null then return null; end if;   -- đường có nút duyệt: thẻ sinh sau khi duyệt (deal chưa chuyển cột)
  end if;

  if v_tay then
    select * into tv from public.thanh_vien where nhan_vien_id = b.phu_trach_id and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    -- 466 (K13): Sale (phụ trách deal) không thành phụ trách thẻ xưởng, kể cả khi cùng công ty xưởng — chỉ dùng khu vực để chọn pipeline (111)
    -- 111: cột bắt đầu theo pipeline của công ty / khu vực thẻ Sản xuất (110)
    v_buoc := public.buoc_bat_dau(v_sx, v_ct, tv.khu_vuc_id);
    if v_buoc is null then raise exception 'Module Sản xuất chưa có giai đoạn bắt đầu'; end if;
    select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
    where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
      and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
    if v_nguoi is not null then
      v_pt := v_nguoi[1];
      select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
        and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    end if;
    select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
    perform pg_advisory_xact_lock(hashtext(v_ct::text || v_sx::text));
    insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                                han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, truong)
    values (b.he_sinh_thai_id, v_ct, v_sx, v_buoc,
            coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_sx), 0) + 1,
            b.tieu_de,
            -- khách thuộc công ty bán (FK doi_tac theo công ty): xưởng khác công ty không gắn hồ sơ khách, chỉ ghi tên + địa chỉ lắp (không SĐT)
            case when v_ct = b.cong_ty_id then b.mo_ta else nullif(concat_ws(E'\n\n',
              (select nullif(concat_ws(' — ', 'Khách: ' || d.ten, 'Địa chỉ lắp: ' || nullif(d.dia_chi, '')), '') from public.doi_tac d where d.id = b.doi_tac_id),
              b.mo_ta), '') end,
            -- 466 (K19): cột đầu không cài số ngày trước lắp → hạn cột = ngày hoàn thiện (lắp − 2, lùi ngày nghỉ); không còn chép hạn deal khi có ngày lắp
            v_pt, case when v_pt is not null then tv.phong_ban_id end, tv.khu_vuc_id,
            coalesce(v_ngay - v_so_ngay, public.lui_ve_ngay_lam(v_ct, v_ngay - 2), b.han_chot), b.uu_tien, coalesce(public.toi(), b.nguoi_tao),
            case when v_ct = b.cong_ty_id then b.doi_tac_id end,
            v_ngay, v_truong)
    returning id into v_id;
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
    on conflict do nothing;
    insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_deal, v_id, 'tay:san_xuat', null, 'tom_tat');
    foreach n in array (select coalesce(array_agg(distinct x), '{}') from unnest(coalesce(v_nguoi, '{}') || v_pt) x) loop
      continue when n is null;   -- như trước 260: người tự giao cho mình vẫn có thông báo (mở thẻ từ chuông)
      perform public.gui_thong_bao(b.he_sinh_thai_id, n,
        'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — từ ' || public.nhan_ban_ghi(b)
        || ' (' || (select ten from public.cong_ty where id = b.cong_ty_id) || '). Bấm "Tiếp nhận" khi xưởng nhận lệnh.', v_id);
    end loop;
    -- 466 (K13): cột đầu chưa có người mặc định → thẻ không phụ trách, báo quản đốc xưởng để giao người
    if v_pt is null then
      foreach n in array array(select public.nguoi_quan_ly_module(v_ct, 'san_xuat')) loop
        perform public.gui_thong_bao(b.he_sinh_thai_id, n,
          'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — từ ' || public.nhan_ban_ghi(b)
          || ' (' || (select ten from public.cong_ty where id = b.cong_ty_id) || ') chưa có người phụ trách: cột đầu chưa cài người mặc định. Giao người phụ trách để xưởng nhận lệnh.', v_id);
      end loop;
    end if;
  else
    -- luồng đã tạo thẻ: chỉ bổ sung ngày lắp + trường
    update public.ban_ghi set ngay_lap = v_ngay, truong = coalesce(truong, '{}') || v_truong where id = v_id;
  end if;
  if v_ngay is not null then
    update public.ban_ghi set ngay_lap = v_ngay, gio_lap = coalesce(v_gio, gio_lap), so_ngay_lap = coalesce(v_so_ngay_lap, so_ngay_lap) where id = p_deal;
  end if;
  -- 279: thẻ SX nhận giờ / số ngày lắp theo deal; 280: ngày hoàn thành SX = ngày lắp − 2 (hạn tổng xưởng, như QLCV1) nếu xưởng chưa xếp
  update public.ban_ghi x set gio_lap = d.gio_lap, so_ngay_lap = d.so_ngay_lap, ngay_xong_kh = coalesce(x.ngay_xong_kh, public.lui_ve_ngay_lam(x.cong_ty_id, x.ngay_lap - 2)),   -- 466: lùi ngày nghỉ
    uu_tien = coalesce(nullif(p_du_lieu ->> 'uu_tien', ''), x.uu_tien)   -- 281
  from public.ban_ghi d where d.id = p_deal and x.id = v_id;   -- deal giữ ngày lắp (lời hứa với khách)

  -- 293: đội thành viên dự án của xưởng (thẻ SX) → tham gia thẻ SX; chỉ người còn làm ở xưởng, CRM chỉ bỏ bớt được, không thêm người ngoài đội
  with moi as (
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select x.id, s.nhan_vien_id, 'tham_gia' from public.ban_ghi x join public.sx_thanh_vien s on s.cong_ty_id = x.cong_ty_id
    where x.id = v_id and s.nhan_vien_id is distinct from x.phu_trach_id
      and (not p_du_lieu ? 'thanh_vien' or p_du_lieu -> 'thanh_vien' ? s.nhan_vien_id::text)
      and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = s.nhan_vien_id and t.cong_ty_id = x.cong_ty_id
        and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
    on conflict do nothing returning nhan_vien_id)
  select array_agg(nhan_vien_id) into v_doi from moi;
  foreach n in array coalesce(v_doi, '{}') loop
    perform public.gui_thong_bao(b.he_sinh_thai_id, n,
      'Bạn được thêm vào dự án ' || public.nhan_ban_ghi(b) || ' — lệnh sản xuất ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || '.', v_id);
  end loop;

  -- 477: Sale (phụ trách deal) vai "Xem" trên thẻ Sản xuất CÙNG công ty với deal, khi Sale đang làm ở đó (trước 466 Sale là phụ trách);
  --      không thành phụ trách (466). Sau đội 293: Sale có trong đội thì giữ vai Tham gia. Thẻ công ty khác: không thêm (TRÌNH anh Hùng).
  if v_tay and v_ct = b.cong_ty_id then
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select v_id, b.phu_trach_id, 'theo_doi'
    where b.phu_trach_id is not null and b.phu_trach_id is distinct from v_pt
      and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = b.phu_trach_id and t.cong_ty_id = v_ct
                    and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
    on conflict do nothing;
  end if;

  -- Hạng mục cho xưởng. Giá = 0 (xưởng không thấy giá). 490 (#8): hoá đơn chính → đơn hàng → dòng hàng deal.
  -- 645: lệnh sinh từ đơn đặt thì chép từ THẺ ĐƠN ở CRM xưởng (điều xưởng đã hứa làm), không chép lại từ deal bên đặt.
  perform public.chep_hang_muc_khong_gia(v_goi, v_id);

  -- 268: phụ kiện / đá trong hạng mục (báo giá / đơn hàng) → yêu cầu mua cho xưởng, người mua hàng được báo
  perform public.yc_mua_tu_hang_muc(v_id, false);
  -- 490 (#6): yêu cầu tự tạo chưa có ngày cần → ngày hoàn thiện của xưởng (người mua biết hạn)
  update public.yeu_cau_vat_tu y set can_ngay = x.ngay_xong_kh, cap_nhat_luc = now() from public.ban_ghi x
  where x.id = v_id and y.ban_ghi_id = v_id and y.can_ngay is null and y.trang_thai = 'cho_mua' and x.ngay_xong_kh is not null;

  -- 645: xưởng vừa chốt đơn → ghi lệnh vào đơn (the_sx_cua_deal của thẻ đơn trả lệnh này), báo người giữ deal bên đặt
  if v_xn then
    update public.don_dat_xuong set the_sx_id = v_id, cap_nhat_luc = now() where id = dd.id;
    if b.phu_trach_id is not null then
      perform public.gui_thong_bao(b.he_sinh_thai_id, b.phu_trach_id,
        (select ten from public.cong_ty where id = v_ct) || ' đã xác nhận đơn — lệnh sản xuất đã tạo cho ' || public.nhan_ban_ghi(b) || '.'
        || case when not public.da_chot_de_ban_giao(p_deal) and public.cot_ban_giao(p_deal) is not null
                then ' Kéo deal vào cột "' || public.cot_ban_giao(p_deal) || '".' else '' end, p_deal);
    end if;
  end if;
  if nullif(p_du_lieu ->> 'buoc_id', '') is not null then
    perform public.chuyen_buoc(v_goi, (p_du_lieu ->> 'buoc_id')::uuid, null);   -- 645: v_goi = thẻ người gọi kéo (deal, hoặc thẻ đơn của xưởng)
  end if;
  perform public.dong_bo_lich_hen_ke_hoach(p_deal);   -- 279
  return v_id;
end $function$;

insert into public.schema_migrations (ten) values ('645_don_qua_crm_xuong');
commit;
