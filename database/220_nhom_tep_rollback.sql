-- Hoàn tác 220: bỏ sua_tep_ban_ghi, them_tep_ban_ghi về 4 tham số, ds_tep_ban_ghi không trả nhom (thân 060 đang chạy trước 220), bỏ cột nhom.
begin;

drop function public.sua_tep_ban_ghi(uuid, jsonb);
drop function public.them_tep_ban_ghi(uuid, text, text, text, text);

CREATE OR REPLACE FUNCTION public.them_tep_ban_ghi(p_ban_ghi uuid, p_duong text, p_ten text, p_ghi_chu text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare o record; v uuid;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  -- tệp phải nằm trong thư mục của thẻ, do chính mình tải lên
  select name, metadata into o from storage.objects
  where bucket_id = 'ban_ghi' and name = p_duong and public.the_cua_tep(name) = p_ban_ghi
    and (owner = auth.uid() or owner_id = auth.uid()::text);
  if not found then raise exception 'Tệp không hợp lệ'; end if;
  if (select count(*) from public.ban_ghi_tep where ban_ghi_id = p_ban_ghi) >= 200 then raise exception 'Mỗi thẻ tối đa 200 tệp'; end if;
  insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co, ghi_chu, tao_boi)
  values (p_ban_ghi, o.name, left(coalesce(nullif(trim(p_ten), ''), storage.filename(o.name)), 200),
    coalesce(o.metadata ->> 'mimetype', 'application/octet-stream'), coalesce((o.metadata ->> 'size')::bigint, 0),
    nullif(trim(left(p_ghi_chu, 1000)), ''), public.toi())
  returning id into v;
  return v;
end $function$;

CREATE OR REPLACE FUNCTION public.ds_tep_ban_ghi(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'duong', t.duong, 'ten', t.ten, 'loai', t.loai, 'co', t.co,
      'ghi_chu', t.ghi_chu, 'tao_boi', t.tao_boi, 'nguoi_tao', nv.ho_ten, 'tao_luc', t.tao_luc) order by t.tao_luc desc), '[]')
    from public.ban_ghi_tep t left join public.nhan_vien nv on nv.id = t.tao_boi where t.ban_ghi_id = p_ban_ghi);
end $function$;

revoke execute on function public.them_tep_ban_ghi(uuid, text, text, text) from public, anon;
grant execute on function public.them_tep_ban_ghi(uuid, text, text, text) to authenticated;

alter table public.ban_ghi_tep drop column nhom;

delete from public.schema_migrations where ten = '220_nhom_tep';
commit;
