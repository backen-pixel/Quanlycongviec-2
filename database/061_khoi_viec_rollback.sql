-- Hoàn tác 061: bỏ bảng việc + hàm, tắt khoá tep/viec, dat_chuc_nang_module như 029. Chạy trước 060_khoi_tep_rollback.sql.
begin;

drop function public.ds_viec_ban_ghi(uuid), public.luu_viec_ban_ghi(uuid, uuid, jsonb), public.xoa_viec_ban_ghi(uuid);
drop table public.ban_ghi_viec;

create or replace function public.dat_chuc_nang_module(p_module uuid, p_chuc_nang jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_k text;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_chuc_nang is null or jsonb_typeof(p_chuc_nang) <> 'object' then raise exception 'Dữ liệu chức năng không hợp lệ'; end if;
  for v_k in select jsonb_object_keys(p_chuc_nang) loop
    -- khoá chỉ thêm vào đây khi khối đó đã có thật (tep, checklist, nhan… ở các migration sau)
    if v_k <> all (array['doi_tac', 'hoi_thoai']) then raise exception 'Không có chức năng "%"', v_k; end if;
    if jsonb_typeof(p_chuc_nang -> v_k) <> 'boolean' then raise exception 'Chức năng "%" chỉ bật hoặc tắt', v_k; end if;
  end loop;
  update public.module set chuc_nang = chuc_nang || p_chuc_nang where id = p_module;
end $$;

update public.module_mau set chuc_nang = chuc_nang - 'tep' - 'viec';
update public.module set chuc_nang = chuc_nang - 'tep' - 'viec';

delete from public.schema_migrations where ten = '061_khoi_viec';
commit;
