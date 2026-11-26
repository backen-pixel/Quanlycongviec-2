-- 085: KHỐI DÒNG HÀNG trên thẻ (docs/10 đợt B, docs/14 #8) — ban_ghi_dong ← hang_hoa (065).
--   · Mỗi dòng: hàng (tuỳ chọn, trỏ danh mục), tên, đơn vị, số lượng, đơn giá, chiết khấu %, thuế %. Thành tiền / tiền thuế tự tính.
--   · Giá là dữ liệu nhạy cảm như ban_ghi_nhay_cam: bảng KHÔNG có policy, chỉ đọc/ghi qua hàm. Đọc cần "xem_nhay_cam" (ghi nhật ký XEM),
--     ghi cần "sua" + "xem_nhay_cam".
--   · Lưu dòng hàng (thẻ còn ≥ 1 dòng) → giá trị thẻ (ban_ghi_nhay_cam.gia_tri) = tổng sau thuế. Xoá hết dòng → giữ giá trị cũ.
--   · Bật khối bằng khoá "chung_tu" trong module.chuc_nang (đặt thẳng cho CRM ở đây; chưa thêm vào dat_chuc_nang_module để khỏi
--     đụng bản 061 của phiên Tệp/Việc — gộp xong thì thêm 'chung_tu' vào mảng khoá đó).
--   Cần 065. Hoàn tác: 085_dong_hang_rollback.sql.
begin;

create table public.ban_ghi_dong (
  id uuid primary key default gen_random_uuid(),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  thu_tu int not null,
  hang_hoa_id uuid references public.hang_hoa(id),
  ten text not null check (length(trim(ten)) between 1 and 255),
  don_vi text not null default 'cái' check (length(trim(don_vi)) between 1 and 30),
  so_luong numeric(14, 3) not null check (so_luong > 0),
  don_gia numeric(15, 0) not null check (don_gia >= 0),
  chiet_khau numeric(5, 2) not null default 0 check (chiet_khau between 0 and 100),
  thue numeric(5, 2) not null default 0 check (thue between 0 and 100),
  thanh_tien numeric(16, 0) generated always as (round(so_luong * don_gia * (100 - chiet_khau) / 100)) stored,
  tien_thue numeric(16, 0) generated always as (round(round(so_luong * don_gia * (100 - chiet_khau) / 100) * thue / 100)) stored
);
create index ban_ghi_dong_idx on public.ban_ghi_dong (ban_ghi_id, thu_tu);
alter table public.ban_ghi_dong enable row level security;   -- không policy: chỉ qua hàm
revoke all on public.ban_ghi_dong from anon, authenticated;

-- Dòng hàng của thẻ + tổng. Cần quyền xem tiền; mỗi lần đọc ghi một dòng nhật ký XEM.
create function public.ds_dong_ban_ghi(p_ban_ghi uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem_nhay_cam') then
    raise exception 'Cần quyền "Xem giá trị tiền" của thẻ này' using errcode = '42501';
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_dong', p_ban_ghi::text, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  return (select jsonb_build_object(
      'dong', coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'hang_hoa_id', d.hang_hoa_id, 'ma', h.ma, 'ten', d.ten, 'don_vi', d.don_vi,
          'so_luong', d.so_luong, 'don_gia', d.don_gia, 'chiet_khau', d.chiet_khau, 'thue', d.thue,
          'thanh_tien', d.thanh_tien, 'tien_thue', d.tien_thue) order by d.thu_tu) filter (where d.id is not null), '[]'),
      'tong_truoc_thue', coalesce(sum(d.thanh_tien), 0), 'tien_thue', coalesce(sum(d.tien_thue), 0),
      'tong', coalesce(sum(d.thanh_tien + d.tien_thue), 0),
      'sua', public.co_quyen_ban_ghi(p_ban_ghi, 'sua'))
    from (select 1) x left join public.ban_ghi_dong d on d.ban_ghi_id = p_ban_ghi left join public.hang_hoa h on h.id = d.hang_hoa_id);
end $$;

-- Thay cả danh sách dòng hàng của thẻ. Phần tử: {hang_hoa_id?, ten?, don_vi?, so_luong, don_gia?, chiet_khau?, thue?}.
--   Có hang_hoa_id: hàng phải là hàng chung của HST hoặc hàng riêng công ty của thẻ; thiếu tên / đơn vị / đơn giá thì lấy từ danh mục.
--   Trả tổng sau thuế.
create function public.luu_dong_ban_ghi(p_ban_ghi uuid, p_ds jsonb) returns numeric
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v jsonb; h public.hang_hoa; v_i int := 0; v_tong numeric; v_cu numeric;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi for update;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem_nhay_cam') then
    raise exception 'Cần quyền sửa thẻ và "Xem giá trị tiền" để sửa dòng hàng' using errcode = '42501';
  end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách dòng hàng không hợp lệ'; end if;
  if jsonb_array_length(p_ds) > 200 then raise exception 'Mỗi thẻ tối đa 200 dòng hàng'; end if;
  delete from public.ban_ghi_dong where ban_ghi_id = p_ban_ghi;
  for v in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1;
    h := null;
    if nullif(v ->> 'hang_hoa_id', '') is not null then
      select * into h from public.hang_hoa where id = (v ->> 'hang_hoa_id')::uuid
        and he_sinh_thai_id = b.he_sinh_thai_id and (cong_ty_id is null or cong_ty_id = b.cong_ty_id);
      if not found then raise exception 'Dòng %: hàng không có trong danh mục của công ty này', v_i; end if;
    end if;
    begin
      insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue)
      values (p_ban_ghi, v_i, h.id, coalesce(nullif(trim(v ->> 'ten'), ''), h.ten), coalesce(nullif(trim(v ->> 'don_vi'), ''), h.don_vi, 'cái'),
        (v ->> 'so_luong')::numeric, coalesce((v ->> 'don_gia')::numeric, h.gia_ban), coalesce((v ->> 'chiet_khau')::numeric, 0),
        coalesce((v ->> 'thue')::numeric, 0));
    exception when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range then
      raise exception 'Dòng %: dữ liệu không hợp lệ (cần tên, số lượng > 0, đơn giá ≥ 0, chiết khấu / thuế 0–100%%)', v_i;
    end;
  end loop;

  select sum(thanh_tien + tien_thue) into v_tong from public.ban_ghi_dong where ban_ghi_id = p_ban_ghi;
  if v_tong is not null then
    select gia_tri into v_cu from public.ban_ghi_nhay_cam where ban_ghi_id = p_ban_ghi;
    if v_cu is distinct from v_tong then
      insert into public.ban_ghi_nhay_cam values (p_ban_ghi, v_tong) on conflict (ban_ghi_id) do update set gia_tri = excluded.gia_tri;
      insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
      values (auth.uid(), 'ban_ghi_nhay_cam', p_ban_ghi::text, 'UPDATE', jsonb_build_object('cot_doi', jsonb_build_array('gia_tri'), 'tu', 'dong_hang'),
              b.cong_ty_id, b.he_sinh_thai_id);
    end if;
  end if;
  return coalesce(v_tong, 0);
end $$;

revoke execute on function public.ds_dong_ban_ghi(uuid), public.luu_dong_ban_ghi(uuid, jsonb) from public, anon;
grant execute on function public.ds_dong_ban_ghi(uuid), public.luu_dong_ban_ghi(uuid, jsonb) to authenticated;

-- Bật khối cho CRM (module đang có + mẫu cho HST mới)
update public.module set chuc_nang = chuc_nang || '{"chung_tu": true}' where ma = 'crm';
update public.module_mau set chuc_nang = chuc_nang || '{"chung_tu": true}' where ma = 'crm';

insert into public.schema_migrations (ten) values ('085_dong_hang');

commit;
