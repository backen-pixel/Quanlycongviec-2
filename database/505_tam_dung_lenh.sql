-- 505: TẠM DỪNG LỆNH — thẻ Sản xuất / Lắp đặt CÙNG CÔNG TY với deal (danh-muc.md C-14, Đợt 1 "làm được ngay"; X-05 + K-12 + S-06).
--   Trước: chỉ deal xoá / Thua-huỷ mới khoá thẻ con (468). Chờ cọc, khách hoãn, khách bớt, khách báo huỷ: không có cách dừng xưởng, đội lắp.
--   Nay: trên deal, người sửa được deal (Sale / quản lý bán) bấm "Tạm dừng lệnh" + lý do (chờ cọc · khách hoãn · khách bớt hạng mục · khách báo huỷ)
--   + ghi chú; "Mở lại" bắt lý do (≥ 3 ký tự). Bảng tam_dung_lenh giữ lịch sử (mỗi deal tối đa một lần đang dừng).
--   Khi đang dừng, thẻ Sản xuất / Lắp đặt CÙNG CÔNG TY trỏ về deal (the_deal_goc) chịu đúng khoá của 468:
--     the_khoa_do_deal(thẻ) trả thêm 'tam_dung' (xoá / huỷ đứng trước) → không chuyển cột (trừ sang Huỷ), không thêm / mua vật tư;
--     yêu cầu vật tư "chờ mua" → "tạm dừng"; mở lại thì về "chờ mua" (trừ khi deal vẫn huỷ / xoá).
--   Báo: phụ trách thẻ + quản đốc xưởng (vai quan_doc_xuong, thẻ SX) / điều phối (vai dieu_phoi_vc, thẻ Lắp đặt); thẻ chưa phụ trách thêm
--     quản lý phần đó (nguoi_quan_ly_module 466); người mua (thu_mua.tao) khi có vật tư đổi trạng thái. Tin không số tiền. Không báo chính mình.
--   Thay thân (chép từ 468): the_khoa_do_deal, chan_the_khoa_chuyen_cot, chan_vat_tu_the_khoa (câu lỗi riêng cho tạm dừng; câu cũ giữ nguyên),
--     khoa_the_khi_deal_dung (deal mở lại từ huỷ mà vẫn đang tạm dừng thì KHÔNG trả vật tư về chờ mua).
--   KHÔNG đụng thẻ ở công ty khác (TRÌNH anh Hùng, phiếu 1.5). "Chờ cọc chỉ kế toán gỡ" chưa làm: vai Kế toán chưa có (C-01, TRÌNH).
--   Nhắc Sale khi dừng quá 7 ngày: chưa làm. 492 (thu mua) vẫn báo câu "Deal gốc đã huỷ / bị xoá" khi thẻ tạm dừng — vẫn chặn đúng, chỉ câu chưa sát.
--   SIẾT (thêm khoá, thêm tin; không ai thấy thêm gì ngoài thẻ mình đã thấy). Không sửa 5 hàm chung, chuyen_buoc, gui_thong_bao, hàm tiền / cổng.
--   Hoàn tác: 505_tam_dung_lenh_rollback.sql.
begin;

create table public.tam_dung_lenh (
  id uuid primary key default gen_random_uuid(),
  deal_id uuid not null references public.ban_ghi(id) on delete cascade,
  ly_do text not null check (ly_do in ('cho_coc', 'khach_hoan', 'bot', 'huy')),
  ghi_chu text check (length(ghi_chu) <= 500),
  dung_boi uuid references public.nhan_vien(id),
  dung_luc timestamptz not null default now(),
  mo_luc timestamptz,
  mo_boi uuid references public.nhan_vien(id),
  ly_do_mo text check (length(ly_do_mo) between 3 and 500),
  check (mo_luc is null or ly_do_mo is not null)
);
create unique index tam_dung_lenh_dang on public.tam_dung_lenh (deal_id) where mo_luc is null;
alter table public.tam_dung_lenh enable row level security;
revoke all on public.tam_dung_lenh from public, anon, authenticated;   -- chỉ đọc / ghi qua hàm

create function public.ten_ly_do_dung(p text) returns text language sql immutable set search_path = '' as $$
  select case p when 'cho_coc' then 'Chờ cọc' when 'khach_hoan' then 'Khách hoãn' when 'bot' then 'Khách bớt hạng mục' when 'huy' then 'Khách báo huỷ' end
$$;

-- null = không khoá; 'xoa' / 'huy' = deal gốc CÙNG CÔNG TY bị xoá / ở cột huỷ (468); 'tam_dung' = deal đang tạm dừng lệnh (505). Hàm nội bộ.
create or replace function public.the_khoa_do_deal(p_the uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare x public.ban_ghi; d public.ban_ghi;
begin
  select * into x from public.ban_ghi where id = p_the;
  if not found or (select ma from public.module where id = x.module_id) not in ('san_xuat', 'ldvc') then return null; end if;
  select * into d from public.ban_ghi where id = public.the_deal_goc(p_the);
  if not found or d.cong_ty_id <> x.cong_ty_id then return null; end if;
  return case when d.da_xoa_luc is not null then 'xoa'
              when exists (select 1 from public.module_buoc where id = d.buoc_id and loai = 'huy') then 'huy'
              when exists (select 1 from public.tam_dung_lenh where deal_id = d.id and mo_luc is null) then 'tam_dung' end;
end $$;
revoke execute on function public.the_khoa_do_deal(uuid) from public, anon, authenticated;

create or replace function public.chan_the_khoa_chuyen_cot() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v text := public.the_khoa_do_deal(new.id);
begin
  if v is not null and not exists (select 1 from public.module_buoc where id = new.buoc_id and loai = 'huy') then
    if v = 'tam_dung' then
      raise exception 'Lệnh đang tạm dừng (%) — chỉ chuyển được sang cột Huỷ. Hỏi Sale mở lại lệnh nếu làm tiếp',
        (select public.ten_ly_do_dung(t.ly_do) from public.tam_dung_lenh t where t.deal_id = public.the_deal_goc(new.id) and t.mo_luc is null);
    end if;
    raise exception 'Deal gốc đã % — thẻ đang khoá: chỉ chuyển được sang cột Huỷ. Hỏi Sale mở lại deal nếu vẫn làm tiếp',
      case v when 'xoa' then 'bị xoá' else 'Thua / huỷ' end;
  end if;
  return new;
end $$;

create or replace function public.chan_vat_tu_the_khoa() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v text := public.the_khoa_do_deal(new.ban_ghi_id);
begin
  if v = 'tam_dung' then raise exception 'Lệnh đang tạm dừng — không tạo yêu cầu vật tư. Hỏi Sale mở lại lệnh'; end if;
  if v is not null then
    raise exception 'Deal gốc đã huỷ / bị xoá — thẻ đang khoá, không tạo yêu cầu vật tư';
  end if;
  return new;
end $$;

-- Deal dừng (xoá / sang huỷ) hoặc chạy lại (khôi phục / ra khỏi huỷ): thẻ con cùng công ty (thân 468; 505: đang tạm dừng thì không trả vật tư về chờ mua)
create or replace function public.khoa_the_khi_deal_dung() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_dung boolean; v_dung_cu boolean; r record; n uuid; v_so int; v_dat int; v_nhan text;
begin
  if (select ma from public.module where id = new.module_id) <> 'crm' then return null; end if;
  v_dung := new.da_xoa_luc is not null or exists (select 1 from public.module_buoc where id = new.buoc_id and loai = 'huy');
  v_dung_cu := old.da_xoa_luc is not null or exists (select 1 from public.module_buoc where id = old.buoc_id and loai = 'huy');
  if v_dung = v_dung_cu then return null; end if;
  v_nhan := 'Deal gốc ' || public.nhan_ban_ghi(new) || case when not v_dung then ' đã mở lại'
    when new.da_xoa_luc is not null then ' đã bị xoá' else ' đã chuyển Thua / huỷ' end;
  for r in
    with recursive c(id, sau) as (
      select new.id, 0
      union all
      select lk.dich_id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id where c.sau < 4)
    select distinct x.id, x.he_sinh_thai_id, x.cong_ty_id, x.phu_trach_id, x.so, mx.ma
    from c join public.ban_ghi x on x.id = c.id join public.module mx on mx.id = x.module_id
    where c.sau > 0 and mx.ma in ('san_xuat', 'ldvc') and x.cong_ty_id = new.cong_ty_id
      and x.ket_thuc_luc is null and x.da_xoa_luc is null and public.the_deal_goc(x.id) = new.id
  loop
    if v_dung then
      if r.phu_trach_id is null then
        for n in select public.nguoi_quan_ly_module(r.cong_ty_id, r.ma) loop
          continue when n is not distinct from public.toi();
          perform public.gui_thong_bao(r.he_sinh_thai_id, n, left(v_nhan || ' — ' || case r.ma when 'san_xuat' then 'lệnh sản xuất' else 'lệnh lắp' end
            || ' #' || r.so || ' chưa có người phụ trách, đang khoá (chỉ chuyển được sang Huỷ). Hỏi Sale trước khi làm tiếp.', 500), r.id);
        end loop;
      end if;
      update public.yeu_cau_vat_tu set trang_thai = 'tam_dung', cap_nhat_luc = now() where ban_ghi_id = r.id and trang_thai = 'cho_mua';
      get diagnostics v_so = row_count;
      select count(*) into v_dat from public.yeu_cau_vat_tu where ban_ghi_id = r.id and trang_thai = 'da_dat';
    else
      v_so := 0;
      if not exists (select 1 from public.tam_dung_lenh where deal_id = new.id and mo_luc is null) then   -- 505
        update public.yeu_cau_vat_tu set trang_thai = 'cho_mua', cap_nhat_luc = now() where ban_ghi_id = r.id and trang_thai = 'tam_dung';
        get diagnostics v_so = row_count;
      end if;
      v_dat := 0;
    end if;
    if v_so + v_dat > 0 then
      for n in select public.nguoi_co_quyen(r.cong_ty_id, 'thu_mua.tao') loop
        continue when n is not distinct from public.toi();
        perform public.gui_thong_bao(r.he_sinh_thai_id, n, left(v_nhan || ' — ' || case when not v_dung then v_so || ' yêu cầu vật tư của lệnh #' || r.so || ' chờ mua lại'
          else concat_ws('; ', case when v_so > 0 then 'tạm dừng ' || v_so || ' yêu cầu vật tư chưa mua của lệnh #' || r.so end,
                         case when v_dat > 0 then v_dat || ' yêu cầu đã đặt mua — xem lại đơn mua với nhà cung cấp' end) end || '.', 500), r.id);
      end loop;
    end if;
  end loop;
  return null;
end $$;
revoke execute on function public.chan_the_khoa_chuyen_cot(), public.chan_vat_tu_the_khoa(), public.khoa_the_khi_deal_dung()
  from public, anon, authenticated;

-- Thẻ Sản xuất / Lắp đặt đang làm, CÙNG CÔNG TY, trỏ về deal (cùng đường đi như 468). Nội bộ.
create function public.the_lenh_cua_deal(p_deal uuid)
returns table (id uuid, he_sinh_thai_id uuid, cong_ty_id uuid, phu_trach_id uuid, so int, ma text)
language sql stable security definer set search_path = '' as $$
  with recursive c(id, sau) as (
    select p_deal, 0
    union all
    select lk.dich_id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id where c.sau < 4)
  select distinct x.id, x.he_sinh_thai_id, x.cong_ty_id, x.phu_trach_id, x.so, mx.ma
  from c join public.ban_ghi x on x.id = c.id join public.module mx on mx.id = x.module_id
  where c.sau > 0 and mx.ma in ('san_xuat', 'ldvc') and x.cong_ty_id = (select d.cong_ty_id from public.ban_ghi d where d.id = p_deal)
    and x.ket_thuc_luc is null and x.da_xoa_luc is null and public.the_deal_goc(x.id) = p_deal
$$;

-- Dừng / mở lại: đổi trạng thái vật tư, báo phụ trách + quản đốc / điều phối (+ người mua khi vật tư đổi). Nội bộ.
create function public.bao_tam_dung_lenh(d public.ban_ghi, p_dung boolean, p_chu text) returns void
language plpgsql security definer set search_path = '' as $$
declare r record; n uuid; v_so int; v_dat int;
begin
  for r in select * from public.the_lenh_cua_deal(d.id) loop
    v_so := 0; v_dat := 0;
    if p_dung then
      update public.yeu_cau_vat_tu set trang_thai = 'tam_dung', cap_nhat_luc = now() where ban_ghi_id = r.id and trang_thai = 'cho_mua';
      get diagnostics v_so = row_count;
      select count(*) into v_dat from public.yeu_cau_vat_tu where ban_ghi_id = r.id and trang_thai = 'da_dat';
    elsif public.the_khoa_do_deal(r.id) is null then   -- deal vẫn huỷ / xoá thì vật tư vẫn dừng (468)
      update public.yeu_cau_vat_tu set trang_thai = 'cho_mua', cap_nhat_luc = now() where ban_ghi_id = r.id and trang_thai = 'tam_dung';
      get diagnostics v_so = row_count;
    end if;
    for n in
      select distinct s.nv from (
        select r.phu_trach_id nv
        union all select v from public.nguoi_theo_vai(r.cong_ty_id, case r.ma when 'san_xuat' then 'quan_doc_xuong' else 'dieu_phoi_vc' end) v
        union all select v from public.nguoi_quan_ly_module(r.cong_ty_id, r.ma) v where r.phu_trach_id is null) s
      where s.nv is not null and s.nv is distinct from public.toi()
    loop
      perform public.gui_thong_bao(r.he_sinh_thai_id, n, left(p_chu || ' — ' || case r.ma when 'san_xuat' then 'lệnh sản xuất' else 'lệnh lắp' end || ' #' || r.so
        || case when p_dung then ': dừng làm, không chuyển cột, không thêm vật tư tới khi Sale mở lại.' else ': làm tiếp được.' end, 500), r.id);
    end loop;
    if v_so + v_dat > 0 then
      for n in select public.nguoi_co_quyen(r.cong_ty_id, 'thu_mua.tao') loop
        continue when n is not distinct from public.toi();
        perform public.gui_thong_bao(r.he_sinh_thai_id, n, left(p_chu || ' — ' || case when not p_dung then v_so || ' yêu cầu vật tư của lệnh #' || r.so || ' chờ mua lại'
          else concat_ws('; ', case when v_so > 0 then 'tạm dừng ' || v_so || ' yêu cầu vật tư chưa mua của lệnh #' || r.so end,
                         case when v_dat > 0 then v_dat || ' yêu cầu đã đặt mua — xem lại đơn mua với nhà cung cấp' end) end || '.', 500), r.id);
      end loop;
    end if;
  end loop;
end $$;

-- Quyền dùng chung cho dừng / mở lại: sửa được deal, không phải thành viên chéo công ty (282).
create function public.deal_cho_tam_dung(p_deal uuid) returns public.ban_ghi
language plpgsql security definer set search_path = '' as $$
declare d public.ban_ghi;
begin
  select * into d from public.ban_ghi where id = p_deal for update;
  if not found or d.da_xoa_luc is not null or not public.co_quyen_ban_ghi(p_deal, 'sua') or public.toi_la_thanh_vien_cheo(p_deal) then
    raise exception 'Cần quyền sửa deal để tạm dừng / mở lại lệnh' using errcode = '42501';
  end if;
  if (select ma from public.module where id = d.module_id) <> 'crm' then raise exception 'Tạm dừng lệnh bấm ở deal'; end if;
  return d;
end $$;

create function public.tam_dung_lenh(p_deal uuid, p_ly_do text, p_ghi_chu text default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare d public.ban_ghi := public.deal_cho_tam_dung(p_deal); v_ghi text := nullif(trim(coalesce(p_ghi_chu, '')), ''); v_id uuid;
begin
  if exists (select 1 from public.module_buoc where id = d.buoc_id and loai = 'huy') then raise exception 'Deal đã Thua / huỷ — lệnh đã khoá sẵn'; end if;
  if p_ly_do is null or p_ly_do not in ('cho_coc', 'khach_hoan', 'bot', 'huy') then raise exception 'Chọn lý do tạm dừng'; end if;
  if length(v_ghi) > 500 then raise exception 'Ghi chú tối đa 500 ký tự'; end if;
  if exists (select 1 from public.tam_dung_lenh where deal_id = d.id and mo_luc is null) then raise exception 'Lệnh của deal này đang tạm dừng'; end if;
  insert into public.tam_dung_lenh (deal_id, ly_do, ghi_chu, dung_boi) values (d.id, p_ly_do, v_ghi, public.toi()) returning id into v_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'tam_dung_lenh', d.id::text, 'INSERT', null, jsonb_build_object('id', v_id, 'ly_do', p_ly_do, 'ghi_chu', v_ghi), d.cong_ty_id, d.he_sinh_thai_id);
  perform public.bao_tam_dung_lenh(d, true, 'Tạm dừng ' || public.nhan_ban_ghi(d) || ': ' || public.ten_ly_do_dung(p_ly_do) || coalesce(' (' || v_ghi || ')', ''));
  return v_id;
end $$;

create function public.mo_lai_lenh(p_deal uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare d public.ban_ghi := public.deal_cho_tam_dung(p_deal); t public.tam_dung_lenh; v text := trim(coalesce(p_ly_do, ''));
begin
  select * into t from public.tam_dung_lenh where deal_id = d.id and mo_luc is null for update;
  if not found then raise exception 'Lệnh của deal này không tạm dừng'; end if;
  if length(v) < 3 then raise exception 'Ghi lý do mở lại (ít nhất 3 ký tự)'; end if;
  if length(v) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  update public.tam_dung_lenh set mo_luc = now(), mo_boi = public.toi(), ly_do_mo = v where id = t.id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'tam_dung_lenh', d.id::text, 'UPDATE', jsonb_build_object('id', t.id, 'ly_do', t.ly_do), jsonb_build_object('id', t.id, 'mo_lai', v),
          d.cong_ty_id, d.he_sinh_thai_id);
  perform public.bao_tam_dung_lenh(d, false, 'Mở lại ' || public.nhan_ban_ghi(d) || ' (đã dừng: ' || public.ten_ly_do_dung(t.ly_do) || ') — ' || v);
end $$;

revoke execute on function public.the_lenh_cua_deal(uuid), public.bao_tam_dung_lenh(public.ban_ghi, boolean, text), public.deal_cho_tam_dung(uuid)
  from public, anon, authenticated;
revoke execute on function public.tam_dung_lenh(uuid, text, text), public.mo_lai_lenh(uuid, text) from public, anon;
grant execute on function public.tam_dung_lenh(uuid, text, text), public.mo_lai_lenh(uuid, text) to authenticated;

commit;
