-- 608: ĐIỀU KIỆN QUA TỪNG CHẶNG — ĐỢT 1, CHỈ NHẮC (docs/36 A2; pkmax-bit 16/12 "Còn thiếu (A2 đợt 1)").
--   dieu_kien_chang(deal) → { chặng: [{ ma, ten, muc, dat }] } cho các điều kiện A2 mà phần mềm chưa kiểm
--   (điều kiện "công ty tự bật" đã là việc chặn chuyển cột, không lặp ở đây). muc = 'chan' | 'nhac' theo bảng A2:
--   đợt này KHÔNG chặn gì, 'chan' chỉ để trang dự án nói "sẽ chặn khi anh duyệt" — trigger chặn là đợt 2.
--   Quyền: gọi chi_tiet_du_an (285) — cùng câu lỗi, cùng chuỗi thẻ. KHÔNG thấy thêm gì:
--     · điều kiện của deal (báo giá, mã màu, ngày lắp) chỉ khi xem được deal;
--     · điều kiện tiền (phiếu thu cọc, lịch thanh toán, thu đủ) chỉ khi có 'xem_nhay_cam' của deal — xưởng / đội lắp công ty khác không thấy;
--     · tiếp nhận, ngày lấy hàng, có đội lắp: từ tom_tat_the (270) mà chuỗi thẻ đã trả sẵn;
--     · yêu cầu vật tư: chỉ thẻ mình xem đủ (như 607); không thấy thẻ Sản xuất nào thì không báo (không đoán).
--   Không trả số tiền. Không sửa hàm nào. Không đổi dữ liệu. Hoàn tác: 608_dieu_kien_chang_rollback.sql.
create function public.dieu_kien_chang(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $$
declare v jsonb := public.chi_tiet_du_an(p_deal); v_the uuid[]; v_xem uuid[]; v_deal boolean; v_tien boolean; d public.ban_ghi;
  v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  v_the := array(select (e ->> 'id')::uuid from jsonb_array_elements(v -> 'the') e);
  v_deal := public.co_quyen_ban_ghi(p_deal, 'xem');
  v_tien := v_deal and public.co_quyen_ban_ghi(p_deal, 'xem_nhay_cam');
  select coalesce(array_agg(i), '{}') into v_xem from unnest(v_the) i where public.co_quyen_ban_ghi(i, 'xem');
  if v_deal then v_xem := p_deal || v_xem; end if;
  select * into d from public.ban_ghi where id = p_deal;
  return (
    with the as (   -- thẻ của chuỗi còn mở (tóm tắt đã thấy qua chi_tiet_du_an)
      select b.id, m.ma, b.tiep_nhan_luc, b.ngay_giao, b.ket_thuc_luc from public.ban_ghi b join public.module m on m.id = b.module_id
      where b.id = any (v_the) and b.da_xoa_luc is null
    ), bg as (
      select ct.trang_thai from public.chung_tu ct where v_deal and ct.ban_ghi_id = p_deal and ct.loai = 'bao_gia'
    ), dk(chang, thu, ma, ten, muc, dat) as (
      select 'coc', 1, 'bao_gia', 'Đã gửi báo giá cho khách', 'nhac', case when v_deal then exists (select 1 from bg where trang_thai in ('da_gui', 'chap_nhan')) end
      union all select 'coc', 2, 'phieu_coc', 'Đã ghi phiếu thu cọc', 'chan', case when v_tien then exists (
          select 1 from public.khoan_thu kt join public.chung_tu ct on ct.id = kt.chung_tu_id where ct.ban_ghi_id = p_deal) end
      union all select 'dam_phan', 1, 'bao_gia_chot', 'Khách chấp nhận báo giá', 'nhac', case when v_deal then exists (select 1 from bg where trang_thai = 'chap_nhan') end
      union all select 'hop_dong', 1, 'lich_tt', 'Có lịch thanh toán theo đợt', 'chan', case when v_tien then exists (
          select 1 from public.ban_ghi_dot_tt t where t.ban_ghi_id = p_deal) end
      union all select 'chot_ban_ve', 1, 'ma_mau', 'Khách chốt mã màu, vật liệu', 'nhac', case when v_deal then nullif(trim(d.ma_mau), '') is not null end
      union all select 'chot_ban_ve', 2, 'ngay_lap', 'Ngày lắp hẹn khách cách hôm nay từ 7 ngày', 'chan', case when v_deal then coalesce(d.ngay_lap >= v_hom + 7, false) end
      union all select 'san_xuat', 1, 'xuong_nhan', 'Xưởng đã tiếp nhận lệnh', 'chan', case when exists (select 1 from the where ma = 'san_xuat' and ket_thuc_luc is null)
          then not exists (select 1 from the where ma = 'san_xuat' and ket_thuc_luc is null and tiep_nhan_luc is null) end
      union all select 'san_xuat', 2, 'vat_tu', 'Đã gửi yêu cầu vật tư', 'nhac', case
          when exists (select 1 from public.yeu_cau_vat_tu y where y.ban_ghi_id = any (v_xem) and y.trang_thai <> 'huy') then true
          when exists (select 1 from the where ma = 'san_xuat' and id = any (v_xem)) then false end   -- không thấy thẻ SX nào: không đoán
      union all select 'cho_giao', 1, 'doi_lap', 'Có đội lắp, đội đã nhận lệnh', 'chan',
          exists (select 1 from the where ma = 'ldvc' and ket_thuc_luc is null) and not exists (select 1 from the where ma = 'ldvc' and ket_thuc_luc is null and tiep_nhan_luc is null)
      union all select 'cho_giao', 2, 'ngay_lay', 'Có ngày lấy hàng', 'nhac', exists (select 1 from the where ngay_giao is not null)
      -- chưa có hoá đơn nào thì chưa đạt (con_phai_thu_du_an trả false khi không có hoá đơn)
      union all select 'cho_thu_tien', 1, 'thu_du', 'Đã lập hoá đơn, thu đủ', 'nhac', case when v_tien then exists (
          select 1 from public.chung_tu ct where ct.ban_ghi_id = p_deal and ct.loai = 'hoa_don' and ct.trang_thai <> 'huy') and not public.con_phai_thu_du_an(p_deal) end
    )
    select coalesce(jsonb_object_agg(x.chang, x.ds), '{}') from (
      select chang, jsonb_agg(jsonb_build_object('ma', ma, 'ten', ten, 'muc', muc, 'dat', dat) order by thu) ds
      from dk where dat is not null group by chang) x);
end $$;
revoke execute on function public.dieu_kien_chang(uuid) from public, anon;
grant execute on function public.dieu_kien_chang(uuid) to authenticated;
