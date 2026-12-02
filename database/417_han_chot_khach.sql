-- 417: HẠN CHỐT CỦA KHÁCH (chức năng 3.8 — docs/nghien-cuu/reports/Chức năng quản lý dự án ERP.md).
--   Trên deal: danh sách mốc khách phải chốt (màu cánh, mặt đá, hệ nhôm, kính, duyệt bản vẽ / phát sinh…) — nội dung, hạn, đã chốt chưa.
--   · ds_han_chot_khach(deal): người xem được deal. luu_han_chot_khach / xoa_han_chot_khach: người sửa được deal.
--   · nhac_han_chot_khach() (thợ chạy nền, service_role): mốc chưa chốt đã quá hạn → báo phụ trách deal, mỗi mốc một lần cho mỗi hạn
--     (đổi hạn thì nhắc lại). Hàm riêng, không đụng nhac_han_crm.
--   · Giao diện dùng mốc quá hạn / chốt trễ làm gợi ý lý do khi chọn bên gây trễ "Khách" (gia hạn deal, dời ngày lắp).
--   Chỉ thẻ CRM, chỉ người của deal — không mở cho công ty khác. Bảng chỉ qua hàm (RLS bật, không policy).
--   Hoàn tác: 417_han_chot_khach_rollback.sql.
begin;

create table public.han_chot_khach (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id) on delete cascade,
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  noi_dung text not null check (length(noi_dung) between 2 and 200),
  han date not null,
  xong_luc timestamptz,
  nguoi_tao uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default now(),
  da_nhac date   -- hạn đã nhắc phụ trách deal (khác hạn hiện tại thì nhắc lại)
);
create index han_chot_khach_the on public.han_chot_khach (ban_ghi_id);
create index han_chot_khach_mo on public.han_chot_khach (han) where xong_luc is null;
alter table public.han_chot_khach enable row level security;
revoke all on public.han_chot_khach from public, anon, authenticated;

create function public.ds_han_chot_khach(p_deal uuid) returns table (id uuid, noi_dung text, han date, xong_luc timestamptz, qua_han boolean, tre boolean)
language plpgsql stable security definer set search_path to '' as $function$
declare v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if not public.co_quyen_ban_ghi(p_deal, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  return query select h.id, h.noi_dung, h.han, h.xong_luc, h.xong_luc is null and h.han < v_hom,
    (h.xong_luc at time zone 'Asia/Ho_Chi_Minh')::date > h.han   -- chốt trễ (đã chốt sau hạn)
  from public.han_chot_khach h where h.ban_ghi_id = p_deal order by h.xong_luc is not null, h.han, h.tao_luc;
end $function$;

-- p_id null = thêm mốc; có p_id = sửa (nội dung / hạn null thì giữ). p_xong: true đánh dấu khách đã chốt, false bỏ đánh dấu, null giữ.
create function public.luu_han_chot_khach(p_deal uuid, p_id uuid, p_noi_dung text, p_han date, p_xong boolean) returns uuid
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; v_nd text := nullif(trim(coalesce(p_noi_dung, '')), ''); v_id uuid;
begin
  select * into b from public.ban_ghi where id = p_deal and da_xoa_luc is null;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'sua') then raise exception 'Không có quyền sửa thẻ này' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Hạn chốt của khách đặt ở deal'; end if;
  if length(v_nd) not between 2 and 200 then raise exception 'Nội dung khách cần chốt 2–200 ký tự'; end if;
  if p_id is null then
    if v_nd is null then raise exception 'Ghi khách cần chốt gì'; end if;
    if p_han is null then raise exception 'Chọn hạn khách phải chốt'; end if;
    insert into public.han_chot_khach (he_sinh_thai_id, ban_ghi_id, noi_dung, han, xong_luc, nguoi_tao)
    values (b.he_sinh_thai_id, p_deal, v_nd, p_han, case when p_xong then now() end, public.toi()) returning id into v_id;
  else
    update public.han_chot_khach set noi_dung = coalesce(v_nd, noi_dung), han = coalesce(p_han, han),
      xong_luc = case when p_xong is null then xong_luc when p_xong then coalesce(xong_luc, now()) end
    where id = p_id and ban_ghi_id = p_deal returning id into v_id;
    if v_id is null then raise exception 'Không tìm thấy mốc này'; end if;
  end if;
  return v_id;
end $function$;

create function public.xoa_han_chot_khach(p_id uuid) returns void
language plpgsql security definer set search_path to '' as $function$
declare v_deal uuid;
begin
  select ban_ghi_id into v_deal from public.han_chot_khach where id = p_id;
  if v_deal is null or not public.co_quyen_ban_ghi(v_deal, 'sua') then raise exception 'Không có quyền sửa thẻ này' using errcode = '42501'; end if;
  delete from public.han_chot_khach where id = p_id;
end $function$;

create function public.nhac_han_chot_khach() returns int
language plpgsql security definer set search_path to '' as $function$
declare v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_so int := 0; r record;
begin
  for r in
    update public.han_chot_khach h set da_nhac = h.han
    from public.ban_ghi b
    where b.id = h.ban_ghi_id and h.xong_luc is null and h.han < v_hom and h.da_nhac is distinct from h.han
      and b.da_xoa_luc is null and b.phu_trach_id is not null
      and not exists (select 1 from public.module_buoc mb where mb.id = b.buoc_id and mb.loai = 'huy')
    returning h.he_sinh_thai_id, h.noi_dung, h.han, b.id, b.phu_trach_id
  loop
    perform public.gui_thong_bao(r.he_sinh_thai_id, r.phu_trach_id, left('Khách chưa chốt "' || r.noi_dung || '" — quá hạn ' || to_char(r.han, 'DD/MM/YYYY') || ': '
      || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = r.id)) || '. Gia hạn vì việc này thì chọn bên gây trễ "Khách".', 500), r.id);
    v_so := v_so + 1;
  end loop;
  return v_so;
end $function$;

revoke execute on function public.ds_han_chot_khach(uuid), public.luu_han_chot_khach(uuid, uuid, text, date, boolean), public.xoa_han_chot_khach(uuid) from public, anon;
grant execute on function public.ds_han_chot_khach(uuid), public.luu_han_chot_khach(uuid, uuid, text, date, boolean), public.xoa_han_chot_khach(uuid) to authenticated;
revoke execute on function public.nhac_han_chot_khach() from public, anon, authenticated;
grant execute on function public.nhac_han_chot_khach() to service_role;

commit;
