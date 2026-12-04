-- Hoàn tác 482: trả thân 290 của tien_cac_du_an, thân 445 của ds_han_sap_toi; bỏ thợ nhắc đợt quá hạn và hai cột đánh dấu đã nhắc.
--   Tin đã gửi giữ nguyên. Không đổi dữ liệu tiền.
begin;

drop function if exists public.nhac_dot_qua_han();
drop function if exists public.dot_qua_han_chua_thu();
alter table public.ban_ghi_dot_tt drop column if exists da_nhac, drop column if exists da_bao_ql;

create or replace function public.tien_cac_du_an(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  -- shortcut: hai ngưỡng ghi trong hàm; chuyển sang bảng cấu hình du_an_cau_hinh khi có (docs/23 mục 4)
  v_sap_han constant int := 7; v_cho_thu constant int := 3;
begin
  if not coalesce(public.co_quyen(p_cong_ty, 'crm.xem_nhay_cam'), false) then return null; end if;
  return (
    with da as (
      select b.id, b.tieu_de, b.phu_trach_id, t.dt, t.thu, k.lap_xong_luc
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
      left join public.module_buoc g on g.id = b.buoc_id
      cross join lateral (
        with recursive c(id, sau) as (
          select b.id, 0
          union all
          select x.id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
          join public.ban_ghi x on x.id = lk.dich_id and x.da_xoa_luc is null and x.he_sinh_thai_id = b.he_sinh_thai_id
          join public.module mx on mx.id = x.module_id and mx.ma in ('san_xuat', 'ldvc')
          where c.sau < 4)
        select count(*) so_the, coalesce(bool_or(x.ket_thuc_luc is null), false) con_mo,
               case when bool_or(mx.ma = 'ldvc') and not bool_or(mx.ma = 'ldvc' and x.ket_thuc_luc is null)
                    then max(x.ket_thuc_luc) filter (where mx.ma = 'ldvc' and gx.loai = 'thang') end lap_xong_luc
        from c join public.ban_ghi x on x.id = c.id join public.module mx on mx.id = x.module_id
        left join public.module_buoc gx on gx.id = x.buoc_id where c.sau > 0) k
      cross join lateral (
        select sum(c.tong_tien) dt, coalesce(sum((select sum(kt.so_tien) from public.khoan_thu kt where kt.chung_tu_id = c.id)), 0) thu
        from public.chung_tu c where c.ban_ghi_id = b.id and c.loai = 'hoa_don' and c.trang_thai <> 'huy') t
      where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and coalesce(g.loai, '') <> 'huy'
        and public.co_quyen_ban_ghi(b.id, 'xem_nhay_cam')
        and k.so_the > 0 and (b.ket_thuc_luc is null or k.con_mo or t.dt > t.thu)
    ), dot as (
      select da.id deal_id, da.tieu_de, da.phu_trach_id, d.ten, d.han, d.so_tien,
             least(d.so_tien, greatest(sum(d.so_tien) over (partition by d.ban_ghi_id order by d.han, d.thu_tu) - da.thu, 0)) con_thieu
      from da join public.ban_ghi_dot_tt d on d.ban_ghi_id = da.id where d.han is not null
    ), lx as (
      select id deal_id, tieu_de, phu_trach_id, (v_nay - (lap_xong_luc at time zone 'Asia/Ho_Chi_Minh')::date) so_ngay
      from da where lap_xong_luc is not null and dt > thu
    ), viec as (   -- so_ngay: số ngày quá hạn của đợt / số ngày từ lúc lắp xong
      select 'dot_qua_han' loai, deal_id, tieu_de, phu_trach_id, v_nay - han so_ngay, ten ghi_chu from dot where han < v_nay and con_thieu > 0
      union all
      select 'lap_xong_chua_thu', deal_id, tieu_de, phu_trach_id, so_ngay, null from lx where so_ngay > v_cho_thu
    )
    select jsonb_build_object(
      'so_du_an', (select count(*) from da), 'so_chua_hoa_don', (select count(*) from da where dt is null),
      'doanh_thu', (select sum(dt) from da), 'da_thu', (select coalesce(sum(thu), 0) from da), 'con_phai_thu', (select sum(dt - thu) from da),
      'dot_qua_han', (select count(*) from dot where han < v_nay and con_thieu > 0),
      'tien_qua_han', (select coalesce(sum(con_thieu), 0) from dot where han < v_nay and con_thieu > 0),
      'lap_xong_chua_thu', (select count(*) from lx),
      'ds_dot_sap_han', coalesce((select jsonb_agg(jsonb_build_object('deal_id', x.deal_id, 'tieu_de', x.tieu_de, 'dot', x.ten, 'han', x.han,
          'so_tien', x.so_tien, 'con_thieu', x.con_thieu) order by x.han, x.deal_id)
          from (select * from dot where han between v_nay and v_nay + v_sap_han and con_thieu > 0 order by han, deal_id limit 20) x), '[]'),
      'can_xu_ly', coalesce((select jsonb_agg(jsonb_build_object('loai', x.loai, 'deal_id', x.deal_id, 'tieu_de', x.tieu_de, 'phan', 'tien',
          'the_id', x.deal_id, 'mo_duoc', public.co_quyen_ban_ghi(x.deal_id, 'xem'),
          'nguoi', (select ho_ten from public.nhan_vien where id = x.phu_trach_id), 'so_ngay', x.so_ngay, 'ghi_chu', x.ghi_chu)
          order by x.so_ngay desc, x.deal_id)
          from (select * from viec order by so_ngay desc, deal_id limit 50) x), '[]')));
end $$;

create or replace function public.ds_han_sap_toi(p_cong_ty uuid, p_sap int default 7)
returns table (loai text, phan text, ban_ghi_id uuid, so int, ten text, noi_dung text, ngay date, gio text, phu_trach text, cua_toi boolean)
language plpgsql stable security definer set search_path to '' as $function$
declare v_toi uuid := public.toi(); v_den date := (now() at time zone 'Asia/Ho_Chi_Minh')::date + p_sap;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if p_sap is null or p_sap not between 0 and 60 then raise exception 'Số ngày sắp tới từ 0 đến 60'; end if;
  return query
  with the as (
    select b.*, m.ma, nv.ho_ten as pt,
           (b.phu_trach_id = v_toi or exists (select 1 from public.ban_ghi_nguoi g where g.ban_ghi_id = b.id and g.nhan_vien_id = v_toi)) as cua_toi
    from public.ban_ghi b join public.module m on m.id = b.module_id left join public.nhan_vien nv on nv.id = b.phu_trach_id
    where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and m.ma in ('crm', 'san_xuat', 'ldvc')
      and ((b.ket_thuc_luc is null and (b.han_chot <= v_den or (m.ma = 'ldvc' and (b.ngay_giao <= v_den or b.ngay_lap <= v_den))))
           or (m.ma = 'crm' and exists (select 1 from public.han_chot_khach k where k.ban_ghi_id = b.id and k.xong_luc is null and k.han <= v_den)))
      and public.co_quyen_ban_ghi(b.id, 'xem'))
  select x.* from (
    select 'han_the'::text, t.ma, t.id, t.so, t.tieu_de, null::text, t.han_chot, to_char(t.han_gio, 'HH24:MI'), t.pt, t.cua_toi
    from the t where t.ket_thuc_luc is null and t.han_chot <= v_den
    union all
    select 'lay_hang', t.ma, t.id, t.so, t.tieu_de, null, t.ngay_giao, null, t.pt, t.cua_toi from the t where t.ma = 'ldvc' and t.ket_thuc_luc is null and t.ngay_giao <= v_den
    union all
    select 'ngay_lap', t.ma, t.id, t.so, t.tieu_de, null, t.ngay_lap, null, t.pt, t.cua_toi from the t where t.ma = 'ldvc' and t.ket_thuc_luc is null and t.ngay_lap <= v_den
    union all
    select 'han_khach', t.ma, t.id, t.so, t.tieu_de, k.noi_dung, k.han, null, t.pt, t.cua_toi
    from the t join public.han_chot_khach k on k.ban_ghi_id = t.id where t.ma = 'crm' and k.xong_luc is null and k.han <= v_den
  ) x(loai, phan, ban_ghi_id, so, ten, noi_dung, ngay, gio, phu_trach, cua_toi)
  order by x.ngay, x.so
  limit 500;
end $function$;

delete from public.schema_migrations where ten = '482_nhac_dot_qua_han';

commit;
