-- 247: NGƯỜI CHỊU TRÁCH NHIỆM THEO LOẠI PHÁT SINH (QLCV1 "Setup phát sinh": nguoi_phu_trach_list) — để lệnh "/task <Loại>: nội dung"
--   trong bình luận tạo việc phát sinh ngay, người nhận lấy theo loại (người đầu = chịu trách nhiệm chính, còn lại = cùng làm).
--   module_phat_sinh_loai.nguoi_phu_trach uuid[] (≤ 10, giữ thứ tự, bỏ trùng); luu_module_phat_sinh_loai nhận thêm khoá 'nguoi_phu_trach'
--   (thiếu khoá = giữ nguyên danh sách cũ, để màn cũ lưu không xoá mất người). Chỉ nhận nhân viên cùng hệ sinh thái của module.
begin;

alter table public.module_phat_sinh_loai add column nguoi_phu_trach uuid[] not null default '{}'
  constraint module_phat_sinh_loai_nguoi_phu_trach_check check (cardinality(nguoi_phu_trach) <= 10);

create or replace function public.luu_module_phat_sinh_loai(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v jsonb; v_i int := 0; v_giu uuid[] := '{}'; v_id uuid; v_nguoi uuid[];
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) > 50 then raise exception 'Tối đa 50 loại phát sinh'; end if;
  for v in select * from jsonb_array_elements(p_ds) where nullif(value ->> 'id', '') is not null loop
    v_giu := v_giu || (v ->> 'id')::uuid;
  end loop;
  delete from public.module_phat_sinh_loai where module_id = p_module and id <> all (v_giu);
  for v in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1; v_id := null; v_nguoi := null;
    if (v ->> 'han_ngay')::int not between 0 and 365 then raise exception 'Loại %: hạn mặc định 0–365 ngày', v_i; end if;   -- 245
    -- 247: người chịu trách nhiệm — mảng mã nhân viên cùng HST, giữ thứ tự, bỏ trùng
    if v ? 'nguoi_phu_trach' then
      if jsonb_typeof(v -> 'nguoi_phu_trach') <> 'array' then raise exception 'Loại %: người chịu trách nhiệm không hợp lệ', v_i; end if;
      begin
        select coalesce(array_agg(x order by i), '{}') into v_nguoi
        from (select distinct on (e) e::uuid x, i from jsonb_array_elements_text(v -> 'nguoi_phu_trach') with ordinality u(e, i) order by e, i) d;
      exception when invalid_text_representation then raise exception 'Loại %: người chịu trách nhiệm không hợp lệ', v_i;
      end;
      if cardinality(v_nguoi) > 10 then raise exception 'Loại %: tối đa 10 người chịu trách nhiệm', v_i; end if;
      if exists (select 1 from unnest(v_nguoi) n where not exists (select 1 from public.nhan_vien nv where nv.id = n and nv.he_sinh_thai_id = v_hst)) then
        raise exception 'Loại %: người chịu trách nhiệm phải là nhân viên trong hệ sinh thái', v_i;
      end if;
    end if;
    begin
      if nullif(v ->> 'id', '') is not null then
        update public.module_phat_sinh_loai set ten = trim(v ->> 'ten'), co_phi = coalesce((v ->> 'co_phi')::boolean, true),
          dang_dung = coalesce((v ->> 'dang_dung')::boolean, true), thu_tu = v_i, han_ngay = (v ->> 'han_ngay')::int,
          nguoi_phu_trach = coalesce(v_nguoi, nguoi_phu_trach)
        where id = (v ->> 'id')::uuid and module_id = p_module returning id into v_id;
        if v_id is null then raise exception 'Loại % không thuộc module này', v_i; end if;
      else
        insert into public.module_phat_sinh_loai (module_id, he_sinh_thai_id, ten, co_phi, dang_dung, thu_tu, han_ngay, nguoi_phu_trach)
        values (p_module, v_hst, trim(v ->> 'ten'), coalesce((v ->> 'co_phi')::boolean, true), coalesce((v ->> 'dang_dung')::boolean, true), v_i,
                (v ->> 'han_ngay')::int, coalesce(v_nguoi, '{}'));
      end if;
    exception
      when unique_violation then raise exception 'Tên loại phát sinh bị trùng: %', trim(v ->> 'ten');
      when check_violation or not_null_violation then raise exception 'Loại %: cần tên (1–60 ký tự)', v_i;
    end;
  end loop;
end $$;

commit;
