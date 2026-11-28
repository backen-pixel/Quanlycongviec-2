-- Gỡ 247: bỏ người chịu trách nhiệm theo loại phát sinh; luu_module_phat_sinh_loai về thân 245.
begin;

alter table public.module_phat_sinh_loai drop column if exists nguoi_phu_trach;

create or replace function public.luu_module_phat_sinh_loai(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v jsonb; v_i int := 0; v_giu uuid[] := '{}'; v_id uuid;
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
    v_i := v_i + 1; v_id := null;
    if (v ->> 'han_ngay')::int not between 0 and 365 then raise exception 'Loại %: hạn mặc định 0–365 ngày', v_i; end if;   -- 245
    begin
      if nullif(v ->> 'id', '') is not null then
        update public.module_phat_sinh_loai set ten = trim(v ->> 'ten'), co_phi = coalesce((v ->> 'co_phi')::boolean, true),
          dang_dung = coalesce((v ->> 'dang_dung')::boolean, true), thu_tu = v_i, han_ngay = (v ->> 'han_ngay')::int
        where id = (v ->> 'id')::uuid and module_id = p_module returning id into v_id;
        if v_id is null then raise exception 'Loại % không thuộc module này', v_i; end if;
      else
        insert into public.module_phat_sinh_loai (module_id, he_sinh_thai_id, ten, co_phi, dang_dung, thu_tu, han_ngay)
        values (p_module, v_hst, trim(v ->> 'ten'), coalesce((v ->> 'co_phi')::boolean, true), coalesce((v ->> 'dang_dung')::boolean, true), v_i,
                (v ->> 'han_ngay')::int);
      end if;
    exception
      when unique_violation then raise exception 'Tên loại phát sinh bị trùng: %', trim(v ->> 'ten');
      when check_violation or not_null_violation then raise exception 'Loại %: cần tên (1–60 ký tự)', v_i;
    end;
  end loop;
end $$;

commit;
