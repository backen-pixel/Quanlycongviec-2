-- HOÀN TÁC 188: bỏ @nhắc tên trong bình luận thẻ (mất danh sách người được nhắc; nội dung bình luận giữ nguyên).
--   binh_luan_ban_ghi trở về thân trước 188 (lấy trên DB dev 25/11/2026).
begin;

drop function public.binh_luan_ban_ghi(uuid, text, uuid[]);
create function public.binh_luan_ban_ghi(p_id uuid, p_noi_dung text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if public.toi() is null or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền với bản ghi này' using errcode = '42501'; end if;
  insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung) values (p_id, public.toi(), trim(p_noi_dung)) returning id into v_id;
  return v_id;
end $$;
revoke execute on function public.binh_luan_ban_ghi(uuid, text) from public, anon;
grant execute on function public.binh_luan_ban_ghi(uuid, text) to authenticated;

drop function public.nguoi_nhac_ban_ghi(uuid);
drop function public.nv_xem_ban_ghi(uuid, uuid);
alter table public.ban_ghi_binh_luan drop column nhac_ten;

delete from public.schema_migrations where ten = '188_nhac_ten_binh_luan';
commit;
