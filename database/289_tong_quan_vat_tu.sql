-- 289: TỔNG QUAN DỰ ÁN — khối Vật tư – Mua hàng – Kho (docs/23 B3, đợt T3). MỘT hàm đọc, không bảng mới.
--   tong_quan_vat_tu(công ty): vật tư của các DỰ ÁN (deal gốc — the_deal_goc) thuộc công ty đó, dù thẻ Sản xuất nằm ở xưởng công ty khác:
--     · cho_mua       số yêu cầu vật tư đang chờ mua
--     · don_mua_tre   số đơn mua đã gửi, quá ngày hẹn giao mà chưa về đủ + ds_don_mua_tre (≤ 20: mã, NCC, hẹn giao, dự án)
--     · thieu_vat_tu  số dự án còn vật tư chưa về mà hạn hoàn thiện Sản xuất trong 3 ngày tới (hoặc đã qua) + ds_thieu_vat_tu (≤ 20)
--     · duoi_muc_ton  null — kho (264) CHƯA có mức tồn tối thiểu; chua_co = ["muc_ton"]
--     · can_xu_ly     dòng loại "vat_tu_chua_ve" cho hàng đợi Cần xử lý (docs/23 mục 3.1), cùng hình dạng dòng của du_an_can_xu_ly
--   Hạn hoàn thiện Sản xuất: ngay_xong_kh của thẻ, trống thì ngày lắp − 2 (cùng luật L4 của ds_du_an, 284).
--   Quyền — KHÔNG cấp thêm quyền xem, giữ đúng các cổng đang có, xét từng dòng:
--     · yêu cầu vật tư: "thu_mua.xem" của công ty giữ yêu cầu (ds_yeu_cau_cho_mua) HOẶC quyền xem thẻ Sản xuất đó (ds_yeu_cau_vat_tu);
--     · đơn mua: "thu_mua.xem" hoặc "kho.xem" của công ty lập đơn (ds_don_mua). Không có giá, không có tiền.
--     Dòng không được xem thì không đếm, không liệt kê; bi_an = true báo "còn dòng ở công ty khác mình không xem được".
--     Một số = null khi mình không có quyền thu mua / kho ở công ty đang xem và cũng không xem được dòng nào. Cả ba số null → trả null (giao diện ẩn khối).
--   Tên dự án chỉ trả khi mình xem được deal (xem_du_an = true); không thì trả tên thẻ Sản xuất. Hoàn tác: 289_tong_quan_vat_tu_rollback.sql.
begin;

create function public.tong_quan_vat_tu(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_hst uuid; v_mua boolean; v_kho boolean; v jsonb;
  v_sat constant int := 3;   -- shortcut: ngưỡng "sát ngày" ghi trong hàm; chuyển sang bảng cấu hình du_an_cau_hinh khi có (docs/23 mục 4)
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  select he_sinh_thai_id into v_hst from public.cong_ty where id = p_cong_ty;
  v_mua := coalesce(public.co_quyen(p_cong_ty, 'thu_mua.xem'), false);
  v_kho := v_mua or coalesce(public.co_quyen(p_cong_ty, 'kho.xem'), false);

  with yc as (   -- yêu cầu còn mở trên thẻ Sản xuất thuộc dự án của công ty
    select y.id, y.trang_thai, t.id the_id, t.tieu_de the_ten, t.cong_ty_id, t.phu_trach_id, dl.id deal_id, dl.tieu_de deal_ten,
           coalesce(t.ngay_xong_kh, coalesce(t.ngay_lap, dl.ngay_lap) - 2) han, t.ket_thuc_luc is null the_mo,
           public.co_quyen_ban_ghi(t.id, 'xem') q_the, public.co_quyen_ban_ghi(dl.id, 'xem') q_deal,
           public.co_quyen(y.cong_ty_id, 'thu_mua.xem') or public.co_quyen_ban_ghi(t.id, 'xem') duoc
    from public.yeu_cau_vat_tu y
    join public.ban_ghi t on t.id = y.ban_ghi_id and t.da_xoa_luc is null
    join public.ban_ghi dl on dl.id = public.the_deal_goc(t.id) and dl.cong_ty_id = p_cong_ty and dl.da_xoa_luc is null
    where y.he_sinh_thai_id = v_hst and y.trang_thai in ('cho_mua', 'da_dat')
  ), thieu as (   -- mỗi thẻ Sản xuất còn mở, còn vật tư chưa về, hạn hoàn thiện sát ngày
    select yc.the_id, yc.deal_id, case when yc.q_deal then yc.deal_ten else yc.the_ten end tieu_de, yc.q_the, yc.q_deal, yc.han, count(*) so_yeu_cau,
           (select c.ten from public.cong_ty c where c.id = yc.cong_ty_id) xuong,
           case when yc.q_the or yc.q_deal then (select ho_ten from public.nhan_vien where id = yc.phu_trach_id) end nguoi
    from yc where yc.duoc and yc.the_mo and yc.han <= v_nay + v_sat
    group by yc.the_id, yc.deal_id, yc.deal_ten, yc.the_ten, yc.q_deal, yc.q_the, yc.han, yc.cong_ty_id, yc.phu_trach_id
  ), dm as (   -- đơn mua trễ hẹn giao có dòng của các yêu cầu trên; một dòng cho mỗi (đơn, dự án)
    select distinct d.id, d.so, d.ngay_hen_giao, n.ten ncc, yc.deal_id, yc.q_deal, case when yc.q_deal then yc.deal_ten else yc.the_ten end tieu_de
    from public.don_mua d join public.don_mua_dong l on l.don_mua_id = d.id join yc on yc.id = l.yeu_cau_id
    left join public.nha_cung_cap n on n.id = d.ncc_id
    where d.trang_thai in ('da_gui', 'ncc_xac_nhan', 've_mot_phan') and d.ngay_hen_giao < v_nay
      and (public.co_quyen(d.cong_ty_id, 'thu_mua.xem') or public.co_quyen(d.cong_ty_id, 'kho.xem'))
  ), dem as (
    select (select count(*) from yc where duoc and trang_thai = 'cho_mua') cho_mua,
           (select count(distinct id) from dm) don_tre, (select count(distinct deal_id) from thieu) thieu
  )
  select jsonb_build_object(
    'cho_mua', case when v_mua or dem.cho_mua > 0 then dem.cho_mua end,
    'don_mua_tre', case when v_kho or dem.don_tre > 0 then dem.don_tre end,
    'thieu_vat_tu', case when v_mua or dem.thieu > 0 then dem.thieu end,
    'duoi_muc_ton', null, 'chua_co', jsonb_build_array('muc_ton'),
    'bi_an', exists (select 1 from yc where not duoc),
    'ds_don_mua_tre', coalesce((select jsonb_agg(jsonb_build_object('ma', public.ma_don_mua(x.so), 'ncc', x.ncc, 'ngay_hen_giao', x.ngay_hen_giao,
        'so_ngay', v_nay - x.ngay_hen_giao, 'deal_id', x.deal_id, 'tieu_de', x.tieu_de, 'xem_du_an', x.q_deal) order by x.ngay_hen_giao, x.so)
        from (select * from dm order by ngay_hen_giao, so limit 20) x), '[]'),
    'ds_thieu_vat_tu', coalesce((select jsonb_agg(jsonb_build_object('deal_id', x.deal_id, 'tieu_de', x.tieu_de, 'the_id', x.the_id, 'mo_duoc', x.q_the,
        'xuong', x.xuong, 'han', x.han, 'so_ngay', x.han - v_nay, 'so_yeu_cau', x.so_yeu_cau, 'xem_du_an', x.q_deal) order by x.han, x.the_id)
        from (select * from thieu order by han, the_id limit 20) x), '[]'),
    -- so_ngay: số ngày còn tới hạn hoàn thiện Sản xuất (âm = đã qua hạn)
    'can_xu_ly', coalesce((select jsonb_agg(jsonb_build_object('loai', 'vat_tu_chua_ve', 'deal_id', x.deal_id, 'tieu_de', x.tieu_de, 'phan', 'san_xuat',
        'the_id', x.the_id, 'mo_duoc', x.q_the, 'nguoi', x.nguoi, 'so_ngay', x.han - v_nay) order by x.han, x.the_id)
        from (select * from thieu order by han, the_id limit 50) x), '[]'))
  into v from dem;

  if v -> 'cho_mua' = 'null'::jsonb and v -> 'don_mua_tre' = 'null'::jsonb and v -> 'thieu_vat_tu' = 'null'::jsonb then return null; end if;
  return v;
end $$;

revoke execute on function public.tong_quan_vat_tu(uuid) from public, anon;
grant execute on function public.tong_quan_vat_tu(uuid) to authenticated;

commit;
