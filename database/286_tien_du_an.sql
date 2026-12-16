-- 286: TIỀN CỦA MỘT DỰ ÁN (docs/22 đợt P5, docs/22a) — MỘT hàm đọc, không bảng mới, không chép tiền (TT3 luật 5).
--   tien_du_an(deal): doanh thu / đã thu / còn phải thu theo hoá đơn chưa huỷ của deal (086), đợt thanh toán, khoản thu theo ngày,
--     chi phí theo nguồn trên các thẻ Sản xuất / Lắp đặt của chuỗi (ban_ghi_lien_ket, tối đa 4 cấp), lãi gộp tạm tính.
--   Quyền: cùng cổng với chứng từ 086 — kiem_quyen_tien(deal) = "xem_nhay_cam" của deal; không có → 42501. Người chỉ có quyền ở
--     xưởng / đội lắp không qua được cổng này nên không bao giờ thấy doanh thu, khoản thu.
--   Chi phí ở thẻ công ty khác chỉ cộng dòng người xem được xem tiền: đơn mua cần "thu_mua.xem" của công ty lập đơn (như 264),
--     phát sinh có phí cần "xem_nhay_cam" của thẻ đó (như 130). Dòng không được xem → không cộng, bi_an = true, nguồn vào thieu_nguon.
--   Nguồn:
--     · dat_xuong (giá giao xưởng) và phi_vc_ld (phí vận chuyển – lắp đặt): CHƯA có cột nào giữ số → luôn null + thieu_nguon.
--     · mua_hang: dòng đơn mua (264) gắn yêu cầu vật tư của thẻ trong chuỗi, đơn đã gửi (không tính nháp, huỷ) = số lượng × đơn giá.
--     · phat_sinh: phát sinh có phí (130) trên thẻ Sản xuất / Lắp đặt. Phát sinh có phí trên chính deal đã thành hoá đơn → nằm ở doanh thu.
--   Không bịa số: nguồn không có dòng xem được → so_tien null. lai_gop = doanh thu trước thuế − chi phí các nguồn có số;
--     null khi chưa có hoá đơn hoặc chưa nguồn nào có số. thieu_nguon còn phần tử = lãi gộp mới là tạm tính.
--   Hàm stable, không ghi gì (kể cả nhật ký XEM). Hoàn tác: 286_tien_du_an_rollback.sql.
begin;

create function public.tien_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi; v_the uuid[]; v_dt numeric; v_thue numeric; v_thu numeric; v_cp jsonb; v_tong numeric; v_thieu jsonb;
begin
  b := public.kiem_quyen_tien(p_deal, null);
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Tiền dự án chỉ xem từ deal (thẻ CRM)'; end if;

  -- thẻ Sản xuất / Lắp đặt của chuỗi (chỉ đi qua thẻ hai phần này, cùng hệ sinh thái)
  with recursive c(id, sau) as (
    select p_deal, 0
    union all
    select t.id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
    join public.ban_ghi t on t.id = lk.dich_id and t.da_xoa_luc is null and t.he_sinh_thai_id = b.he_sinh_thai_id
    join public.module m on m.id = t.module_id and m.ma in ('san_xuat', 'ldvc')
    where c.sau < 4)
  select coalesce(array_agg(distinct id) filter (where sau > 0), '{}') into v_the from c;

  select sum(c.tong_tien), sum(c.tien_thue), coalesce(sum((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id)), 0)
    into v_dt, v_thue, v_thu
  from public.chung_tu c where c.ban_ghi_id = p_deal and c.loai = 'hoa_don' and c.trang_thai <> 'huy';

  with dong as (
    select 'mua_hang' nguon, round(l.so_luong * l.don_gia) so_tien, public.co_quyen(d.cong_ty_id, 'thu_mua.xem') duoc
    from public.yeu_cau_vat_tu y join public.don_mua_dong l on l.yeu_cau_id = y.id join public.don_mua d on d.id = l.don_mua_id
    where y.ban_ghi_id = any (v_the) and d.trang_thai not in ('nhap', 'huy')
    union all
    select 'phat_sinh', ps.so_tien, public.co_quyen_ban_ghi(ps.ban_ghi_id, 'xem_nhay_cam')
    from public.ban_ghi_phat_sinh ps where ps.ban_ghi_id = any (v_the) and ps.co_phi
  ), nguon as (
    select n.nguon, n.thu_tu, sum(d.so_tien) filter (where d.duoc) so_tien, count(*) filter (where d.duoc) so_dong,
           coalesce(bool_or(not d.duoc), false) bi_an
    from (values ('dat_xuong', 1), ('mua_hang', 2), ('phi_vc_ld', 3), ('phat_sinh', 4)) n(nguon, thu_tu)
    left join dong d on d.nguon = n.nguon group by n.nguon, n.thu_tu)
  select jsonb_agg(jsonb_build_object('nguon', nguon, 'so_tien', so_tien, 'so_dong', so_dong, 'co_du_lieu', so_dong > 0, 'bi_an', bi_an) order by thu_tu),
         sum(so_tien),
         coalesce(jsonb_agg(nguon order by thu_tu) filter (where so_dong = 0 or bi_an), '[]')
    into v_cp, v_tong, v_thieu from nguon;
  if v_dt is null then v_thieu := '["hoa_don"]'::jsonb || v_thieu; end if;

  return jsonb_build_object(
    'doanh_thu', v_dt, 'tien_thue', v_thue, 'doanh_thu_truoc_thue', v_dt - v_thue, 'da_thu', v_thu, 'con_phai_thu', v_dt - v_thu,
    'dot', coalesce((select jsonb_agg(jsonb_build_object('ten', d.ten, 'so_tien', d.so_tien, 'han', d.han,
        'da_thu', coalesce((select sum(k.so_tien) from public.khoan_thu k where k.dot_id = d.id), 0)) order by d.thu_tu)
        from public.ban_ghi_dot_tt d where d.ban_ghi_id = p_deal), '[]'),
    'thu', coalesce((select jsonb_agg(jsonb_build_object('ngay', k.ngay, 'so_tien', k.so_tien, 'hinh_thuc', k.hinh_thuc,
        'hoa_don', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'dot', d.ten) order by k.ngay, k.tao_luc)
        from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id left join public.ban_ghi_dot_tt d on d.id = k.dot_id
        where c.ban_ghi_id = p_deal and c.loai = 'hoa_don' and c.trang_thai <> 'huy'), '[]'),
    'chi_phi', v_cp, 'tong_chi_phi', v_tong, 'lai_gop', v_dt - v_thue - v_tong, 'thieu_nguon', v_thieu);
end $$;

revoke execute on function public.tien_du_an(uuid) from public, anon;
grant execute on function public.tien_du_an(uuid) to authenticated;

commit;
