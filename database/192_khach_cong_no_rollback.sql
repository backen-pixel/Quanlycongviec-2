-- Hoàn tác 192: ds_doi_tac về bản 070 (sql stable, không cột còn nợ), bỏ chung_tu_doi_tac.
begin;

drop function public.chung_tu_doi_tac(uuid);
CREATE OR REPLACE FUNCTION public.ds_doi_tac(p_cong_ty uuid, p_tim text, p_loc jsonb, p_tu integer, p_so integer)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with x as (
    select d.id, d.ten, d.sdt, d.email, d.loai, d.nguon, d.tao_luc, d.cap_nhat_luc, public.sdt9(d.sdt) s9
    from public.doi_tac d
    where d.cong_ty_id = p_cong_ty and public.xem_duoc_doi_tac(d.id)
  ), y as (
    select x.*,
      (select count(*) from public.ban_ghi b where b.doi_tac_id = x.id and public.co_quyen_ban_ghi(b.id, 'xem')) so_the,
      (select count(*) from x x2 where x2.s9 = x.s9 and x2.id <> x.id) so_trung
    from x
    where (coalesce(trim(p_tim), '') = '' or x.ten ilike '%' || trim(p_tim) || '%' or x.email ilike '%' || trim(p_tim) || '%'
           or x.sdt like '%' || public.chuan_sdt(p_tim) || '%')
      and (p_loc ->> 'nguon' is null or x.nguon = p_loc ->> 'nguon')
      and (p_loc ->> 'loai' is null or x.loai = p_loc ->> 'loai')
  ), z as (
    select * from y
    where (p_loc ->> 'the' is null or (p_loc ->> 'the' = 'co') = (so_the > 0))
      and (not coalesce((p_loc ->> 'trung')::boolean, false) or so_trung > 0)
  )
  select jsonb_build_object(
    'tong', (select count(*) from z),
    'cac_nguon', coalesce((select jsonb_agg(distinct nguon) from x where nguon is not null), '[]'),
    'ds', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'ten', p.ten, 'sdt', p.sdt, 'email', p.email, 'loai', p.loai,
                     'nguon', p.nguon, 'tao_luc', p.tao_luc, 'cap_nhat_luc', p.cap_nhat_luc, 'so_the', p.so_the, 'so_trung', p.so_trung) order by p.rn)
                   from (select z.*, row_number() over (order by case when (p_loc ->> 'trung')::boolean then z.s9 end, z.cap_nhat_luc desc, z.id) rn
                         from z order by rn offset greatest(coalesce(p_tu, 0), 0) limit least(greatest(coalesce(p_so, 50), 1), 100)) p), '[]'))
$function$;

delete from public.schema_migrations where ten = '192_khach_cong_no';
commit;
