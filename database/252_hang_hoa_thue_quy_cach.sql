-- 252: HÀNG HOÁ THÊM VAT MẶC ĐỊNH + QUY CÁCH (QLCV1 products: vat %, kích thước Ngang/Cao/Sâu) — chọn hàng vào dòng báo giá tự điền thuế, quy cách.
--   luu_hang_hoa nhận thêm 'thue' (0–100) và 'quy_cach' (≤ 200); thiếu khoá thì giữ giá trị cũ (màn / CSV cũ lưu không xoá mất).
--   Giá vốn chưa thêm: số nhạy cảm, cần chốt ai được xem trước.
begin;

alter table public.hang_hoa
  add column thue numeric(5, 2) not null default 0 constraint hang_hoa_thue_check check (thue between 0 and 100),
  add column quy_cach text constraint hang_hoa_quy_cach_check check (quy_cach is null or length(quy_cach) <= 200);

CREATE OR REPLACE FUNCTION public.luu_hang_hoa(p_hst uuid, p_cong_ty uuid, p_ds jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
            dang_dung = coalesce((v ->> 'dang_dung')::boolean, true), sua_luc = now(),
            thue = case when v ? 'thue' then coalesce((v ->> 'thue')::numeric, 0) else thue end,
            quy_cach = case when v ? 'quy_cach' then nullif(trim(v ->> 'quy_cach'), '') else quy_cach end
          where id = (v ->> 'id')::uuid and he_sinh_thai_id = p_hst and cong_ty_id is not distinct from p_cong_ty
          returning id into v_id;
        if v_id is null then raise exception 'Không có hàng này trong phạm vi đang sửa'; end if;
      else
        insert into public.hang_hoa (he_sinh_thai_id, cong_ty_id, nhom_id, ma, ten, don_vi, gia_ban, mo_ta, dang_dung, thue, quy_cach)
        values (p_hst, p_cong_ty, v_nhom, trim(v ->> 'ma'), trim(v ->> 'ten'), coalesce(nullif(trim(v ->> 'don_vi'), ''), 'cái'),
          coalesce((v ->> 'gia_ban')::numeric, 0), nullif(trim(v ->> 'mo_ta'), ''), coalesce((v ->> 'dang_dung')::boolean, true),
          coalesce((v ->> 'thue')::numeric, 0), nullif(trim(v ->> 'quy_cach'), ''))
        on conflict (he_sinh_thai_id, cong_ty_id, ma) do update set ten = excluded.ten, don_vi = excluded.don_vi, gia_ban = excluded.gia_ban,
          nhom_id = excluded.nhom_id, mo_ta = excluded.mo_ta, dang_dung = excluded.dang_dung, sua_luc = now(),
          thue = case when v ? 'thue' then excluded.thue else public.hang_hoa.thue end,
          quy_cach = case when v ? 'quy_cach' then excluded.quy_cach else public.hang_hoa.quy_cach end;
      end if;
    exception
      when unique_violation then raise exception 'Dòng %: mã % đã có ở hàng khác', v_i, v ->> 'ma';
      when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range then
        raise exception 'Dòng %: dữ liệu không hợp lệ (mã chỉ gồm chữ, số, . _ / -; tên bắt buộc; giá ≥ 0; thuế 0–100%%; quy cách ≤ 200 ký tự)', v_i;
    end;
  end loop;
  return v_i;
end $function$;

commit;
