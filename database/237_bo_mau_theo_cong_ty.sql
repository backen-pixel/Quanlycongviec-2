-- 237: BỘ MẪU VIỆC THEO CÔNG TY / KHU VỰC (QLCV1: bộ mẫu gắn giai đoạn của pipeline từng công ty; CRMTemplatesPage chọn công ty → pipeline → Lead/Deal)
--   module_viec_bo thêm cong_ty_id, khu_vuc_id (đều trống = dùng chung mọi công ty). Bộ tự động chọn theo thẻ giống pipeline_cua (110):
--   bộ của khu vực của thẻ > bộ của công ty của thẻ > bộ dùng chung. Mỗi chỗ (module, loại, công ty, khu vực) tối đa một bộ tự động.
--   Gắn tay: chỉ bộ cùng chỗ hoặc rộng hơn chỗ của thẻ.
--   Hoàn tác: 237_bo_mau_theo_cong_ty_rollback.sql.
begin;

alter table public.module_viec_bo
  add column cong_ty_id uuid references public.cong_ty(id) on delete cascade,
  add column khu_vuc_id uuid references public.khu_vuc(id) on delete cascade,
  add constraint module_viec_bo_cho check (khu_vuc_id is null or cong_ty_id is not null);
drop index public.module_viec_bo_mac_dinh;
create unique index module_viec_bo_mac_dinh on public.module_viec_bo
  (module_id, loai, coalesce(cong_ty_id, '00000000-0000-0000-0000-000000000000'), coalesce(khu_vuc_id, '00000000-0000-0000-0000-000000000000')) where mac_dinh;

-- bộ x dùng được cho thẻ b (cùng chỗ hoặc rộng hơn)
create function public.bo_hop_the(p_bo uuid, p_ban_ghi uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.module_viec_bo x join public.ban_ghi b on b.module_id = x.module_id
    where x.id = p_bo and b.id = p_ban_ghi
      and (x.cong_ty_id is null or (x.cong_ty_id = b.cong_ty_id and (x.khu_vuc_id is null or x.khu_vuc_id = b.khu_vuc_id))));
$$;
-- bộ tự động của thẻ cho một loại: khu vực > công ty > dùng chung
create function public.bo_tu_dong(p_ban_ghi uuid, p_loai text) returns uuid
language sql stable security definer set search_path = '' as $$
  select x.id from public.module_viec_bo x join public.ban_ghi b on b.module_id = x.module_id
  where b.id = p_ban_ghi and x.loai = p_loai and x.mac_dinh
    and (x.cong_ty_id is null or (x.cong_ty_id = b.cong_ty_id and (x.khu_vuc_id is null or x.khu_vuc_id = b.khu_vuc_id)))
  order by x.khu_vuc_id is null, x.cong_ty_id is null
  limit 1;
$$;
revoke all on function public.bo_hop_the(uuid, uuid), public.bo_tu_dong(uuid, text) from public, anon, authenticated;

-- ═════════════ Lưu bộ: nhận chỗ (công ty, khu vực) khi thêm ═════════════
create or replace function public.luu_viec_bo(p_module uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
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
    insert into public.module_viec_bo (module_id, he_sinh_thai_id, loai, ten, mac_dinh, thu_tu, cong_ty_id, khu_vuc_id)
    values (p_module, v_hst, v_loai, v_ten, v_md, (select coalesce(max(thu_tu), 0) + 1 from public.module_viec_bo where module_id = p_module and loai = v_loai), v_ct, v_kv)
    returning id into v_id;
  else
    update public.module_viec_bo set ten = v_ten, mac_dinh = v_md where id = p_id;
  end if;
  return v_id;
end $$;

-- ═════════════ Sinh việc: bộ tự động theo chỗ của thẻ ═════════════
create or replace function public.sinh_viec_tu_mau(p_ban_ghi uuid) returns integer
language plpgsql security definer set search_path = '' as $function$
declare b public.ban_ghi; v_ma text; v_bo text[]; v_loai text; v_n int; v_hom_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;   -- đọc lại: phụ trách có thể vừa được trigger 120 tự giao
  select s.ma_chuan into v_ma from public.module_buoc s join public.module m on m.id = s.module_id
  where s.id = b.buoc_id and s.module_id = b.module_id and m.chuc_nang @> '{"viec": true}';
  if v_ma is null then return 0; end if;
  v_bo := public.ma_bo_viec(b.id) || v_ma;

  -- thẻ chưa gắn bộ nào của loại giai đoạn này → gắn bộ tự động theo chỗ của thẻ (237: khu vực > công ty > dùng chung)
  v_loai := public.loai_bo_cua_ma(b.module_id, v_ma);
  if not exists (select 1 from public.ban_ghi_viec_bo g join public.module_viec_bo x on x.id = g.bo_id where g.ban_ghi_id = b.id and x.loai = v_loai) then
    insert into public.ban_ghi_viec_bo (ban_ghi_id, bo_id)
    select b.id, x from public.bo_tu_dong(b.id, v_loai) x where x is not null
    on conflict do nothing;
  end if;

  -- kích hoạt việc chờ của giai đoạn vừa vào (trước khi sinh, để việc mới sinh không bị đụng)
  with kich as (
    update public.ban_ghi_viec v set cho_giai_doan = false,
      han = coalesce(v.han, v_hom_nay + m.han_ngay),
      nguoi_lam_id = coalesce(v.nguoi_lam_id, b.phu_trach_id)
    from public.module_viec_mau m
    where v.ban_ghi_id = b.id and v.cho_giai_doan and v.mau_id = m.id and m.ma_chuan = v_ma
    returning v.nguoi_lam_id
  )
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
  select distinct b.id, nguoi_lam_id, 'tham_gia' from kich where nguoi_lam_id is not null and nguoi_lam_id is distinct from b.phu_trach_id
  on conflict (ban_ghi_id, nhan_vien_id) do nothing;

  with moi as (
    insert into public.ban_ghi_viec (ban_ghi_id, mau_id, tieu_de, mo_ta, nguoi_lam_id, han, checklist, tao_luc, ma_chuan, chan_chuyen, cho_giai_doan)
    select b.id, m.id, m.tieu_de, m.mo_ta,
      case when m.nguoi_lam_id is not null and exists (select 1 from public.thanh_vien tv
          where tv.nhan_vien_id = m.nguoi_lam_id and tv.cong_ty_id = b.cong_ty_id
            and tv.tu_ngay <= v_hom_nay and (tv.den_ngay is null or tv.den_ngay >= v_hom_nay))
        then m.nguoi_lam_id when m.ma_chuan = v_ma then b.phu_trach_id end,
      case when m.ma_chuan = v_ma then v_hom_nay + m.han_ngay end,
      (select coalesce(jsonb_agg(jsonb_build_object('ten', x, 'xong', false) order by i), '[]')
       from jsonb_array_elements_text(m.checklist) with ordinality t(x, i)),
      now() + m.thu_tu * interval '1 microsecond',   -- giữ thứ tự mẫu khi danh sách xếp theo tao_luc
      m.ma_chuan, m.chan_chuyen, m.ma_chuan <> v_ma
    from public.module_viec_mau m
    join public.ban_ghi_viec_bo g on g.ban_ghi_id = b.id and g.bo_id = m.bo_id
    where m.module_id = b.module_id and m.ma_chuan = any (v_bo)
    on conflict (ban_ghi_id, mau_id) do nothing
    returning nguoi_lam_id
  ), tham_gia as (
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select distinct b.id, nguoi_lam_id, 'tham_gia' from moi where nguoi_lam_id is not null and nguoi_lam_id is distinct from b.phu_trach_id
    on conflict (ban_ghi_id, nhan_vien_id) do nothing
  )
  select count(*) into v_n from moi;
  return v_n;
end $function$;

create or replace function public.dem_viec_mau_thieu(p_ban_ghi uuid) returns integer
language plpgsql stable security definer set search_path = '' as $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  -- bộ tính thiếu: bộ đã gắn; loại của giai đoạn hiện tại chưa gắn bộ nào → bộ tự động theo chỗ của thẻ (bấm Bù sẽ gắn nó)
  return (select count(*) from public.ban_ghi b
    join public.module_buoc s on s.id = b.buoc_id and s.module_id = b.module_id
    join public.module md on md.id = b.module_id and md.chuc_nang @> '{"viec": true}'
    join public.module_viec_mau m on m.module_id = b.module_id and m.ma_chuan = any (public.ma_bo_viec(b.id) || s.ma_chuan)
    join public.module_viec_bo x on x.id = m.bo_id
    where b.id = p_ban_ghi
      and (exists (select 1 from public.ban_ghi_viec_bo g where g.ban_ghi_id = b.id and g.bo_id = x.id)
        or (x.id = public.bo_tu_dong(b.id, x.loai) and not exists (select 1 from public.ban_ghi_viec_bo g join public.module_viec_bo y on y.id = g.bo_id
                                       where g.ban_ghi_id = b.id and y.loai = x.loai)))
      and not exists (select 1 from public.ban_ghi_viec v where v.ban_ghi_id = b.id and v.mau_id = m.id));
end $function$;

-- ═════════════ Gắn tay: bộ phải hợp chỗ của thẻ ═════════════
create or replace function public.gan_bo_viec(p_ban_ghi uuid, p_bo uuid) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_loai text; v_ma text;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  perform 1 from public.ban_ghi where id = p_ban_ghi for update;   -- hai lần bấm cùng lúc không đụng unique
  select x.loai into v_loai from public.module_viec_bo x join public.ban_ghi b on b.module_id = x.module_id where x.id = p_bo and b.id = p_ban_ghi;
  if v_loai is null then raise exception 'Bộ mẫu không thuộc module của thẻ này'; end if;
  if not public.bo_hop_the(p_bo, p_ban_ghi) then raise exception 'Bộ mẫu này của công ty / khu vực khác'; end if;
  select s.ma_chuan into v_ma from public.ban_ghi b join public.module_buoc s on s.id = b.buoc_id where b.id = p_ban_ghi;
  if v_loai <> public.loai_bo_cua_ma((select module_id from public.ban_ghi where id = p_ban_ghi), v_ma) then
    raise exception 'Bộ % không dùng cho giai đoạn thẻ đang đứng', case v_loai when 'lead' then 'Lead' when 'deal' then 'Deal' else 'chung' end;
  end if;
  insert into public.ban_ghi_viec_bo (ban_ghi_id, bo_id, gan_boi) values (p_ban_ghi, p_bo, public.toi()) on conflict do nothing;
  return public.sinh_viec_tu_mau(p_ban_ghi);
end $$;

insert into public.schema_migrations (ten) values ('237_bo_mau_theo_cong_ty');
commit;
