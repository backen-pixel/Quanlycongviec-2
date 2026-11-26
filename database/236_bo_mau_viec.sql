-- 236: BỘ MẪU VIỆC CÓ TÊN, CHỌN BỘ TỰ ĐỘNG (QLCV1: crm_task_templates.is_default + "Gắn mẫu" trên tab Nhiệm vụ)
--   1. module_viec_bo: bộ mẫu của module — tên, loại ('lead' | 'deal' | 'chung'), mac_dinh. Mỗi module + loại có tối đa MỘT bộ
--      mặc định = bộ tự sinh khi có lead về (loại lead) / khi thẻ chuyển sang Deal (loại deal, dùng chung cho giai đoạn Khách).
--      Loại 'chung' cho module không chia Lead / Deal (sản xuất, lắp đặt…). Đọc: thành viên HST; ghi: quản trị HST.
--   2. module_viec_mau.bo_id (bắt buộc): mẫu thuộc một bộ; giai đoạn của mẫu phải khớp loại bộ. Mẫu cũ (140) dồn vào bộ
--      "Bộ mặc định" theo loại, bộ đó là mặc định — hành vi cũ không đổi.
--   3. ban_ghi_viec_bo: các bộ đã gắn vào thẻ. Sinh việc (235) chỉ lấy mẫu của bộ đã gắn; thẻ vào bộ giai đoạn (Lead / Deal)
--      chưa gắn bộ nào của loại đó → tự gắn bộ mặc định. gan_bo_viec: người sửa thẻ gắn thêm bộ khác (sinh ngay việc của bộ).
--   Hoàn tác: 236_bo_mau_viec_rollback.sql.
begin;

create table public.module_viec_bo (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null,
  he_sinh_thai_id uuid not null,
  loai text not null check (loai in ('lead', 'deal', 'chung')),
  ten text not null check (length(trim(ten)) between 1 and 120),
  mac_dinh boolean not null default false,
  thu_tu int not null default 0,
  tao_luc timestamptz not null default now(),
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id) on delete cascade
);
create unique index module_viec_bo_mac_dinh on public.module_viec_bo (module_id, loai) where mac_dinh;
create index module_viec_bo_module on public.module_viec_bo (module_id, loai, thu_tu);
alter table public.module_viec_bo enable row level security;
create policy doc on public.module_viec_bo for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
revoke all on public.module_viec_bo from anon, authenticated;
grant select on public.module_viec_bo to authenticated;

-- loại bộ của một giai đoạn (theo mã chuẩn): nhóm lead → lead; deal / khach → deal; không chia nhóm → chung
create function public.loai_bo_cua_ma(p_module uuid, p_ma text) returns text
language sql stable security definer set search_path = '' as $$
  select case when bool_or(nhom = 'lead') then 'lead' when bool_or(nhom in ('deal', 'khach')) then 'deal' else 'chung' end
  from public.module_buoc where module_id = p_module and ma_chuan = p_ma;
$$;
revoke all on function public.loai_bo_cua_ma(uuid, text) from public, anon, authenticated;

alter table public.module_viec_mau add column bo_id uuid references public.module_viec_bo(id) on delete cascade;
-- dồn mẫu cũ vào bộ mặc định theo loại
insert into public.module_viec_bo (module_id, he_sinh_thai_id, loai, ten, mac_dinh)
select distinct m.module_id, m.he_sinh_thai_id, public.loai_bo_cua_ma(m.module_id, m.ma_chuan), 'Bộ mặc định', true
from public.module_viec_mau m;
update public.module_viec_mau m set bo_id = b.id from public.module_viec_bo b
where b.module_id = m.module_id and b.mac_dinh and b.loai = public.loai_bo_cua_ma(m.module_id, m.ma_chuan);
alter table public.module_viec_mau alter column bo_id set not null;
create index module_viec_mau_bo on public.module_viec_mau (bo_id);

create table public.ban_ghi_viec_bo (
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  bo_id uuid not null references public.module_viec_bo(id) on delete cascade,
  gan_luc timestamptz not null default now(),
  gan_boi uuid references public.nhan_vien(id) on delete set null,
  primary key (ban_ghi_id, bo_id)
);
alter table public.ban_ghi_viec_bo enable row level security;
create policy doc on public.ban_ghi_viec_bo for select to authenticated using (public.co_quyen_ban_ghi(ban_ghi_id, 'xem'));
revoke all on public.ban_ghi_viec_bo from anon, authenticated;
grant select on public.ban_ghi_viec_bo to authenticated;
-- thẻ đã có việc sinh từ mẫu → coi như đã gắn bộ của các mẫu đó (để bù / đếm thiếu vẫn đúng)
insert into public.ban_ghi_viec_bo (ban_ghi_id, bo_id)
select distinct v.ban_ghi_id, m.bo_id from public.ban_ghi_viec v join public.module_viec_mau m on m.id = v.mau_id
on conflict do nothing;

-- ═════════════ Lưu / xoá bộ ═════════════
-- p_id null = thêm; p_du_lieu: ten, loai (chỉ khi thêm), mac_dinh. Đặt mặc định → bỏ mặc định bộ khác cùng loại.
create function public.luu_viec_bo(p_module uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; d jsonb := coalesce(p_du_lieu, '{}'); v_ten text := trim(d ->> 'ten'); v_loai text; v_id uuid := p_id;
  v_md boolean := coalesce((d ->> 'mac_dinh')::boolean, false);
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if coalesce(v_ten, '') = '' then raise exception 'Nhập tên bộ'; end if;
  if length(v_ten) > 120 then raise exception 'Tên bộ tối đa 120 ký tự'; end if;
  if p_id is null then
    v_loai := d ->> 'loai';
    if v_loai is null or v_loai not in ('lead', 'deal', 'chung') then raise exception 'Loại bộ không hợp lệ'; end if;
    if (select count(*) from public.module_viec_bo where module_id = p_module) >= 50 then raise exception 'Mỗi module tối đa 50 bộ mẫu'; end if;
  else
    select loai into v_loai from public.module_viec_bo where id = p_id and module_id = p_module;
    if v_loai is null then raise exception 'Không có bộ mẫu này'; end if;
  end if;
  if v_md then update public.module_viec_bo set mac_dinh = false where module_id = p_module and loai = v_loai and mac_dinh and id is distinct from p_id; end if;
  if p_id is null then
    insert into public.module_viec_bo (module_id, he_sinh_thai_id, loai, ten, mac_dinh, thu_tu)
    values (p_module, v_hst, v_loai, v_ten, v_md, (select coalesce(max(thu_tu), 0) + 1 from public.module_viec_bo where module_id = p_module and loai = v_loai))
    returning id into v_id;
  else
    update public.module_viec_bo set ten = v_ten, mac_dinh = v_md where id = p_id;
  end if;
  return v_id;
end $$;

-- xoá bộ: mẫu trong bộ xoá theo; việc đã sinh trên thẻ giữ lại (mau_id → NULL)
create function public.xoa_viec_bo(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid;
begin
  select he_sinh_thai_id into v_hst from public.module_viec_bo where id = p_id;
  if v_hst is null then raise exception 'Không có bộ mẫu này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  delete from public.module_viec_bo where id = p_id;
end $$;
revoke all on function public.luu_viec_bo(uuid, uuid, jsonb), public.xoa_viec_bo(uuid) from public, anon;
grant execute on function public.luu_viec_bo(uuid, uuid, jsonb), public.xoa_viec_bo(uuid) to authenticated;

-- ═════════════ Lưu mẫu: bắt buộc bộ, giai đoạn khớp loại bộ ═════════════
create or replace function public.luu_viec_mau(p_module uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $function$
declare v_hst uuid; d jsonb := coalesce(p_du_lieu, '{}'); v_ma text := d ->> 'ma_chuan'; v_ten text := trim(d ->> 'tieu_de');
  v_nguoi uuid := (d ->> 'nguoi_lam_id')::uuid; v_cl jsonb := coalesce(d -> 'checklist', '[]'); v_id uuid := p_id;
  v_chan boolean := coalesce((d ->> 'chan_chuyen')::boolean, false); v_bo uuid := (d ->> 'bo_id')::uuid; v_loai text;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  if p_id is not null and not exists (select 1 from public.module_viec_mau where id = p_id and module_id = p_module) then
    raise exception 'Không có mẫu việc này';
  end if;
  if not exists (select 1 from public.module_buoc where module_id = p_module and ma_chuan = v_ma and dang_hoat_dong) then
    raise exception 'Giai đoạn không thuộc module này';
  end if;
  -- 236: mẫu thuộc một bộ của module; thêm không gửi bộ → bộ mặc định cùng loại (tạo nếu chưa có); sửa không gửi bộ → giữ bộ cũ
  if v_bo is null and p_id is not null then select bo_id into v_bo from public.module_viec_mau where id = p_id; end if;
  if v_bo is null then
    v_loai := public.loai_bo_cua_ma(p_module, v_ma);
    select id into v_bo from public.module_viec_bo where module_id = p_module and loai = v_loai and mac_dinh;
    if v_bo is null then
      insert into public.module_viec_bo (module_id, he_sinh_thai_id, loai, ten, mac_dinh) values (p_module, v_hst, v_loai, 'Bộ mặc định', true)
      returning id into v_bo;
    end if;
  end if;
  select loai into v_loai from public.module_viec_bo where id = v_bo and module_id = p_module;
  if v_loai is null then raise exception 'Không có bộ mẫu này'; end if;
  if v_loai <> public.loai_bo_cua_ma(p_module, v_ma) then
    raise exception 'Giai đoạn này không thuộc bộ %', case v_loai when 'lead' then 'Lead' when 'deal' then 'Deal' else 'chung' end;
  end if;
  if coalesce(v_ten, '') = '' then raise exception 'Nhập tên việc'; end if;
  if v_nguoi is not null and not exists (select 1 from public.nhan_vien where id = v_nguoi and he_sinh_thai_id = v_hst) then
    raise exception 'Người làm không thuộc hệ sinh thái này';
  end if;
  if jsonb_typeof(v_cl) <> 'array' or jsonb_array_length(v_cl) > 50 then raise exception 'Checklist tối đa 50 mục'; end if;
  if exists (select 1 from jsonb_array_elements(v_cl) x where jsonb_typeof(x) <> 'string' or length(trim(x #>> '{}')) not between 1 and 300) then
    raise exception 'Mục checklist không hợp lệ';
  end if;
  v_cl := (select coalesce(jsonb_agg(to_jsonb(trim(x)) order by i), '[]') from jsonb_array_elements_text(v_cl) with ordinality t(x, i));
  if p_id is null then
    if (select count(*) from public.module_viec_mau where bo_id = v_bo and ma_chuan = v_ma) >= 30 then
      raise exception 'Mỗi giai đoạn của một bộ tối đa 30 mẫu việc';
    end if;
    insert into public.module_viec_mau (module_id, he_sinh_thai_id, ma_chuan, tieu_de, mo_ta, han_ngay, nguoi_lam_id, checklist, thu_tu, chan_chuyen, bo_id)
    values (p_module, v_hst, v_ma, v_ten, nullif(trim(d ->> 'mo_ta'), ''), (d ->> 'han_ngay')::int, v_nguoi, v_cl,
      (select coalesce(max(thu_tu), 0) + 1 from public.module_viec_mau where bo_id = v_bo and ma_chuan = v_ma), v_chan, v_bo)
    returning id into v_id;
  else
    update public.module_viec_mau set ma_chuan = v_ma, tieu_de = v_ten, mo_ta = nullif(trim(d ->> 'mo_ta'), ''),
      han_ngay = (d ->> 'han_ngay')::int, nguoi_lam_id = v_nguoi, checklist = v_cl, chan_chuyen = v_chan, bo_id = v_bo
    where id = p_id;
  end if;
  return v_id;
end $function$;

-- ═════════════ Sinh việc: chỉ mẫu của bộ đã gắn; tự gắn bộ mặc định ═════════════
create or replace function public.sinh_viec_tu_mau(p_ban_ghi uuid) returns integer
language plpgsql security definer set search_path = '' as $function$
declare b public.ban_ghi; v_ma text; v_bo text[]; v_loai text; v_n int; v_hom_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;   -- đọc lại: phụ trách có thể vừa được trigger 120 tự giao
  select s.ma_chuan into v_ma from public.module_buoc s join public.module m on m.id = s.module_id
  where s.id = b.buoc_id and s.module_id = b.module_id and m.chuc_nang @> '{"viec": true}';
  if v_ma is null then return 0; end if;
  v_bo := public.ma_bo_viec(b.id) || v_ma;

  -- 236: thẻ chưa gắn bộ nào của loại giai đoạn này → gắn bộ mặc định (có lead về: bộ Lead; sang Deal: bộ Deal)
  v_loai := public.loai_bo_cua_ma(b.module_id, v_ma);
  if not exists (select 1 from public.ban_ghi_viec_bo g join public.module_viec_bo x on x.id = g.bo_id where g.ban_ghi_id = b.id and x.loai = v_loai) then
    insert into public.ban_ghi_viec_bo (ban_ghi_id, bo_id)
    select b.id, x.id from public.module_viec_bo x where x.module_id = b.module_id and x.loai = v_loai and x.mac_dinh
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
  -- bộ tính thiếu: bộ đã gắn; loại của giai đoạn hiện tại chưa gắn bộ nào → bộ mặc định (bấm Bù sẽ gắn nó)
  return (select count(*) from public.ban_ghi b
    join public.module_buoc s on s.id = b.buoc_id and s.module_id = b.module_id
    join public.module md on md.id = b.module_id and md.chuc_nang @> '{"viec": true}'
    join public.module_viec_mau m on m.module_id = b.module_id and m.ma_chuan = any (public.ma_bo_viec(b.id) || s.ma_chuan)
    join public.module_viec_bo x on x.id = m.bo_id
    where b.id = p_ban_ghi
      and (exists (select 1 from public.ban_ghi_viec_bo g where g.ban_ghi_id = b.id and g.bo_id = x.id)
        or (x.mac_dinh and not exists (select 1 from public.ban_ghi_viec_bo g join public.module_viec_bo y on y.id = g.bo_id
                                       where g.ban_ghi_id = b.id and y.loai = x.loai)))
      and not exists (select 1 from public.ban_ghi_viec v where v.ban_ghi_id = b.id and v.mau_id = m.id));
end $function$;

-- ═════════════ Gắn thêm bộ vào thẻ (người sửa thẻ) ═════════════
create function public.gan_bo_viec(p_ban_ghi uuid, p_bo uuid) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_loai text; v_ma text;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  perform 1 from public.ban_ghi where id = p_ban_ghi for update;   -- hai lần bấm cùng lúc không đụng unique
  select x.loai into v_loai from public.module_viec_bo x join public.ban_ghi b on b.module_id = x.module_id where x.id = p_bo and b.id = p_ban_ghi;
  if v_loai is null then raise exception 'Bộ mẫu không thuộc module của thẻ này'; end if;
  select s.ma_chuan into v_ma from public.ban_ghi b join public.module_buoc s on s.id = b.buoc_id where b.id = p_ban_ghi;
  if v_loai <> public.loai_bo_cua_ma((select module_id from public.ban_ghi where id = p_ban_ghi), v_ma) then
    raise exception 'Bộ % không dùng cho giai đoạn thẻ đang đứng', case v_loai when 'lead' then 'Lead' when 'deal' then 'Deal' else 'chung' end;
  end if;
  insert into public.ban_ghi_viec_bo (ban_ghi_id, bo_id, gan_boi) values (p_ban_ghi, p_bo, public.toi()) on conflict do nothing;
  return public.sinh_viec_tu_mau(p_ban_ghi);
end $$;
revoke all on function public.gan_bo_viec(uuid, uuid) from public, anon;
grant execute on function public.gan_bo_viec(uuid, uuid) to authenticated;

insert into public.schema_migrations (ten) values ('236_bo_mau_viec');
commit;
