-- 065: DANH MỤC HÀNG HOÁ (CRM đợt 1, phiên B) — nền cho dòng hàng / báo giá đợt 2. Bản gọn của products + product_categories QLCV1
--   (bỏ giá vốn, tồn kho, kích thước, cấu trúc / linh kiện xưởng).
--   hang_hoa_nhom, hang_hoa: thuộc một HST; cong_ty_id null = dùng chung cả HST, có = riêng công ty đó. Mã hàng duy nhất trong phạm vi.
--   Đọc (RLS): hàng chung → thành viên HST; hàng riêng → thành viên công ty; quản trị HST thấy hết HST mình.
--   Ghi: chỉ qua luu_hang_hoa (thêm / sửa / nhập CSV). Hàng chung → quản trị HST; hàng riêng → quyền hang_hoa.quan_ly ở công ty đó
--   (mặc định vai trò quan_tri; quản trị HST luôn có). Không xoá: tắt "đang dùng" (dòng hàng đợt 2 sẽ trỏ tới).
--   Hoàn tác: 065_hang_hoa_rollback.sql.
begin;

insert into public.quyen (ma, nhom, ten, mo_ta, thu_tu) values
  ('hang_hoa.quan_ly', 'CRM — Kinh doanh', 'Quản lý hàng hoá', 'Thêm, sửa, nhập danh mục hàng hoá riêng của công ty', 309);
insert into public.vai_tro_quyen_mau (vai_tro, quyen) values ('quan_tri', 'hang_hoa.quan_ly');
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen)
  select v.he_sinh_thai_id, v.ma, 'hang_hoa.quan_ly' from public.vai_tro v where v.ma = 'quan_tri'
  on conflict do nothing;

create table public.hang_hoa_nhom (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid references public.cong_ty(id),
  ten text not null check (length(trim(ten)) between 1 and 100)
);
create unique index hang_hoa_nhom_ten_uq on public.hang_hoa_nhom (he_sinh_thai_id, cong_ty_id, lower(ten)) nulls not distinct;

create table public.hang_hoa (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid references public.cong_ty(id),
  nhom_id uuid references public.hang_hoa_nhom(id),
  ma text not null check (ma ~ '^[A-Za-z0-9._/-]{1,50}$'),
  ten text not null check (length(trim(ten)) between 1 and 255),
  don_vi text not null default 'cái' check (length(trim(don_vi)) between 1 and 30),
  gia_ban numeric(15, 0) not null default 0 check (gia_ban >= 0),
  mo_ta text check (length(mo_ta) <= 2000),
  dang_dung boolean not null default true,
  tao_luc timestamptz not null default now(),
  sua_luc timestamptz not null default now()
);
create unique index hang_hoa_ma_uq on public.hang_hoa (he_sinh_thai_id, cong_ty_id, ma) nulls not distinct;
create index hang_hoa_cong_ty_idx on public.hang_hoa (cong_ty_id);
create trigger nhat_ky_hang_hoa after insert or update or delete on public.hang_hoa for each row execute function public.ghi_nhat_ky();

-- Ai đọc được dòng (p_hst, p_cong_ty): dùng cho RLS của cả hai bảng.
create function public.thay_hang_hoa(p_hst uuid, p_cong_ty uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_hst in (select public.hst_toi_quan_tri())
    or (p_cong_ty is null and p_hst in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())))
    or p_cong_ty in (select public.cong_ty_cua_toi())
$$;

-- Ai ghi được phạm vi (p_hst, p_cong_ty): chung → quản trị HST; riêng → hang_hoa.quan_ly ở công ty đó (công ty phải thuộc p_hst).
create function public.quan_ly_hang_hoa(p_hst uuid, p_cong_ty uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select case when p_cong_ty is null then p_hst in (select public.hst_toi_quan_tri())
    else exists (select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id = p_hst)
      and public.co_quyen(p_cong_ty, 'hang_hoa.quan_ly') end
$$;

alter table public.hang_hoa_nhom enable row level security;
alter table public.hang_hoa enable row level security;
create policy doc on public.hang_hoa_nhom for select to authenticated using (public.thay_hang_hoa(he_sinh_thai_id, cong_ty_id));
create policy doc on public.hang_hoa for select to authenticated using (public.thay_hang_hoa(he_sinh_thai_id, cong_ty_id));
grant select on public.hang_hoa_nhom, public.hang_hoa to authenticated;

-- Thêm / sửa / nhập nhiều dòng vào một phạm vi. Mỗi phần tử: {id?, ma, ten, don_vi?, gia_ban?, nhom?, mo_ta?, dang_dung?}.
--   có id → sửa đúng dòng đó (phải cùng phạm vi); không id → theo mã: có thì sửa, chưa có thì thêm (nhập CSV chạy lại không nhân đôi).
--   nhom = tên nhóm: tìm trong phạm vi (riêng công ty trước, rồi nhóm chung), chưa có thì tạo ở phạm vi này; rỗng = bỏ nhóm.
--   Trả số dòng đã ghi. Lỗi một dòng → huỷ cả lô (báo số dòng).
create function public.luu_hang_hoa(p_hst uuid, p_cong_ty uuid, p_ds jsonb) returns int
language plpgsql security definer set search_path = '' as $$
declare v jsonb; v_i int := 0; v_nhom uuid; v_ten_nhom text; v_id uuid;
begin
  if not public.quan_ly_hang_hoa(p_hst, p_cong_ty) then
    raise exception '%', case when p_cong_ty is null then 'Chỉ quản trị hệ sinh thái sửa được hàng dùng chung'
      else 'Cần quyền Quản lý hàng hoá ở công ty này' end using errcode = '42501';
  end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách hàng không hợp lệ'; end if;
  if jsonb_array_length(p_ds) > 2000 then raise exception 'Mỗi lần tối đa 2000 dòng'; end if;
  if (select count(distinct upper(n ->> 'ma')) from jsonb_array_elements(p_ds) n) <> jsonb_array_length(p_ds) then
    raise exception 'Mã hàng bị trùng trong danh sách';
  end if;
  for v in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1;
    v_nhom := null; v_ten_nhom := nullif(trim(v ->> 'nhom'), '');
    if v_ten_nhom is not null then
      select id into v_nhom from public.hang_hoa_nhom
        where he_sinh_thai_id = p_hst and (cong_ty_id is null or cong_ty_id = p_cong_ty) and lower(ten) = lower(v_ten_nhom)
        order by cong_ty_id nulls last limit 1;
      if v_nhom is null then
        insert into public.hang_hoa_nhom (he_sinh_thai_id, cong_ty_id, ten) values (p_hst, p_cong_ty, v_ten_nhom) returning id into v_nhom;
      end if;
    end if;
    begin
      if (v ->> 'id') is not null then
        update public.hang_hoa set ma = trim(v ->> 'ma'), ten = trim(v ->> 'ten'), don_vi = coalesce(nullif(trim(v ->> 'don_vi'), ''), 'cái'),
            gia_ban = coalesce((v ->> 'gia_ban')::numeric, 0), nhom_id = v_nhom, mo_ta = nullif(trim(v ->> 'mo_ta'), ''),
            dang_dung = coalesce((v ->> 'dang_dung')::boolean, true), sua_luc = now()
          where id = (v ->> 'id')::uuid and he_sinh_thai_id = p_hst and cong_ty_id is not distinct from p_cong_ty
          returning id into v_id;
        if v_id is null then raise exception 'Không có hàng này trong phạm vi đang sửa'; end if;
      else
        insert into public.hang_hoa (he_sinh_thai_id, cong_ty_id, nhom_id, ma, ten, don_vi, gia_ban, mo_ta, dang_dung)
        values (p_hst, p_cong_ty, v_nhom, trim(v ->> 'ma'), trim(v ->> 'ten'), coalesce(nullif(trim(v ->> 'don_vi'), ''), 'cái'),
          coalesce((v ->> 'gia_ban')::numeric, 0), nullif(trim(v ->> 'mo_ta'), ''), coalesce((v ->> 'dang_dung')::boolean, true))
        on conflict (he_sinh_thai_id, cong_ty_id, ma) do update set ten = excluded.ten, don_vi = excluded.don_vi, gia_ban = excluded.gia_ban,
          nhom_id = excluded.nhom_id, mo_ta = excluded.mo_ta, dang_dung = excluded.dang_dung, sua_luc = now();
      end if;
    exception
      when unique_violation then raise exception 'Dòng %: mã % đã có ở hàng khác', v_i, v ->> 'ma';
      when check_violation or not_null_violation or invalid_text_representation then
        raise exception 'Dòng %: dữ liệu không hợp lệ (mã chỉ gồm chữ, số, . _ / -; tên bắt buộc; giá ≥ 0)', v_i;
    end;
  end loop;
  return v_i;
end $$;
revoke execute on function public.luu_hang_hoa(uuid, uuid, jsonb) from public, anon;
grant execute on function public.luu_hang_hoa(uuid, uuid, jsonb) to authenticated;
revoke execute on function public.quan_ly_hang_hoa(uuid, uuid) from public, anon;
grant execute on function public.quan_ly_hang_hoa(uuid, uuid) to authenticated;

insert into public.schema_migrations (ten) values ('065_hang_hoa');

commit;
