-- HOÀN TÁC 200: bỏ bao_cao_khu_vuc, đưa bao_cao_ds_the về bản 6 tham số (thân 160 lấy bằng pg_get_functiondef trên DB dev trước khi áp 200).
begin;
drop function if exists public.bao_cao_khu_vuc(uuid, uuid, date, date);
drop function if exists public.bao_cao_ds_the(uuid, uuid, date, date, text, text, text);

CREATE OR REPLACE FUNCTION public.bao_cao_ds_the(p_cong_ty uuid, p_module uuid, p_tu date, p_den date, p_chi_so text, p_nguoi text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_ma text := public.bqt_kiem(p_cong_ty, p_module, p_tu, p_den); kq jsonb;
begin
  if p_chi_so is null or p_chi_so not in ('lead_nhan', 'chuyen_deal', 'chuyen_khach', 'chot', 'thua', 'dang_mo', 'len_deal', 'len_khach') then
    raise exception 'Chỉ số không hợp lệ'; end if;
  with t as materialized (
    select * from public.bqt_the(p_cong_ty, p_module, v_ma, p_tu, p_den) x
    where case p_chi_so when 'lead_nhan' then x.lead_nhan when 'chuyen_deal' then x.chuyen_deal when 'chuyen_khach' then x.chuyen_khach
            when 'chot' then x.chot when 'thua' then x.thua when 'dang_mo' then x.dang_mo when 'len_deal' then x.len_deal else x.len_khach end
      and (p_nguoi is null or (p_nguoi = 'chua_giao' and x.phu_trach_id is null) or x.phu_trach_id::text = p_nguoi))
  select jsonb_build_object('so_the', (select count(*) from t),
    'xem_tien', (select coalesce(bool_or(duoc_tien), false) from t),
    'the', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'so', so, 'tieu_de', tieu_de, 'buoc', buoc, 'nhom', nhom,
                       'phu_trach', ho_ten, 'khu_vuc', khu_vuc, 'tao_luc', tao_luc, 'ket_thuc_luc', ket_thuc_luc, 'gia_tri', gia_tri)
                     order by tao_luc desc), '[]')
            from (select * from t order by tao_luc desc limit 500) y))
  into kq;
  if (kq ->> 'xem_tien')::boolean then perform public.bqt_ghi_xem(p_cong_ty, v_ma, 'bao_cao'); end if;
  return kq;
end $function$;

revoke execute on function public.bao_cao_ds_the(uuid, uuid, date, date, text, text) from public, anon;
grant execute on function public.bao_cao_ds_the(uuid, uuid, date, date, text, text) to authenticated;

commit;
