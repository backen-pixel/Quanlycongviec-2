-- 022: QUYỀN RIÊNG TỪNG NGƯỜI — thêm / bớt quyền so với vai trò, theo (nhân viên, công ty).
--   quyen_rieng.pham_vi = một phạm vi  → cấp thêm / đổi phạm vi; = null → bớt (không có quyền dù vai trò có).
--   Giữ theo công ty (không theo dòng thanh_vien) để chuyển phòng ban trong công ty không mất cấu hình.
--   Vai trò Quản lý công ty (quan_tri) bỏ qua quyền riêng: luôn toàn quyền, công ty không mất người quản trị.
--   Chỉ quản lý HST đặt được (giống ma trận vai trò) — chặn nhân sự tự nâng quyền cho người khác.
--   Mọi đường quyết định quyền (co_quyen, trong_pham_vi, pham_vi_ban_ghi) đi qua pham_vi_hieu_luc().
begin;

create table public.quyen_rieng (
  he_sinh_thai_id uuid not null,
  nhan_vien_id uuid not null,
  cong_ty_id uuid not null,
  quyen text not null references public.quyen(ma),
  pham_vi text check (pham_vi in ('ca_nhan', 'tham_gia', 'phong_ban', 'khu_vuc', 'cong_ty')),
  tao_luc timestamptz not null default now(),
  primary key (nhan_vien_id, cong_ty_id, quyen),
  foreign key (nhan_vien_id, he_sinh_thai_id) references public.nhan_vien(id, he_sinh_thai_id) on delete cascade,
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty(id, he_sinh_thai_id)
);
create trigger nhat_ky_quyen_rieng after insert or update or delete on public.quyen_rieng
  for each row execute function public.ghi_nhat_ky();

alter table public.quyen_rieng enable row level security;
create policy doc on public.quyen_rieng for select to authenticated using (
  nhan_vien_id = (select public.toi())
  or he_sinh_thai_id in (select public.hst_toi_quan_tri())
  or public.co_quyen_tren_nv(nhan_vien_id, 'nhan_vien.xem'));
revoke all on public.quyen_rieng from anon, authenticated;
grant select on public.quyen_rieng to authenticated;

-- Phạm vi thực tế của một quyền cho một vị trí: quyền riêng (nếu có) thắng vai trò. null = không có quyền.
create function public.pham_vi_hieu_luc(p_hst uuid, p_vai_tro text, p_nv uuid, p_cong_ty uuid, p_quyen text) returns text
language sql stable security definer set search_path = '' as $$
  select case when r.nhan_vien_id is not null and p_vai_tro <> 'quan_tri' then r.pham_vi else vq.pham_vi end
  from (select 1) x
  left join public.quyen_rieng r on r.nhan_vien_id = p_nv and r.cong_ty_id = p_cong_ty and r.quyen = p_quyen
  left join public.vai_tro_quyen vq on vq.he_sinh_thai_id = p_hst and vq.vai_tro = p_vai_tro and vq.quyen = p_quyen
$$;

create or replace function public.co_quyen(p_cong_ty uuid, p_quyen text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.thanh_vien tv
    where tv.nhan_vien_id = public.toi() and tv.cong_ty_id = p_cong_ty
      and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)
      and public.pham_vi_hieu_luc(tv.he_sinh_thai_id, tv.vai_tro, tv.nhan_vien_id, tv.cong_ty_id, p_quyen) is not null
  ) or exists (
    select 1 from public.cong_ty c
    where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())
  )
$$;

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
    cross join lateral (select public.pham_vi_hieu_luc(toi.he_sinh_thai_id, toi.vai_tro, toi.nhan_vien_id, toi.cong_ty_id, p_quyen) pv) h
    where toi.nhan_vien_id = public.toi() and toi.cong_ty_id = p_cong_ty
      and toi.tu_ngay <= current_date and (toi.den_ngay is null or toi.den_ngay >= current_date)
      and h.pv is not null
      and (p_nv = toi.nhan_vien_id or case h.pv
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
    cross join lateral (select public.pham_vi_hieu_luc(toi.he_sinh_thai_id, toi.vai_tro, toi.nhan_vien_id, toi.cong_ty_id, p_quyen) pv) h
    where toi.nhan_vien_id = public.toi() and toi.cong_ty_id = p_cong_ty
      and toi.tu_ngay <= current_date and (toi.den_ngay is null or toi.den_ngay >= current_date)
      and h.pv is not null
      and (p_phu_trach = toi.nhan_vien_id or case h.pv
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

-- Đặt cả bộ quyền riêng của một người ở một công ty: { "mã quyền": "phạm vi" | null (= bớt) }. Không gửi = theo vai trò.
create function public.dat_quyen_rieng(p_nv uuid, p_cong_ty uuid, p_quyen jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_q jsonb := coalesce(p_quyen, '{}');
begin
  select he_sinh_thai_id into v_hst from public.cong_ty where id = p_cong_ty;
  perform public.kiem_quan_tri_hst(v_hst);
  if jsonb_typeof(v_q) <> 'object' then raise exception 'Dữ liệu quyền không hợp lệ'; end if;
  if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty) then
    raise exception 'Người này không thuộc công ty này';
  end if;
  if exists (
    select 1 from jsonb_each(v_q) e left join public.quyen q on q.ma = e.key
    where q.ma is null
       or (jsonb_typeof(e.value) <> 'null' and (e.value #>> '{}') not in ('ca_nhan', 'tham_gia', 'phong_ban', 'khu_vuc', 'cong_ty'))
       or (jsonb_typeof(e.value) <> 'null' and not q.ap_pham_vi and (e.value #>> '{}') <> 'cong_ty')
  ) then
    raise exception 'Quyền hoặc phạm vi không hợp lệ';
  end if;
  delete from public.quyen_rieng where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty and not (v_q ? quyen);
  insert into public.quyen_rieng (he_sinh_thai_id, nhan_vien_id, cong_ty_id, quyen, pham_vi)
    select v_hst, p_nv, p_cong_ty, e.key, e.value #>> '{}' from jsonb_each(v_q) e
  on conflict (nhan_vien_id, cong_ty_id, quyen) do update set pham_vi = excluded.pham_vi
    where public.quyen_rieng.pham_vi is distinct from excluded.pham_vi;
end $$;

revoke execute on function public.pham_vi_hieu_luc(uuid, text, uuid, uuid, text) from public, anon, authenticated;
revoke execute on function public.dat_quyen_rieng(uuid, uuid, jsonb) from public, anon;
grant execute on function public.dat_quyen_rieng(uuid, uuid, jsonb) to authenticated;

commit;
