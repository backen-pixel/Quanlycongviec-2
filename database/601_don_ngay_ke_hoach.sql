-- 601: XEM ĐƠN NÀO TRONG MỘT NGÀY của lịch Kế hoạch SX & VC/LĐ (docs/36 D3 · P4).
--   278 chỉ trả SỐ ĐẾM mỗi ngày. Khi PM dời ngày lắp / lấy hàng cần biết đơn nào cùng ngày để báo xưởng, đội lắp.
--   don_ngay_ke_hoach(deal, xưởng, đơn vị lắp, ngày): cùng bộ lọc và cùng quyền với lich_ke_hoach (Bàn giao của deal).
--     Mỗi thẻ Sản xuất / Lắp đặt đang mở của xưởng / đơn vị lắp có ngày lắp hoặc ngày lấy hàng hôm đó:
--     · deal gốc của thẻ MÌNH XEM ĐƯỢC → ghi số và tên deal (đã thấy ở CRM), loại (lắp / lấy hàng / đội lắp), số thẻ;
--     · không xem được deal gốc (đơn của Sale khác, đơn xưởng nhận thẳng) → chỉ cộng vào 'khac' — không tên, không khách, như 278.
--   Kèm (mục 2): tin leo thang 487 ghi đúng tên loại đề nghị xếp lại lệnh (600).
--   KHÔNG NỚI: không trả gì người xem chưa thấy. Hoàn tác: 601_don_ngay_ke_hoach_rollback.sql.
create function public.don_ngay_ke_hoach(p_deal uuid, p_xuong uuid, p_ld uuid, p_ngay date) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_deal;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501';
  end if;
  if p_ngay is null then raise exception 'Chọn ngày'; end if;
  return (
    with the as (
      select t.id, t.so, m.ma, m.ten as phan,
        case when m.ma = 'san_xuat' then 'lap' when t.ngay_giao = p_ngay then 'giao' else 'lap_ld' end as loai,
        public.the_deal_goc(t.id) as goc
      from public.ban_ghi t join public.module m on m.id = t.module_id
      where t.he_sinh_thai_id = b.he_sinh_thai_id and t.da_xoa_luc is null and t.ket_thuc_luc is null
        and ((m.ma = 'san_xuat' and t.cong_ty_id = p_xuong and t.ngay_lap = p_ngay)
          or (m.ma = 'ldvc' and t.cong_ty_id = p_ld and (t.ngay_giao = p_ngay or t.ngay_lap = p_ngay)))),
    x as (select the.*, the.goc is not null and public.co_quyen_ban_ghi(the.goc, 'xem') as thay from the)
    select jsonb_build_object(
      'don', coalesce((select jsonb_agg(jsonb_build_object('loai', x.loai, 'the_so', x.so, 'phan', x.phan, 'deal_id', d.id, 'deal_so', d.so,
                 'deal', d.tieu_de, 'cua_deal_nay', d.id = p_deal) order by x.loai, d.so)
               from x join public.ban_ghi d on d.id = x.goc where x.thay), '[]'),
      'khac', (select count(*) from x where not x.thay)));
end $function$;
revoke execute on function public.don_ngay_ke_hoach(uuid, uuid, uuid, date) from public, anon;
grant execute on function public.don_ngay_ke_hoach(uuid, uuid, uuid, date) to authenticated;

-- 2. (600) Tin báo quản lý khi đề nghị chờ quá 24 giờ gọi đúng tên loại 'ngay_xong' (thân 487, chỉ đổi chữ).
create or replace function public.nhac_de_nghi_cho() returns int
language plpgsql security definer set search_path to '' as $function$
declare v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_so int := 0; r record;
begin
  for r in
    select x.id, x.he_sinh_thai_id, x.loai, x.han_cu, x.han_moi, b.id as the, public.nhan_ban_ghi(b) as ten, nv.ho_ten as nguoi_duyet, ql.id as ql
    from public.de_nghi_doi_han x join public.ban_ghi b on b.id = x.ban_ghi_id
    join public.nhan_vien nv on nv.id = b.phu_trach_id
    cross join lateral (select tv.quan_ly_id as id from public.thanh_vien tv
      where tv.nhan_vien_id = b.phu_trach_id and tv.cong_ty_id = b.cong_ty_id and tv.quan_ly_id is not null and tv.quan_ly_id <> b.phu_trach_id
        and exists (select 1 from public.thanh_vien q where q.nhan_vien_id = tv.quan_ly_id and q.cong_ty_id = b.cong_ty_id
                    and q.tu_ngay <= v_hom and (q.den_ngay is null or q.den_ngay >= v_hom))
      order by tv.tu_ngay desc limit 1) ql
    where x.trang_thai = 'cho' and x.leo_thang_luc is null and x.tao_luc <= now() - interval '24 hours' and b.da_xoa_luc is null
    for update of x skip locked
  loop
    update public.de_nghi_doi_han set leo_thang_luc = now() where id = r.id;
    perform public.gui_thong_bao(r.he_sinh_thai_id, r.ql, left('Báo quản lý: đề nghị ' || case r.loai when 'ngay_lap' then 'dời ngày lắp ' when 'ngay_xong' then 'xếp lại ngày xong ' else 'đổi hạn ' end
      || r.ten || ' (' || coalesce(to_char(r.han_cu, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(r.han_moi, 'DD/MM/YYYY') || ') chờ '
      || r.nguoi_duyet || ' duyệt quá 24 giờ. Nhắc người duyệt hoặc đổi phụ trách thẻ.', 500), r.the);
    v_so := v_so + 1;
  end loop;
  return v_so;
end $function$;
