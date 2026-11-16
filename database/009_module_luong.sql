-- 009: MODULE + LUỒNG QUY TRÌNH (docs/04 §2.5, §3 — phần thiết kế; phần chạy bản ghi theo luồng làm ở Q2).
--   module / module_buoc : danh mục module của từng hệ sinh thái (CRM, Sản xuất, LĐVC chép từ mẫu; module tự tạo thêm sau)
--                          và các giai đoạn của nó. Loại giai đoạn là CỜ (bat_dau / thuong / thang / huy), không đoán theo tên.
--   luong                : một quy trình, giữ bản nháp đang vẽ trên canvas (ban_nhap jsonb).
--   luong_phien_ban      : bản đã phát hành, BẤT BIẾN; bản ghi sau này gắn vào một phiên bản và chạy hết đời theo nó.
--   Đọc: mọi thành viên của hệ sinh thái. Ghi: chỉ quản trị hệ sinh thái, qua hàm.
--   Đồ thị: { "nut": [{id, loai, x, y, module_id?, cau_hinh}], "canh": [{id, tu, tu_cong, den, cau_hinh}] }
--     loai nút: module | re_nhanh | duyet | thong_bao | ghi_chu
--     tu_cong : id giai đoạn (nút module) | id nhánh hoặc 'con_lai' (rẽ nhánh) | 'dong_y' / 'tu_choi' (duyệt) | 'ra' (thông báo)
begin;

-- ═════════════ 1. Module và giai đoạn ═════════════
create table public.module (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  ma text not null check (ma ~ '^[a-z][a-z0-9_]{1,39}$'),
  ten text not null check (length(trim(ten)) > 0),
  mo_ta text,
  mau text not null default 'xanh' check (mau in ('xanh', 'cam', 'luc', 'tim', 'hong', 'xam')),
  co_san boolean not null default false,     -- CRM / Sản xuất / LĐVC: có màn nghiệp vụ riêng
  dang_hoat_dong boolean not null default true,
  thu_tu int not null default 100,
  tao_luc timestamptz not null default now(),
  unique (he_sinh_thai_id, ma),
  unique (id, he_sinh_thai_id)
);
create table public.module_buoc (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null,
  he_sinh_thai_id uuid not null,
  ten text not null check (length(trim(ten)) > 0),
  loai text not null default 'thuong' check (loai in ('bat_dau', 'thuong', 'thang', 'huy')),
  thu_tu int not null,
  dang_hoat_dong boolean not null default true,  -- bỏ bước = ngừng, không xoá (luồng cũ còn trỏ tới)
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id)
);
create index module_buoc_module_idx on public.module_buoc (module_id, thu_tu);

create table public.module_mau (
  ma text primary key, ten text not null, mo_ta text, mau text not null, thu_tu int not null
);
create table public.module_buoc_mau (
  module_ma text not null references public.module_mau(ma), ten text not null, loai text not null, thu_tu int not null,
  primary key (module_ma, thu_tu)
);
insert into public.module_mau values
  ('crm', 'CRM — Kinh doanh', 'Khách hàng, cơ hội, báo giá, hợp đồng', 'xanh', 10),
  ('san_xuat', 'Sản xuất', 'Lệnh sản xuất tại xưởng, kiểm tra chất lượng', 'cam', 20),
  ('ldvc', 'Lắp đặt – Vận chuyển', 'Giao hàng, lắp đặt tại công trình, nghiệm thu', 'luc', 30);
insert into public.module_buoc_mau values
  ('crm', 'Tiếp nhận', 'bat_dau', 1), ('crm', 'Tư vấn – khảo sát', 'thuong', 2), ('crm', 'Thiết kế – báo giá', 'thuong', 3),
  ('crm', 'Chốt hợp đồng', 'thang', 4), ('crm', 'Thua / huỷ', 'huy', 5),
  ('san_xuat', 'Tiếp nhận lệnh', 'bat_dau', 1), ('san_xuat', 'Bóc tách kỹ thuật', 'thuong', 2), ('san_xuat', 'Gia công', 'thuong', 3),
  ('san_xuat', 'Kiểm tra chất lượng', 'thuong', 4), ('san_xuat', 'Hoàn thành – đóng gói', 'thang', 5), ('san_xuat', 'Huỷ lệnh', 'huy', 6),
  ('ldvc', 'Tiếp nhận', 'bat_dau', 1), ('ldvc', 'Lên lịch giao', 'thuong', 2), ('ldvc', 'Vận chuyển', 'thuong', 3),
  ('ldvc', 'Lắp đặt', 'thuong', 4), ('ldvc', 'Nghiệm thu – bàn giao', 'thang', 5), ('ldvc', 'Huỷ', 'huy', 6);

create function public.chep_module_mau(p_hst uuid) returns void
language sql security definer set search_path = '' as $$
  insert into public.module (he_sinh_thai_id, ma, ten, mo_ta, mau, co_san, thu_tu)
    select p_hst, ma, ten, mo_ta, mau, true, thu_tu from public.module_mau on conflict do nothing;
  insert into public.module_buoc (module_id, he_sinh_thai_id, ten, loai, thu_tu)
    select m.id, p_hst, b.ten, b.loai, b.thu_tu
    from public.module_buoc_mau b join public.module m on m.he_sinh_thai_id = p_hst and m.ma = b.module_ma
    where not exists (select 1 from public.module_buoc x where x.module_id = m.id);
$$;
select public.chep_module_mau(id) from public.he_sinh_thai;

create or replace function public.he_sinh_thai_moi() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform public.chep_vai_tro_mau(new.id);
  perform public.chep_module_mau(new.id);
  return new;
end $$;

-- Tạo / sửa module và danh sách giai đoạn (theo thứ tự mảng). Bước có id thì sửa, không id thì thêm,
-- bước cũ không còn trong mảng thì NGỪNG (luồng đã phát hành vẫn trỏ được tới).
create function public.luu_module(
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

-- ═════════════ 2. Luồng và phiên bản ═════════════
create table public.luong (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  ten text not null check (length(trim(ten)) > 0),
  mo_ta text,
  ban_nhap jsonb not null default '{"nut": [], "canh": []}',
  sua_luc timestamptz not null default now(),
  sua_boi uuid references public.nhan_vien(id),
  dang_hoat_dong boolean not null default true,
  tao_luc timestamptz not null default now(),
  unique (id, he_sinh_thai_id)
);
create table public.luong_phien_ban (
  id uuid primary key default gen_random_uuid(),
  luong_id uuid not null,
  he_sinh_thai_id uuid not null,
  so int not null,
  do_thi jsonb not null,
  phat_hanh_luc timestamptz not null default now(),
  phat_hanh_boi uuid references public.nhan_vien(id),
  foreign key (luong_id, he_sinh_thai_id) references public.luong(id, he_sinh_thai_id),
  unique (luong_id, so)
);

-- Lỗi của một đồ thị (rỗng = phát hành được). nut_id để canvas tô đỏ đúng nút.
-- Chạy bằng quyền NGƯỜI GỌI (không security definer): RLS chỉ cho thấy module / vai trò của hệ sinh thái mình.
create function public.kiem_tra_luong(p_hst uuid, p_do_thi jsonb) returns table (nut_id text, loi text)
language sql stable set search_path = '' as $$
  with nut as (
    select n ->> 'id' id, n ->> 'loai' loai, n ->> 'module_id' module_id, coalesce(n -> 'cau_hinh', '{}') cau_hinh
    from jsonb_array_elements(coalesce(p_do_thi -> 'nut', '[]')) n
  ), canh as (
    select c ->> 'tu' tu, c ->> 'tu_cong' tu_cong, c ->> 'den' den from jsonb_array_elements(coalesce(p_do_thi -> 'canh', '[]')) c
  ), chay as (select * from nut where loai <> 'ghi_chu')
  select null, 'Quy trình cần ít nhất một module' where not exists (select 1 from nut where loai = 'module')
  union all
  select id, 'Loại nút không hợp lệ' from nut where loai not in ('module', 're_nhanh', 'duyet', 'thong_bao', 'ghi_chu')
  union all
  select id, 'Chưa chọn module hoặc module đã ngừng' from nut
  where loai = 'module' and not exists (select 1 from public.module m where m.id::text = nut.module_id
                                        and m.he_sinh_thai_id = p_hst and m.dang_hoat_dong)
  union all
  select c.tu, 'Có đường nối tới nút không tồn tại' from canh c
  where not exists (select 1 from chay where id = c.tu) or not exists (select 1 from chay where id = c.den)
  union all
  select c.tu, 'Nút không được nối vào chính nó' from canh c where c.tu = c.den
  union all
  select c.tu, 'Đường nối phải đi ra từ một giai đoạn đang dùng của module' from canh c join nut on nut.id = c.tu
  where nut.loai = 'module' and not exists (select 1 from public.module_buoc b where b.id::text = c.tu_cong
                                            and b.module_id::text = nut.module_id and b.dang_hoat_dong)
  union all
  select c.tu, 'Cổng ra không hợp lệ' from canh c join nut on nut.id = c.tu
  where (nut.loai = 'duyet' and c.tu_cong not in ('dong_y', 'tu_choi'))
     or (nut.loai = 'thong_bao' and c.tu_cong <> 'ra')
     or (nut.loai = 're_nhanh' and c.tu_cong <> 'con_lai' and not exists (
           select 1 from jsonb_array_elements(coalesce(nut.cau_hinh -> 'nhanh', '[]')) b where b ->> 'id' = c.tu_cong))
  union all
  select id, 'Nút cần có đường vào' from chay where loai <> 'module' and not exists (select 1 from canh where den = chay.id)
  union all
  select id, 'Nút cần có đường ra' from chay where loai = 're_nhanh' and not exists (select 1 from canh where tu = chay.id)
  union all
  select id, 'Nút duyệt cần nhánh "Đồng ý"' from chay
  where loai = 'duyet' and not exists (select 1 from canh where tu = chay.id and tu_cong = 'dong_y')
  union all
  select id, 'Chưa chọn vai trò duyệt' from chay
  where loai = 'duyet' and not exists (select 1 from public.vai_tro v where v.he_sinh_thai_id = p_hst and v.ma = chay.cau_hinh ->> 'vai_tro')
  union all
  select id, 'Module chưa nối với bước nào khác' from chay
  where loai = 'module' and (select count(*) from chay) > 1
    and not exists (select 1 from canh where tu = chay.id or den = chay.id)
$$;

-- Lưu bản nháp (tạo mới nếu p_id null). Không kiểm luật ở đây để vẽ dở vẫn lưu được.
create function public.luu_luong(p_hst uuid, p_id uuid, p_ten text, p_mo_ta text, p_do_thi jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid := p_id;
begin
  perform public.kiem_quan_tri_hst(p_hst);
  if p_do_thi is not null then
    if jsonb_typeof(p_do_thi -> 'nut') <> 'array' or jsonb_typeof(p_do_thi -> 'canh') <> 'array' then
      raise exception 'Đồ thị không hợp lệ';
    end if;
    if jsonb_array_length(p_do_thi -> 'nut') > 200 or jsonb_array_length(p_do_thi -> 'canh') > 400
       or octet_length(p_do_thi::text) > 500000 then
      raise exception 'Quy trình quá lớn (tối đa 200 nút, 400 đường nối)';
    end if;
  end if;
  if v_id is null then
    insert into public.luong (he_sinh_thai_id, ten, mo_ta, ban_nhap, sua_boi)
    values (p_hst, p_ten, p_mo_ta, coalesce(p_do_thi, '{"nut": [], "canh": []}'), public.toi()) returning id into v_id;
  else
    update public.luong set ten = coalesce(p_ten, ten), mo_ta = coalesce(p_mo_ta, mo_ta),
      ban_nhap = coalesce(p_do_thi, ban_nhap), sua_luc = now(), sua_boi = public.toi()
    where id = v_id and he_sinh_thai_id = p_hst;
    if not found then raise exception 'Không có quy trình này'; end if;
  end if;
  return v_id;
end $$;

create function public.phat_hanh_luong(p_id uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare v public.luong; v_so int; v_loi text;
begin
  select * into v from public.luong where id = p_id;
  if not found then raise exception 'Không có quy trình này'; end if;
  perform public.kiem_quan_tri_hst(v.he_sinh_thai_id);
  select string_agg(distinct loi, '; ') into v_loi from public.kiem_tra_luong(v.he_sinh_thai_id, v.ban_nhap);
  if v_loi is not null then raise exception 'Chưa phát hành được: %', v_loi; end if;
  select coalesce(max(so), 0) + 1 into v_so from public.luong_phien_ban where luong_id = p_id;
  insert into public.luong_phien_ban (luong_id, he_sinh_thai_id, so, do_thi, phat_hanh_boi)
  values (p_id, v.he_sinh_thai_id, v_so, v.ban_nhap, public.toi());
  return v_so;
end $$;

-- ═════════════ 3. Nhật ký, RLS, GRANT ═════════════
create trigger nhat_ky_module after insert or update on public.module for each row execute function public.ghi_nhat_ky();
create trigger nhat_ky_module_buoc after insert or update on public.module_buoc for each row execute function public.ghi_nhat_ky();
-- bản nháp lưu liên tục khi vẽ → chỉ ghi lúc tạo; mỗi lần phát hành ghi trọn đồ thị
create trigger nhat_ky_luong after insert on public.luong for each row execute function public.ghi_nhat_ky();
create trigger nhat_ky_luong_phien_ban after insert on public.luong_phien_ban for each row execute function public.ghi_nhat_ky();

alter table public.module enable row level security;
alter table public.module_buoc enable row level security;
alter table public.module_mau enable row level security;
alter table public.module_buoc_mau enable row level security;
alter table public.luong enable row level security;
alter table public.luong_phien_ban enable row level security;
create policy doc on public.module for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
create policy doc on public.module_buoc for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
create policy doc on public.luong for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
create policy doc on public.luong_phien_ban for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
grant select on public.module, public.module_buoc, public.luong, public.luong_phien_ban to authenticated;

revoke execute on function public.chep_module_mau(uuid) from public, anon, authenticated;
revoke execute on function public.luu_module(uuid, uuid, text, text, text, jsonb, boolean), public.kiem_tra_luong(uuid, jsonb),
  public.luu_luong(uuid, uuid, text, text, jsonb), public.phat_hanh_luong(uuid) from public, anon;
grant execute on function public.luu_module(uuid, uuid, text, text, text, jsonb, boolean), public.kiem_tra_luong(uuid, jsonb),
  public.luu_luong(uuid, uuid, text, text, jsonb), public.phat_hanh_luong(uuid) to authenticated;

commit;
