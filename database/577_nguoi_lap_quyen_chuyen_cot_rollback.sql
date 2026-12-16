-- Hoàn tác 577: trả la_nguoi_lap về thân 573 (lọc theo ldvc.xem).
begin;

create or replace function public.la_nguoi_lap(p_cong_ty uuid, p_nv uuid) returns boolean
language sql stable security definer set search_path to '' as $function$
  select exists (select 1 from public.thanh_vien t
    where t.nhan_vien_id = p_nv and t.cong_ty_id = p_cong_ty and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date)
      and (t.he_sinh_thai_id in (select h.he_sinh_thai_id from public.quan_tri_he_sinh_thai h where h.nhan_vien_id = p_nv)
           or public.pham_vi_hieu_luc(t.he_sinh_thai_id, t.vai_tro, t.nhan_vien_id, t.cong_ty_id, 'ldvc.xem') is not null))
$function$;
revoke execute on function public.la_nguoi_lap(uuid, uuid) from public, anon, authenticated;

delete from public.schema_migrations where ten = '577_nguoi_lap_quyen_chuyen_cot';
commit;
