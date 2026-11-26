-- 054: CÀI ĐẶT MODULE — NGUỒN LEAD + HẠN XỬ LÝ THEO GIAI ĐOẠN (trang Cài đặt CRM, bản gọn của QLCV1)
--   1. module_nguon: danh mục nguồn của module (mã = doi_tac.nguon, tên hiển thị, thứ tự, bật/tắt). Chỉ là nhãn + bật/tắt,
--      KHÔNG đổi doi_tac.nguon (vẫn là mã text). Đọc: thành viên HST (RLS như module_buoc); ghi: luu_module_nguon, chỉ quản trị HST.
--      Chuyển dữ liệu: mỗi module crm / marketing hiện có được 4 nguồn sẵn; HST mới tự có qua chep_module_mau.
--   2. module_buoc.han_ngay: số ngày tới hạn mặc định khi thẻ vào giai đoạn (null = không đặt). dat_han_buoc chỉ quản trị HST.
--      tao_ban_ghi / chuyen_buoc (bản 015, chép nguyên) thêm một dòng: thẻ vào giai đoạn có han_ngay mà chưa có han_chot
--      → han_chot = hôm nay (giờ VN) + han_ngay. Thẻ đã có hạn thì giữ.
--   Hoàn tác: 054_cai_dat_module_rollback.sql.
begin;

-- ═════════════ 1. Nguồn lead theo module ═════════════
create table public.module_nguon (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null,
  he_sinh_thai_id uuid not null,
  ma text not null check (ma ~ '^[a-z_]{1,30}$'),
  ten text not null check (length(trim(ten)) > 0),
  thu_tu int not null default 0,
  dang_dung boolean not null default true,
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id),
  unique (module_id, ma)
);
alter table public.module_nguon enable row level security;
create policy doc on public.module_nguon for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
grant select on public.module_nguon to authenticated;

-- Thay cả danh sách theo thứ tự mảng: có thì sửa, chưa có thì thêm, không còn trong mảng thì xoá (chỉ là nhãn, khách vẫn giữ mã).
create function public.luu_module_nguon(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_n jsonb; v_i int := 0;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách nguồn không hợp lệ'; end if;
  if jsonb_array_length(p_ds) > 50 then raise exception 'Tối đa 50 nguồn'; end if;
  if (select count(distinct n ->> 'ma') from jsonb_array_elements(p_ds) n) <> jsonb_array_length(p_ds) then
    raise exception 'Mã nguồn bị trùng';
  end if;
  delete from public.module_nguon where module_id = p_module
    and ma not in (select coalesce(n ->> 'ma', '') from jsonb_array_elements(p_ds) n);
  for v_n in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1;
    insert into public.module_nguon (module_id, he_sinh_thai_id, ma, ten, thu_tu, dang_dung)
    values (p_module, v_hst, v_n ->> 'ma', trim(v_n ->> 'ten'), v_i, coalesce((v_n ->> 'dang_dung')::boolean, true))
    on conflict (module_id, ma) do update set ten = excluded.ten, thu_tu = excluded.thu_tu, dang_dung = excluded.dang_dung;
  end loop;
end $$;
revoke execute on function public.luu_module_nguon(uuid, jsonb) from public, anon;
grant execute on function public.luu_module_nguon(uuid, jsonb) to authenticated;

-- Chuyển dữ liệu: module crm / marketing đang có
insert into public.module_nguon (module_id, he_sinh_thai_id, ma, ten, thu_tu)
select m.id, m.he_sinh_thai_id, n.ma, n.ten, n.thu_tu
from public.module m cross join (values ('facebook', 'Facebook', 1), ('zalo', 'Zalo', 2), ('nhap_tay', 'Nhập tay', 3), ('khac', 'Khác', 4)) n(ma, ten, thu_tu)
where m.ma in ('crm', 'marketing') on conflict do nothing;

-- như 029, thêm nguồn sẵn cho crm / marketing của HST mới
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

-- ═════════════ 2. Hạn xử lý theo giai đoạn ═════════════
alter table public.module_buoc add column han_ngay int check (han_ngay between 0 and 365);

create function public.dat_han_buoc(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_b jsonb;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách hạn không hợp lệ'; end if;
  for v_b in select * from jsonb_array_elements(p_ds) loop
    update public.module_buoc set han_ngay = (v_b ->> 'han_ngay')::int
    where id = (v_b ->> 'buoc_id')::uuid and module_id = p_module;
    if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  end loop;
end $$;
revoke execute on function public.dat_han_buoc(uuid, jsonb) from public, anon;
grant execute on function public.dat_han_buoc(uuid, jsonb) to authenticated;

-- như 015, thêm: chưa có hạn + giai đoạn có han_ngay → han_chot = hôm nay VN + han_ngay
create or replace function public.tao_ban_ghi(p_cong_ty uuid, p_module uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  m public.module; c public.cong_ty; r public.ban_ghi; v_buoc public.module_buoc; v_gia numeric; v_id uuid;
begin
  select * into c from public.cong_ty where id = p_cong_ty;
  select * into m from public.module where id = p_module and he_sinh_thai_id = c.he_sinh_thai_id and dang_hoat_dong;
  if not found or not exists (select 1 from public.quyen where module = m.ma) then raise exception 'Không có module này'; end if;
  r := jsonb_populate_record(null::public.ban_ghi, p_du_lieu);
  if (p_du_lieu ->> 'buoc_id') is not null then
    select * into v_buoc from public.module_buoc where id = r.buoc_id and module_id = m.id and dang_hoat_dong and loai in ('bat_dau', 'thuong');
  else
    select * into v_buoc from public.module_buoc where module_id = m.id and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
  end if;
  if v_buoc.id is null then raise exception 'Giai đoạn không hợp lệ (không tạo thẳng vào giai đoạn kết thúc)'; end if;
  if r.han_chot is null and v_buoc.han_ngay is not null then
    r.han_chot := (now() at time zone 'Asia/Ho_Chi_Minh')::date + v_buoc.han_ngay;
  end if;

  r.phu_trach_id := case when p_du_lieu ? 'phu_trach_id' then r.phu_trach_id else public.toi() end;
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id
  from public.kiem_vi_tri_ban_ghi(p_cong_ty, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, true) p;
  if not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.tao', null, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Không có quyền tạo bản ghi ở vị trí này' using errcode = '42501';
  end if;
  v_gia := (p_du_lieu ->> 'gia_tri')::numeric;
  if v_gia is not null and not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.xem_nhay_cam', null, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Không có quyền nhập giá trị tiền' using errcode = '42501';
  end if;

  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || p_module::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao)
  values (c.he_sinh_thai_id, p_cong_ty, m.id, v_buoc.id,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = m.id), 0) + 1,
          r.tieu_de, r.mo_ta, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, r.han_chot, coalesce(r.uu_tien, 'thuong'), public.toi())
  returning id into v_id;
  -- người tạo khác người phụ trách vẫn theo dõi được (phạm vi "tham_gia")
  if public.toi() is distinct from r.phu_trach_id and public.toi() is not null then
    insert into public.ban_ghi_nguoi values (v_id, public.toi(), 'theo_doi');
  end if;
  if v_gia is not null then insert into public.ban_ghi_nhay_cam values (v_id, v_gia); end if;
  return v_id;
end $$;

-- như 015, thêm: thẻ chưa có hạn vào giai đoạn có han_ngay → đặt hạn; đã có hạn thì giữ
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

insert into public.schema_migrations (ten) values ('054_cai_dat_module');
commit;
