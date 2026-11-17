-- 020: CẤU TRÚC QUẢN LÝ 6 CẤP + "KHỐI = MODULE".
--   Cấp quản lý = phạm vi quyền, từ rộng tới hẹp:
--     Quản lý HST (quan_tri_he_sinh_thai) > Quản lý công ty (cong_ty) > Quản lý phòng ban (phong_ban)
--     > Quản lý khu vực (khu_vuc) > Quản lý nhóm (tham_gia = người mình quản lý trực tiếp) > Nhân viên (ca_nhan).
--   Đổi so với 008/015:
--     • khu_vuc nằm TRONG phòng ban: thấy người / bản ghi cùng khu vực VÀ cùng phòng ban với mình
--       (người quản lý khu vực không gắn phòng ban thì thấy cả khu vực). Chưa ai dùng phạm vi khu_vuc nên không đổi hành vi cũ.
--     • tham_gia trên bản ghi module = mình có tên trên bản ghi HOẶC người phụ trách là người mình quản lý trực tiếp.
--     • Thêm 3 vai trò mẫu: Quản lý phòng ban / khu vực / nhóm; "Quản trị công ty" đổi tên thành "Quản lý công ty".
--   Khối (QLCV1) không thành cấp tổ chức: chỉ là "công ty tham gia module nào" → bảng cong_ty_module.
--   Mặc định mọi công ty dùng mọi module (giữ hành vi cũ); quản trị HST bỏ chọn ở màn Quy trình liên module.
begin;

-- ═════════════ 1. Phạm vi lồng nhau ═════════════
create or replace function public.trong_pham_vi(
  p_cong_ty uuid, p_quyen text, p_nv uuid, p_phong_ban uuid, p_khu_vuc uuid, p_quan_ly uuid
) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.cong_ty c
    where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())
  ) or exists (
    select 1
    from public.thanh_vien toi
    join public.vai_tro_quyen vq on vq.he_sinh_thai_id = toi.he_sinh_thai_id and vq.vai_tro = toi.vai_tro and vq.quyen = p_quyen
    where toi.nhan_vien_id = public.toi() and toi.cong_ty_id = p_cong_ty
      and toi.tu_ngay <= current_date and (toi.den_ngay is null or toi.den_ngay >= current_date)
      and (p_nv = toi.nhan_vien_id or case vq.pham_vi
        when 'cong_ty'   then true
        when 'phong_ban' then p_phong_ban = toi.phong_ban_id
        when 'khu_vuc'   then p_khu_vuc = toi.khu_vuc_id and (toi.phong_ban_id is null or p_phong_ban = toi.phong_ban_id)
        when 'tham_gia'  then p_quan_ly = toi.nhan_vien_id
        else false end)
  )
$$;

create or replace function public.pham_vi_ban_ghi(p_cong_ty uuid, p_quyen text, p_ban_ghi uuid, p_phu_trach uuid, p_phong_ban uuid, p_khu_vuc uuid)
returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())
  ) or exists (
    select 1
    from public.thanh_vien toi
    join public.vai_tro_quyen vq on vq.he_sinh_thai_id = toi.he_sinh_thai_id and vq.vai_tro = toi.vai_tro and vq.quyen = p_quyen
    where toi.nhan_vien_id = public.toi() and toi.cong_ty_id = p_cong_ty
      and toi.tu_ngay <= current_date and (toi.den_ngay is null or toi.den_ngay >= current_date)
      and (p_phu_trach = toi.nhan_vien_id or case vq.pham_vi
        when 'cong_ty'   then true
        when 'phong_ban' then p_phong_ban = toi.phong_ban_id
        when 'khu_vuc'   then p_khu_vuc = toi.khu_vuc_id and (toi.phong_ban_id is null or p_phong_ban = toi.phong_ban_id)
        when 'tham_gia'  then exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_ban_ghi and n.nhan_vien_id = toi.nhan_vien_id)
                           or exists (select 1 from public.thanh_vien d
                                      where d.nhan_vien_id = p_phu_trach and d.cong_ty_id = p_cong_ty and d.quan_ly_id = toi.nhan_vien_id
                                        and d.tu_ngay <= current_date and (d.den_ngay is null or d.den_ngay >= current_date))
        else false end)
  )
$$;

-- ═════════════ 2. Vai trò mẫu theo cấp ═════════════
update public.vai_tro_mau set ten = 'Quản lý công ty', mo_ta = 'Toàn quyền trong công ty' where ma = 'quan_tri';
update public.vai_tro set ten = 'Quản lý công ty' where ma = 'quan_tri' and he_thong and ten = 'Quản trị công ty';

insert into public.vai_tro_mau (ma, ten, mo_ta, thu_tu) values
  ('quan_ly_phong_ban', 'Quản lý phòng ban', 'Trưởng phòng — làm việc trên dữ liệu của cả phòng ban mình', 12),
  ('quan_ly_khu_vuc', 'Quản lý khu vực', 'Phụ trách khu vực — dữ liệu khu vực mình trong phòng ban mình', 14),
  ('quan_ly_nhom', 'Quản lý nhóm', 'Tổ trưởng / trưởng nhóm — dữ liệu của người mình quản lý trực tiếp', 16);

-- Quyền mặc định: mọi quyền module + duyệt nghỉ phép ở đúng cấp; xem hồ sơ đồng nghiệp toàn công ty như Nhân viên.
-- Không gồm lương / CCCD, tài khoản, sửa hồ sơ, cấu hình — việc của Nhân sự và Quản lý công ty.
insert into public.vai_tro_quyen_mau (vai_tro, quyen, pham_vi)
select c.vai_tro, q.ma, case when q.ma = 'nhan_vien.xem' then 'cong_ty' else c.pham_vi end
from (values ('quan_ly_phong_ban', 'phong_ban'), ('quan_ly_khu_vuc', 'khu_vuc'), ('quan_ly_nhom', 'tham_gia')) c(vai_tro, pham_vi)
cross join public.quyen q
where q.module is not null or q.ma in ('nghi_phep.duyet', 'nhan_vien.xem');

-- Chỉ thêm 3 vai trò mới vào các HST đang có — KHÔNG chạy lại chep_vai_tro_mau (sẽ trả lại quyền mà quản trị đã gỡ khỏi vai trò cũ).
insert into public.vai_tro (he_sinh_thai_id, ma, ten, mo_ta, he_thong, thu_tu)
select h.id, m.ma, m.ten, m.mo_ta, true, m.thu_tu
from public.he_sinh_thai h cross join public.vai_tro_mau m
where m.ma in ('quan_ly_phong_ban', 'quan_ly_khu_vuc', 'quan_ly_nhom')
on conflict do nothing;
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
select h.id, m.vai_tro, m.quyen, m.pham_vi
from public.he_sinh_thai h cross join public.vai_tro_quyen_mau m
where m.vai_tro in ('quan_ly_phong_ban', 'quan_ly_khu_vuc', 'quan_ly_nhom')
on conflict do nothing;

-- ═════════════ 3. Công ty tham gia module nào (thay cho "Khối") ═════════════
create table public.cong_ty_module (
  cong_ty_id uuid not null,
  module_id uuid not null,
  he_sinh_thai_id uuid not null,
  tao_luc timestamptz not null default now(),
  primary key (cong_ty_id, module_id),
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty(id, he_sinh_thai_id) on delete cascade,
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id) on delete cascade
);
create index cong_ty_module_module_idx on public.cong_ty_module (module_id);

insert into public.cong_ty_module (cong_ty_id, module_id, he_sinh_thai_id)
select c.id, m.id, c.he_sinh_thai_id from public.cong_ty c join public.module m on m.he_sinh_thai_id = c.he_sinh_thai_id;

-- Công ty mới dùng mọi module của HST; module mới mở cho mọi công ty (quản trị bỏ chọn sau).
create function public.cong_ty_module_moi() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_table_name = 'cong_ty' then
    insert into public.cong_ty_module (cong_ty_id, module_id, he_sinh_thai_id)
    select new.id, m.id, new.he_sinh_thai_id from public.module m where m.he_sinh_thai_id = new.he_sinh_thai_id
    on conflict do nothing;
  else
    insert into public.cong_ty_module (cong_ty_id, module_id, he_sinh_thai_id)
    select c.id, new.id, new.he_sinh_thai_id from public.cong_ty c where c.he_sinh_thai_id = new.he_sinh_thai_id
    on conflict do nothing;
  end if;
  return null;
end $$;
create trigger cong_ty_module_moi after insert on public.cong_ty for each row execute function public.cong_ty_module_moi();
create trigger cong_ty_module_moi after insert on public.module for each row execute function public.cong_ty_module_moi();
create trigger nhat_ky_cong_ty_module after insert or delete on public.cong_ty_module for each row execute function public.ghi_nhat_ky();

alter table public.cong_ty_module enable row level security;
create policy doc on public.cong_ty_module for select to authenticated
  using (cong_ty_id in (select public.cong_ty_cua_toi()));
revoke all on public.cong_ty_module from anon, authenticated;
grant select on public.cong_ty_module to authenticated;

-- Đặt danh sách công ty dùng một module (thay cả danh sách). Chỉ quản trị HST.
create function public.dat_cong_ty_module(p_module uuid, p_cong_ty uuid[]) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_ds uuid[] := coalesce(p_cong_ty, '{}');
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if exists (select 1 from unnest(v_ds) x where not exists (select 1 from public.cong_ty c where c.id = x and c.he_sinh_thai_id = v_hst)) then
    raise exception 'Công ty không thuộc hệ sinh thái này';
  end if;
  delete from public.cong_ty_module where module_id = p_module and not (cong_ty_id = any (v_ds));
  insert into public.cong_ty_module (cong_ty_id, module_id, he_sinh_thai_id)
  select x, p_module, v_hst from unnest(v_ds) x on conflict do nothing;
end $$;

-- Công ty không dùng module thì không tạo được bản ghi mới (bản ghi cũ vẫn xem được).
create function public.kiem_cong_ty_module() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.cong_ty_module where cong_ty_id = new.cong_ty_id and module_id = new.module_id) then
    raise exception 'Công ty này chưa dùng module này' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger kiem_cong_ty_module before insert on public.ban_ghi for each row execute function public.kiem_cong_ty_module();

revoke execute on function public.cong_ty_module_moi(), public.kiem_cong_ty_module() from public, anon, authenticated;
revoke execute on function public.dat_cong_ty_module(uuid, uuid[]) from public, anon;
grant execute on function public.dat_cong_ty_module(uuid, uuid[]) to authenticated;

commit;
