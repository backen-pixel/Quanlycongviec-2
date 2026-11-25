-- 140: MẪU VIỆC THEO GIAI ĐOẠN (docs/14 #9; QLCV1: crm_task_templates + crm_task_template_items, CRMTemplatesPage)
--   1. module_viec_mau: mẫu việc của module gắn GIAI ĐOẠN THEO ma_chuan (110) → một mẫu dùng chung mọi pipeline khu vực.
--      Tên, mô tả, hạn = số ngày kể từ lúc vào giai đoạn, người làm (NULL = người phụ trách thẻ, có id = người cụ thể), checklist con.
--      Đọc: thành viên HST; ghi: luu_viec_mau / xoa_viec_mau, chỉ quản trị HST.
--   2. ban_ghi_viec thêm mau_id (unique theo thẻ) + mo_ta. Thẻ vào giai đoạn (INSERT, UPDATE OF buoc_id) → sinh việc từ mẫu,
--      mỗi mẫu MỘT lần mỗi thẻ (quay lại giai đoạn, đổi pipeline cùng mã không sinh trùng). Module phải bật "viec".
--      Trigger tên "sinh_viec_mau" — chạy SAU "giao_nguoi_mac_dinh" (120; cùng sự kiện, Postgres chạy theo thứ tự tên) và đọc lại
--      phụ trách từ bảng nên biết người vừa được tự giao. Người cụ thể đã rời công ty của thẻ → giao người phụ trách.
--      Người làm khác phụ trách → vào "tham gia" (như luu_viec_ban_ghi 061).
--   3. bu_viec_mau (quyền sửa thẻ): sinh các việc mẫu còn thiếu của giai đoạn hiện tại; dem_viec_mau_thieu (quyền xem) cho nút "Bù việc".
--   Đi qua cột có cờ tự chuyển (056) = vào hai giai đoạn → sinh việc của cả hai (như người mặc định 120).
--   Hoàn tác: 140_mau_viec_giai_doan_rollback.sql.
begin;

-- ═════════════ 1. Mẫu ═════════════
create table public.module_viec_mau (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null,
  he_sinh_thai_id uuid not null,
  ma_chuan text not null check (ma_chuan ~ '^[a-z0-9_]{1,40}$'),
  tieu_de text not null check (length(trim(tieu_de)) between 1 and 300),
  mo_ta text check (length(mo_ta) <= 2000),
  han_ngay int check (han_ngay between 0 and 365),
  nguoi_lam_id uuid references public.nhan_vien(id) on delete set null,
  checklist jsonb not null default '[]' check (jsonb_typeof(checklist) = 'array'),
  thu_tu int not null default 0,
  tao_luc timestamptz not null default now(),
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id) on delete cascade
);
create index module_viec_mau_idx on public.module_viec_mau (module_id, ma_chuan, thu_tu);
alter table public.module_viec_mau enable row level security;
create policy doc on public.module_viec_mau for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
revoke all on public.module_viec_mau from anon, authenticated;
grant select on public.module_viec_mau to authenticated;

-- p_id null = thêm; có p_id = sửa. p_du_lieu đủ trường: ma_chuan, tieu_de, mo_ta, han_ngay, nguoi_lam_id, checklist (mảng chuỗi).
create function public.luu_viec_mau(p_module uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; d jsonb := coalesce(p_du_lieu, '{}'); v_ma text := d ->> 'ma_chuan'; v_ten text := trim(d ->> 'tieu_de');
  v_nguoi uuid := (d ->> 'nguoi_lam_id')::uuid; v_cl jsonb := coalesce(d -> 'checklist', '[]'); v_id uuid := p_id;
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
    if (select count(*) from public.module_viec_mau where module_id = p_module and ma_chuan = v_ma) >= 30 then
      raise exception 'Mỗi giai đoạn tối đa 30 mẫu việc';
    end if;
    insert into public.module_viec_mau (module_id, he_sinh_thai_id, ma_chuan, tieu_de, mo_ta, han_ngay, nguoi_lam_id, checklist, thu_tu)
    values (p_module, v_hst, v_ma, v_ten, nullif(trim(d ->> 'mo_ta'), ''), (d ->> 'han_ngay')::int, v_nguoi, v_cl,
      (select coalesce(max(thu_tu), 0) + 1 from public.module_viec_mau where module_id = p_module and ma_chuan = v_ma))
    returning id into v_id;
  else
    update public.module_viec_mau set ma_chuan = v_ma, tieu_de = v_ten, mo_ta = nullif(trim(d ->> 'mo_ta'), ''),
      han_ngay = (d ->> 'han_ngay')::int, nguoi_lam_id = v_nguoi, checklist = v_cl
    where id = p_id;
  end if;
  return v_id;
end $$;

create function public.xoa_viec_mau(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid;
begin
  select he_sinh_thai_id into v_hst from public.module_viec_mau where id = p_id;
  if v_hst is null then raise exception 'Không có mẫu việc này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  delete from public.module_viec_mau where id = p_id;   -- việc đã sinh giữ lại (mau_id → NULL)
end $$;
revoke execute on function public.luu_viec_mau(uuid, uuid, jsonb), public.xoa_viec_mau(uuid) from public, anon;
grant execute on function public.luu_viec_mau(uuid, uuid, jsonb), public.xoa_viec_mau(uuid) to authenticated;

-- ═════════════ 2. Việc sinh từ mẫu ═════════════
alter table public.ban_ghi_viec
  add column mau_id uuid references public.module_viec_mau(id) on delete set null,
  add column mo_ta text check (length(mo_ta) <= 2000),
  add constraint ban_ghi_viec_mau_uq unique (ban_ghi_id, mau_id);

-- Nội bộ (không cấp cho ai): sinh việc từ mẫu của giai đoạn thẻ đang đứng, bỏ mẫu đã sinh. Trả số việc mới.
create function public.sinh_viec_tu_mau(p_ban_ghi uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_ma text; v_n int; v_hom_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;   -- đọc lại: phụ trách có thể vừa được trigger 120 tự giao
  select s.ma_chuan into v_ma from public.module_buoc s join public.module m on m.id = s.module_id
  where s.id = b.buoc_id and s.module_id = b.module_id and m.chuc_nang @> '{"viec": true}';
  if v_ma is null then return 0; end if;
  with moi as (
    insert into public.ban_ghi_viec (ban_ghi_id, mau_id, tieu_de, mo_ta, nguoi_lam_id, han, checklist, tao_luc)
    select b.id, m.id, m.tieu_de, m.mo_ta,
      case when m.nguoi_lam_id is not null and exists (select 1 from public.thanh_vien tv
          where tv.nhan_vien_id = m.nguoi_lam_id and tv.cong_ty_id = b.cong_ty_id
            and tv.tu_ngay <= v_hom_nay and (tv.den_ngay is null or tv.den_ngay >= v_hom_nay))
        then m.nguoi_lam_id else b.phu_trach_id end,
      v_hom_nay + m.han_ngay,
      (select coalesce(jsonb_agg(jsonb_build_object('ten', x, 'xong', false) order by i), '[]')
       from jsonb_array_elements_text(m.checklist) with ordinality t(x, i)),
      now() + m.thu_tu * interval '1 microsecond'   -- giữ thứ tự mẫu khi danh sách xếp theo tao_luc
    from public.module_viec_mau m
    where m.module_id = b.module_id and m.ma_chuan = v_ma
    on conflict (ban_ghi_id, mau_id) do nothing
    returning nguoi_lam_id
  ), tham_gia as (
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select distinct b.id, nguoi_lam_id, 'tham_gia' from moi where nguoi_lam_id is not null and nguoi_lam_id is distinct from b.phu_trach_id
    on conflict (ban_ghi_id, nhan_vien_id) do nothing
  )
  select count(*) into v_n from moi;
  return v_n;
end $$;
revoke execute on function public.sinh_viec_tu_mau(uuid) from public, anon, authenticated;

create function public.sinh_viec_mau() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' and new.buoc_id is not distinct from old.buoc_id then return null; end if;
  perform public.sinh_viec_tu_mau(new.id);
  return null;
end $$;
revoke execute on function public.sinh_viec_mau() from public, anon, authenticated;
-- tên phải xếp sau "giao_nguoi_mac_dinh" (test 140 kiểm)
create trigger sinh_viec_mau after insert or update of buoc_id on public.ban_ghi
  for each row when (new.buoc_id is not null) execute function public.sinh_viec_mau();

-- ═════════════ 3. Bù việc còn thiếu ═════════════
create function public.dem_viec_mau_thieu(p_ban_ghi uuid) returns int
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select count(*) from public.ban_ghi b
    join public.module_buoc s on s.id = b.buoc_id and s.module_id = b.module_id
    join public.module md on md.id = b.module_id and md.chuc_nang @> '{"viec": true}'
    join public.module_viec_mau m on m.module_id = b.module_id and m.ma_chuan = s.ma_chuan
    where b.id = p_ban_ghi and not exists (select 1 from public.ban_ghi_viec v where v.ban_ghi_id = b.id and v.mau_id = m.id));
end $$;

create function public.bu_viec_mau(p_ban_ghi uuid) returns int
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  perform 1 from public.ban_ghi where id = p_ban_ghi for update;   -- hai lần bấm cùng lúc không đụng unique
  return public.sinh_viec_tu_mau(p_ban_ghi);
end $$;
revoke execute on function public.dem_viec_mau_thieu(uuid), public.bu_viec_mau(uuid) from public, anon;
grant execute on function public.dem_viec_mau_thieu(uuid), public.bu_viec_mau(uuid) to authenticated;

-- ds_viec_ban_ghi (thân hiện tại trên DB dev, 061) thêm mo_ta, mau_id
create or replace function public.ds_viec_ban_ghi(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'tieu_de', v.tieu_de, 'nguoi_lam_id', v.nguoi_lam_id, 'nguoi_lam', nv.ho_ten,
      'han', v.han, 'xong', v.xong_luc is not null, 'xong_luc', v.xong_luc, 'checklist', v.checklist, 'tao_luc', v.tao_luc,
      'mo_ta', v.mo_ta, 'mau_id', v.mau_id)
      order by v.xong_luc is not null, v.han nulls last, v.tao_luc), '[]')
    from public.ban_ghi_viec v left join public.nhan_vien nv on nv.id = v.nguoi_lam_id where v.ban_ghi_id = p_ban_ghi);
end $$;

insert into public.schema_migrations (ten) values ('140_mau_viec_giai_doan');
commit;
