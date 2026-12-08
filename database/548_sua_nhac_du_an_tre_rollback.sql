-- Hoàn tác 548: nhac_du_an_tre về thân 547 (chỉ xét dự án còn thẻ Sản xuất / Lắp đặt mở).
begin;

create or replace function public.nhac_du_an_tre() returns int
language plpgsql security definer set search_path = '' as $$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_so int := 0; r record;
begin
  for r in
    with recursive d as (
      select b.* from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
      left join public.module_buoc g on g.id = b.buoc_id
      where b.da_xoa_luc is null and b.phu_trach_id is not null and coalesce(g.loai, '') <> 'huy'
        and exists (select 1 from public.ban_ghi_lien_ket lk where lk.nguon_id = b.id)
    ), c(goc, id, sau, duong) as (
      select d.id, lk.dich_id, 1, array[d.id, lk.dich_id] from d join public.ban_ghi_lien_ket lk on lk.nguon_id = d.id
      union all
      select c.goc, lk.dich_id, c.sau + 1, c.duong || lk.dich_id from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
      where c.sau < 4 and lk.dich_id <> all (c.duong)
    ), t as (
      select c.goc,
             bool_or(mm.ma = 'san_xuat' and b.ket_thuc_luc is null) as sx_mo,
             bool_or(mm.ma = 'ldvc' and b.ket_thuc_luc is null) as ld_mo,
             min(coalesce(b.ngay_xong_kh, coalesce(b.ngay_lap, d.ngay_lap) - 2)) filter (where mm.ma = 'san_xuat' and b.ket_thuc_luc is null) as han_sx,
             min(coalesce(b.ngay_lap, d.ngay_lap)) filter (where mm.ma = 'ldvc' and b.ket_thuc_luc is null) as han_ld
      from (select distinct goc, id from c) c join d on d.id = c.goc
      join public.ban_ghi b on b.id = c.id and b.da_xoa_luc is null
      join public.module mm on mm.id = b.module_id
      group by c.goc
    ), k as (
      -- chặng như 284: còn thẻ Lắp đặt mở → lắp (kể cả khi Sản xuất còn mở — giữ khớp du_bao trên Tổng quan); còn thẻ Sản xuất mở → sản xuất
      select d.id, d.he_sinh_thai_id as hst, d.phu_trach_id as nv, (select public.nhan_ban_ghi(x) from public.ban_ghi x where x.id = d.id) as ten,
             case when t.ld_mo then 'ldvc' else 'san_xuat' end as chang,
             case when t.ld_mo then coalesce(t.han_ld, d.ngay_lap) else t.han_sx end as han,
             (public.nguong_du_an(d.cong_ty_id) ->> 'nguy_co')::int as nguy_co
      from d join t on t.goc = d.id
      where t.ld_mo or t.sx_mo
    ), ung as (
      select k.id as doi_tuong_id, case when k.han < v_nay then 'du_an_tre' else 'du_an_nguy_co' end as loai, k.han as ngay, k.hst, k.nv, k.id as bg,
             case when k.han < v_nay then 'Dự án quá hạn ' || (v_nay - k.han) || ' ngày — '
                  when k.han = v_nay then 'Dự án đến hạn hôm nay — '
                  else 'Dự án sắp trễ — còn ' || (k.han - v_nay) || ' ngày tới ' end
               || case k.chang when 'ldvc' then 'ngày lắp ' else 'hạn hoàn thiện ở xưởng ' end || to_char(k.han, 'DD/MM/YYYY') || ': ' || k.ten as nd
      from k
      where k.han is not null and (k.han between v_nay - 7 and v_nay - 1 or k.han between v_nay and v_nay + k.nguy_co)
    ), moi as (
      insert into public.nhac_da_gui (doi_tuong_id, loai, ngay, nhan_vien_id)
      select doi_tuong_id, loai, ngay, nv from ung on conflict do nothing
      returning doi_tuong_id, loai, ngay
    )
    select u.* from ung u join moi using (doi_tuong_id, loai, ngay)
  loop
    perform public.gui_thong_bao(r.hst, r.nv, r.nd, r.bg);
    v_so := v_so + 1;
  end loop;
  return v_so;
end $$;

commit;
