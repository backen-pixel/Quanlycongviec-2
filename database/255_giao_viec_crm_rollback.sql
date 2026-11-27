-- Hoàn tác 255: bỏ ds_viec_nhom, trả nhac_viec_phat_sinh về bản 248.
begin;

drop function public.ds_viec_nhom(uuid, uuid);

CREATE OR REPLACE FUNCTION public.nhac_viec_phat_sinh(p_viec uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_toi uuid := public.toi(); v_ten text; v public.ban_ghi_viec; b public.ban_ghi; v_nd text; v_so int := 0; n uuid;
  v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  select * into v from public.ban_ghi_viec where id = p_viec;
  if v.id is null or v.ps_nguon is null then raise exception 'Không có việc phát sinh này'; end if;
  if not public.co_quyen_ban_ghi(v.ban_ghi_id, 'xem') then raise exception 'Không có quyền với thẻ này' using errcode = '42501'; end if;
  if v.xong_luc is not null then raise exception 'Việc đã xong, không cần nhắc'; end if;
  select * into b from public.ban_ghi where id = v.ban_ghi_id;
  select ho_ten into v_ten from public.nhan_vien where id = v_toi;
  v_nd := v_ten || ' nhắc việc phát sinh «' || v.tieu_de || '» — ' || public.nhan_ban_ghi(b)
    || case when v.han < v_nay then ' — quá hạn ' || to_char(v.han, 'DD/MM/YYYY')
            when v.han is not null then ' — hạn ' || to_char(v.han, 'DD/MM/YYYY') || coalesce(' ' || to_char(v.han_gio, 'HH24:MI'), '') else '' end;
  for n in select distinct x from unnest(array[v.nguoi_lam_id] || array(select vn.nhan_vien_id from public.ban_ghi_viec_nguoi vn where vn.viec_id = v.id)) x
           where x is not null and x <> v_toi loop
    -- mỗi người một lần / 10 phút cho cùng việc (bấm liên tục không dội thông báo)
    if not exists (select 1 from public.thong_bao t where t.nhan_vien_id = n and t.ban_ghi_id = b.id and t.tao_luc > now() - interval '10 minutes'
                   and t.noi_dung like '% nhắc việc phát sinh «' || replace(replace(v.tieu_de, '%', '\%'), '_', '\_') || '»%') then
      perform public.gui_thong_bao(b.he_sinh_thai_id, n, v_nd, b.id);
      v_so := v_so + 1;
    end if;
  end loop;
  return v_so;
end $function$;

commit;
