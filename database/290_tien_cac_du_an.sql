-- 290: TỔNG QUAN DỰ ÁN — khối Tiền gộp nhiều dự án (docs/23 B4, đợt T3; nối 286, docs/22a). MỘT hàm đọc, không bảng mới, không chép tiền.
--   tien_cac_du_an(công ty): gộp các dự án ĐANG CHẠY của công ty mà người xem được xem tiền.
--     Dự án = deal (chưa xoá, không ở cột huỷ) đã có thẻ Sản xuất / Lắp đặt trong chuỗi (cùng cách dò chuỗi của tien_du_an, 286).
--     Đang chạy = deal hoặc thẻ nào trong chuỗi còn mở, hoặc còn phải thu.
--     · so_du_an, so_chua_hoa_don (dự án chưa lập hoá đơn — doanh thu của chúng chưa có số, không tính là 0)
--     · doanh_thu / da_thu / con_phai_thu: hoá đơn chưa huỷ của các deal đó (gồm thuế, khớp công nợ 086)
--     · dot_qua_han + tien_qua_han: đợt thanh toán đã qua hạn chưa thu đủ; ds_dot_sap_han: đợt đến hạn trong 7 ngày tới (≤ 20).
--       "Chưa thu đủ" tính như cổng giao hàng (thieu_thanh_toan, 262): tổng đã thu của deal trừ dần cho các đợt theo thứ tự hạn —
--       khoản thu không bắt buộc chọn đợt. Đợt không có hạn thì không tính.
--     · lap_xong_chua_thu: số dự án mọi thẻ Lắp đặt đã xong (có thẻ kết thúc thắng) mà còn phải thu
--     · can_xu_ly: dòng loại "dot_qua_han" (mỗi đợt một dòng) và "lap_xong_chua_thu" (lắp xong quá 3 ngày), cùng hình dạng dòng của du_an_can_xu_ly
--   Quyền — ĐÚNG điều kiện của tien_du_an: "xem_nhay_cam" của TỪNG deal (co_quyen_ban_ghi, thứ kiem_quyen_tien kiểm). Như 192: người
--     không có quyền "crm.xem_nhay_cam" ở công ty → trả null, không số nào (giao diện ẩn khối). Người chỉ có quyền ở xưởng / đội lắp
--     không có quyền này trên deal của công ty bán nên không bao giờ thấy. Không có lãi gộp: chưa đủ nguồn chi phí (docs/22a).
--   Hàm stable, không ghi gì (kể cả nhật ký XEM — như 286). Hoàn tác: 290_tien_cac_du_an_rollback.sql.
begin;

create function public.tien_cac_du_an(p_cong_ty uuid) returns jsonb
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

revoke execute on function public.tien_cac_du_an(uuid) from public, anon;
grant execute on function public.tien_cac_du_an(uuid) to authenticated;

commit;
