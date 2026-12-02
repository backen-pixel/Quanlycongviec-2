-- Hoàn tác 294: bỏ trigger gỡ liên kết thẻ đã xoá; the_sx_cua_deal như 130, hanh_trinh_ban_ghi như 279.
begin;
drop trigger bo_the_da_xoa on public.ban_ghi_lien_ket;
drop function public.lien_ket_bo_the_da_xoa();
create or replace function public.the_sx_cua_deal(p_deal uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select d.id from public.ban_ghi_lien_ket lk join public.ban_ghi d on d.id = lk.dich_id join public.module m on m.id = d.module_id
  where lk.nguon_id = p_deal and m.ma = 'san_xuat' order by lk.tao_luc limit 1
$$;
CREATE OR REPLACE FUNCTION public.hanh_trinh_ban_ghi(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_ma text; v_goc uuid;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  select ma into v_ma from public.module where id = b.module_id;
  -- 262: thẻ Sản xuất / Lắp đặt xem hành trình từ deal gốc (tóm tắt, không tiền) — như deal thấy xưởng
  v_goc := coalesce(public.the_deal_goc(p_id), p_id);
  return jsonb_build_object(
    'goc', public.tom_tat_the(v_goc),
    'the', (with recursive c(id, cha, sau, duong, tao_luc) as (
        select lk.dich_id, lk.nguon_id, 1, array[v_goc, lk.dich_id], lk.tao_luc from public.ban_ghi_lien_ket lk
        where lk.nguon_id = v_goc and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
        union all
        select lk.dich_id, lk.nguon_id, c.sau + 1, c.duong || lk.dich_id, lk.tao_luc from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
        where c.sau < 4 and lk.dich_id <> all (c.duong) and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem')))
      select coalesce(jsonb_agg(public.tom_tat_the(x.id) || jsonb_build_object('cha_id', x.cha, 'sau', x.sau) order by x.sau, x.tao_luc), '[]')
      from (select distinct on (id) * from c order by id, sau) x),
    'tao_sx', v_ma = 'crm' and public.the_sx_cua_deal(p_id) is null and public.co_quyen_ban_ghi(p_id, 'ban_giao') and public.da_chot_de_ban_giao(p_id)
      and not exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy')
      and exists (select 1 from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = b.cong_ty_id
                  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong),
    -- 262: thẻ Sản xuất chưa bàn giao Lắp đặt, người hỏi sửa được → nút Bàn giao Lắp đặt
    'tao_ld', v_ma = 'san_xuat' and public.the_ldvc_cua(p_id) is null and public.co_quyen_ban_ghi(p_id, 'sua')
      and not exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy'));
end $function$;
commit;
