-- Hoàn tác 056: bỏ chia pipeline Lead / Deal / Khách hàng của CRM.
--   Từ chối chạy nếu còn thẻ ở 4 giai đoạn 056 thêm (Chuyển Deal, Lead không phù hợp, Khách mới, Chăm sóc sau bán) — chuyển thẻ đi trước.
--   Giai đoạn quản trị tự thêm sau 056 vẫn giữ (chỉ mất nhom / cờ).
begin;

do $$ begin
  if exists (select 1 from public.ban_ghi b join public.module_buoc mb on mb.id = b.buoc_id join public.module m on m.id = mb.module_id
             where m.ma = 'crm' and mb.ten in ('Chuyển Deal', 'Lead không phù hợp', 'Khách mới', 'Chăm sóc sau bán')) then
    raise exception 'Còn thẻ ở giai đoạn do 056 thêm — chuyển thẻ sang giai đoạn khác rồi chạy lại';
  end if;
end $$;
delete from public.module_buoc mb using public.module m
where m.id = mb.module_id and m.ma = 'crm' and mb.ten in ('Chuyển Deal', 'Lead không phù hợp', 'Khách mới', 'Chăm sóc sau bán');
update public.module_buoc b set thu_tu = x.tt from (
  select id, row_number() over (partition by module_id order by thu_tu) tt from public.module_buoc
  where module_id in (select id from public.module where ma = 'crm')) x
where b.id = x.id and b.thu_tu <> x.tt;

delete from public.module_buoc_mau where module_ma = 'crm';
insert into public.module_buoc_mau (module_ma, ten, loai, thu_tu) values
  ('crm', 'Tiếp nhận', 'bat_dau', 1), ('crm', 'Tư vấn – khảo sát', 'thuong', 2), ('crm', 'Thiết kế – báo giá', 'thuong', 3),
  ('crm', 'Chốt hợp đồng', 'thang', 4), ('crm', 'Thua / huỷ', 'huy', 5);

-- thân hàm như trước 056
create or replace function public.chep_module_mau(p_hst uuid) returns void
language sql security definer set search_path = '' as $$
  insert into public.module (he_sinh_thai_id, ma, ten, mo_ta, mau, co_san, thu_tu, chuc_nang)
    select p_hst, ma, ten, mo_ta, mau, true, thu_tu, chuc_nang from public.module_mau on conflict do nothing;
  insert into public.module_buoc (module_id, he_sinh_thai_id, ten, loai, thu_tu)
    select m.id, p_hst, b.ten, b.loai, b.thu_tu
    from public.module_buoc_mau b join public.module m on m.he_sinh_thai_id = p_hst and m.ma = b.module_ma
    where not exists (select 1 from public.module_buoc x where x.module_id = m.id);
  insert into public.module_nguon (module_id, he_sinh_thai_id, ma, ten, thu_tu)
    select m.id, p_hst, n.ma, n.ten, n.thu_tu
    from public.module m cross join (values ('facebook', 'Facebook', 1), ('zalo', 'Zalo', 2), ('nhap_tay', 'Nhập tay', 3), ('khac', 'Khác', 4)) n(ma, ten, thu_tu)
    where m.he_sinh_thai_id = p_hst and m.ma in ('crm', 'marketing') on conflict do nothing;
$$;

create or replace function public.luu_module(
  p_hst uuid, p_id uuid, p_ten text, p_mo_ta text, p_mau text, p_buoc jsonb, p_dang_hoat_dong boolean default true
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid := p_id; v_b jsonb; v_i int := 0;
begin
  perform public.kiem_quan_tri_hst(p_hst);
  if jsonb_typeof(p_buoc) <> 'array' or jsonb_array_length(p_buoc) = 0 then raise exception 'Module cần ít nhất một giai đoạn'; end if;
  if jsonb_array_length(p_buoc) > 30 then raise exception 'Tối đa 30 giai đoạn'; end if;
  if (select count(*) from jsonb_array_elements(p_buoc) b where b ->> 'loai' = 'bat_dau') <> 1 then
    raise exception 'Cần đúng một giai đoạn bắt đầu';
  end if;
  if v_id is null then
    insert into public.module (he_sinh_thai_id, ma, ten, mo_ta, mau)
    values (p_hst, 'm_' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 10), p_ten, p_mo_ta, coalesce(p_mau, 'xanh'))
    returning id into v_id;
  else
    update public.module set ten = p_ten, mo_ta = p_mo_ta, mau = coalesce(p_mau, mau), dang_hoat_dong = p_dang_hoat_dong
    where id = v_id and he_sinh_thai_id = p_hst;
    if not found then raise exception 'Không có module này'; end if;
  end if;
  update public.module_buoc set dang_hoat_dong = false
  where module_id = v_id and id::text not in (select coalesce(b ->> 'id', '') from jsonb_array_elements(p_buoc) b);
  for v_b in select * from jsonb_array_elements(p_buoc) loop
    v_i := v_i + 1;
    if v_b ? 'id' then
      update public.module_buoc set ten = v_b ->> 'ten', loai = v_b ->> 'loai', thu_tu = v_i, dang_hoat_dong = true
      where id = (v_b ->> 'id')::uuid and module_id = v_id;
      if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
    else
      insert into public.module_buoc (module_id, he_sinh_thai_id, ten, loai, thu_tu)
      values (v_id, p_hst, v_b ->> 'ten', coalesce(v_b ->> 'loai', 'thuong'), v_i);
    end if;
  end loop;
  return v_id;
end $$;

create or replace function public.chuyen_buoc(p_id uuid, p_buoc uuid, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; d public.module_buoc;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'chuyen_buoc') then
    raise exception 'Không có quyền chuyển giai đoạn bản ghi này' using errcode = '42501';
  end if;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id and dang_hoat_dong;
  if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  if d.id = b.buoc_id then return; end if;
  if d.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để đưa vào giai đoạn %', d.ten using errcode = '42501';
  end if;
  if d.loai = 'huy' then
    if not public.co_quyen_ban_ghi(p_id, 'huy') then raise exception 'Cần quyền "Huỷ / thua"' using errcode = '42501'; end if;
    if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ / thua'; end if;
  end if;
  perform set_config('app.ly_do', coalesce(p_ly_do, ''), true);
  update public.ban_ghi set buoc_id = d.id, cap_nhat_luc = now(),
    ket_thuc_luc = case when d.loai in ('thang', 'huy') then now() end,
    han_chot = case when b.han_chot is null and d.han_ngay is not null
                    then (now() at time zone 'Asia/Ho_Chi_Minh')::date + d.han_ngay else b.han_chot end
  where id = p_id;
end $$;

alter table public.module_buoc drop constraint module_buoc_chuyen_sang_ck, drop constraint module_buoc_khach_ck,
  drop column nhom, drop column chuyen_sang;
alter table public.module_buoc_mau drop column nhom, drop column chuyen_sang;
alter table public.ban_ghi drop column chuyen_deal_luc, drop column chuyen_khach_luc;

delete from public.schema_migrations where ten = '056_crm_ba_pipeline';
commit;
