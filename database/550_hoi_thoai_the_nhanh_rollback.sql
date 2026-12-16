-- Hoàn tác 550: hoi_thoai_cua_the về thân 282 (lọc OR), bỏ chỉ mục kh_hoi_thoai(doi_tac_id).
begin;

drop index if exists public.kh_hoi_thoai_doi_tac_idx;

CREATE OR REPLACE FUNCTION public.hoi_thoai_cua_the(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  if public.toi_la_thanh_vien_cheo(p_ban_ghi) then return '[]'::jsonb; end if;   -- 282: thành viên chéo không đọc tin nhắn với khách
  return (select coalesce(jsonb_agg(x order by x ->> 'luc'), '[]') from (
    select jsonb_build_object('id', t.id, 'chieu', t.chieu, 'noi_dung', t.noi_dung, 'tep', t.tep, 'luc', t.luc,
             'nguoi_gui', (select ho_ten from public.nhan_vien where id = t.nguoi_gui), 'kenh', k.kenh, 'trang', k.ten,
             'trang_thai', t.trang_thai, 'hoi_thoai_id', h.id, 'cua_the', h.ban_ghi_id = p_ban_ghi) x
    from public.kh_hoi_thoai h join public.kh_tin_nhan t on t.hoi_thoai_id = h.id join public.ket_noi_kenh k on k.id = h.ket_noi_id
    where t.ban_ghi_id = p_ban_ghi
       or t.ban_ghi_id in (select lk.nguon_id from public.ban_ghi_lien_ket lk where lk.dich_id = p_ban_ghi and lk.canh_id = 'chuyen_cong_ty')
       or (h.doi_tac_id = (select doi_tac_id from public.ban_ghi where id = p_ban_ghi) and public.co_quyen_ban_ghi(t.ban_ghi_id, 'xem'))
    order by t.luc desc limit 500) s);
end $function$;

commit;
