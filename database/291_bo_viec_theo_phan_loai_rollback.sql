-- Hoàn tác 291: bộ có phân loại thôi tự động (về bộ gắn tay mọi loại), bỏ cột phan_loai; bo_hop_the / bo_tu_dong như 237, luu_viec_bo như 240.
begin;
update public.module_viec_bo set mac_dinh = false where phan_loai is not null and mac_dinh;
drop index public.module_viec_bo_mac_dinh;
alter table public.module_viec_bo drop column phan_loai;
create unique index module_viec_bo_mac_dinh on public.module_viec_bo
  (module_id, loai, coalesce(cong_ty_id, '00000000-0000-0000-0000-000000000000'), coalesce(khu_vuc_id, '00000000-0000-0000-0000-000000000000')) where mac_dinh;

create or replace function public.bo_hop_the(p_bo uuid, p_ban_ghi uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.module_viec_bo x join public.ban_ghi b on b.module_id = x.module_id
    where x.id = p_bo and b.id = p_ban_ghi
      and (x.cong_ty_id is null or (x.cong_ty_id = b.cong_ty_id and (x.khu_vuc_id is null or x.khu_vuc_id = b.khu_vuc_id))));
$$;
-- bộ tự động của thẻ cho một loại: khu vực > công ty > dùng chung
create or replace function public.bo_tu_dong(p_ban_ghi uuid, p_loai text) returns uuid
language sql stable security definer set search_path = '' as $$
  select x.id from public.module_viec_bo x join public.ban_ghi b on b.module_id = x.module_id
  where b.id = p_ban_ghi and x.loai = p_loai and x.mac_dinh
    and (x.cong_ty_id is null or (x.cong_ty_id = b.cong_ty_id and (x.khu_vuc_id is null or x.khu_vuc_id = b.khu_vuc_id)))
  order by x.khu_vuc_id is null, x.cong_ty_id is null
  limit 1;
$$;
revoke all on function public.bo_hop_the(uuid, uuid), public.bo_tu_dong(uuid, text) from public, anon, authenticated;
drop function public.phan_loai_the(uuid);

create or replace function public.luu_viec_bo(p_module uuid, p_id uuid, p_du_lieu jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; d jsonb := coalesce(p_du_lieu, '{}'); v_ten text := trim(d ->> 'ten'); v_loai text; v_id uuid := p_id;
  v_md boolean := coalesce((d ->> 'mac_dinh')::boolean, false); v_ct uuid; v_kv uuid;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if coalesce(v_ten, '') = '' then raise exception 'Nhập tên bộ'; end if;
  if length(v_ten) > 120 then raise exception 'Tên bộ tối đa 120 ký tự'; end if;
  if p_id is null then
    v_loai := d ->> 'loai';
    if v_loai is null or v_loai not in ('lead', 'deal', 'chung') then raise exception 'Loại bộ không hợp lệ'; end if;
    if (select count(*) from public.module_viec_bo where module_id = p_module) >= 200 then raise exception 'Mỗi module tối đa 200 bộ mẫu'; end if;
    v_ct := (d ->> 'cong_ty_id')::uuid; v_kv := (d ->> 'khu_vuc_id')::uuid;
    if v_ct is not null and not exists (select 1 from public.cong_ty where id = v_ct and he_sinh_thai_id = v_hst) then
      raise exception 'Công ty không thuộc hệ sinh thái này';
    end if;
    if v_kv is not null and not exists (select 1 from public.khu_vuc where id = v_kv and cong_ty_id = v_ct) then
      raise exception 'Khu vực không thuộc công ty đã chọn';
    end if;
  else
    select loai, cong_ty_id, khu_vuc_id into v_loai, v_ct, v_kv from public.module_viec_bo where id = p_id and module_id = p_module;
    if v_loai is null then raise exception 'Không có bộ mẫu này'; end if;
  end if;
  if v_md then
    update public.module_viec_bo set mac_dinh = false
    where module_id = p_module and loai = v_loai and mac_dinh and id is distinct from p_id
      and cong_ty_id is not distinct from v_ct and khu_vuc_id is not distinct from v_kv;
  end if;
  if p_id is null then
    insert into public.module_viec_bo (module_id, he_sinh_thai_id, loai, ten, mac_dinh, thu_tu, cong_ty_id, khu_vuc_id, tuan_tu)
    values (p_module, v_hst, v_loai, v_ten, v_md, (select coalesce(max(thu_tu), 0) + 1 from public.module_viec_bo where module_id = p_module and loai = v_loai), v_ct, v_kv,
      coalesce((d ->> 'tuan_tu')::boolean, false))
    returning id into v_id;
  else
    update public.module_viec_bo set ten = v_ten, mac_dinh = v_md,
      tuan_tu = case when d ? 'tuan_tu' then coalesce((d ->> 'tuan_tu')::boolean, false) else tuan_tu end
    where id = p_id;
    -- tắt tuần tự: việc đang chờ lượt của bộ này mở ngay (tính hạn, báo người làm) — không đợi lần tích xong kế tiếp
    if d ? 'tuan_tu' and not coalesce((d ->> 'tuan_tu')::boolean, false) then
      perform public.mo_luot_viec(g.ban_ghi_id) from (select distinct v.ban_ghi_id from public.ban_ghi_viec v
        join public.module_viec_mau m on m.id = v.mau_id where m.bo_id = p_id and v.cho_luot) g;
    end if;
  end if;
  return v_id;
end $$;
commit;
