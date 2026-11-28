-- HOÀN TÁC 267: bỏ nhắc chưa nộp, chốt CRM cuối ngày (số đã chốt trong bcn.crm giữ nguyên — nộp lại sẽ chốt lại), trả bcn_crm_ma_tran về bản 150.
begin;

drop function public.bcn_nhac_chua_nop();
drop function public.bcn_chot_crm_cuoi_ngay();
drop table public.bcn_chot_crm;
delete from public.bcn_chot where phan = 'nhac';
alter table public.bcn_chot drop constraint bcn_chot_phan_check;
alter table public.bcn_chot add constraint bcn_chot_phan_check check (phan in ('ke_hoach', 'ket_qua'));

drop function public.bcn_crm_ma_tran(uuid, date, date, uuid);
create function public.bcn_crm_ma_tran(p_cong_ty uuid, p_tu date, p_den date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_den date := least(p_den, public.bcn_hom_nay());
begin
  if public.toi() is null or p_cong_ty not in (select public.cong_ty_cua_toi()) then
    raise exception 'Không thuộc công ty này' using errcode = '42501';
  end if;
  if p_tu is null or p_den is null or p_den < p_tu or p_den - p_tu > 30 then raise exception 'Khoảng ngày từ 1 tới 31 ngày'; end if;
  return (with nguoi as (
      select distinct on (tv.nhan_vien_id) tv.nhan_vien_id nv, tv.phong_ban_id
      from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
      where tv.cong_ty_id = p_cong_ty and tv.tu_ngay <= v_den and (tv.den_ngay is null or tv.den_ngay >= p_tu) and n.trang_thai <> 'nghi_viec'
      order by tv.nhan_vien_id, tv.tu_ngay desc
    ), ds as (select g.* from nguoi g where public.bcn_xem_duoc(g.nv, p_cong_ty) and public.bcn_la_crm(g.nv, p_cong_ty))
    select coalesce(jsonb_agg(jsonb_build_object('nhan_vien_id', ds.nv, 'ho_ten', n.ho_ten, 'phong_ban', pb.ten,
        'ngay', (select coalesce(jsonb_agg(jsonb_build_object('ngay', x.d, 'bcn_id', b.id, 'trang_thai', coalesce(b.trang_thai, 'chua_co'),
                   'nop_luc', b.nop_luc, 'phai_bao_cao', public.bcn_phai_bao_cao(ds.nv, p_cong_ty, x.d), 'tam_tinh', b.crm is null,
                   'so', coalesce(b.crm, public.bcn_crm_so(ds.nv, p_cong_ty, x.d, now(), false)) - 'the') order by x.d), '[]')
                 from generate_series(p_tu, v_den, interval '1 day') g(t) cross join lateral (select g.t::date d) x
                 left join public.bcn b on b.nhan_vien_id = ds.nv and b.cong_ty_id = p_cong_ty and b.ngay = x.d))
      order by pb.ten nulls last, n.ho_ten), '[]')
    from ds join public.nhan_vien n on n.id = ds.nv left join public.phong_ban pb on pb.id = ds.phong_ban_id);
end $$;
revoke execute on function public.bcn_crm_ma_tran(uuid, date, date) from public, anon;
grant execute on function public.bcn_crm_ma_tran(uuid, date, date) to authenticated;

delete from public.schema_migrations where ten = '267_bao_cao_ngay_nhac_chot';

commit;
