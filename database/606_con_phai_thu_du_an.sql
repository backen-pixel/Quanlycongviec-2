-- 606: CỜ "CÒN PHẢI THU" CHO TRANG MỘT DỰ ÁN — để chặng "Chờ thu tiền" ở trang chi tiết khớp danh sách dự án (287).
--   Lỗi gặp 16/12: đơn #474 ở danh sách là Chờ thu tiền (lắp xong, hoá đơn còn nợ), trang chi tiết ghi Hoàn thành
--   (chang7ChiTiet coi lắp xong là xong vì chi_tiet_du_an 285 không có thông tin tiền).
--   con_phai_thu_du_an(deal) → boolean, ĐÚNG luật của ds_du_an 287: chỉ khi mình có 'xem_nhay_cam' của deal; tổng hoá đơn chưa huỷ − khoản thu > 0.
--   Không trả số tiền. Người không xem được tiền nhận false (như danh sách: thấy 'xong'). Phải xem được deal (co_quyen_ban_ghi 'xem'), không thì lỗi.
--   KHÔNG NỚI. Không sửa hàm nào. Hoàn tác: 606_con_phai_thu_du_an_rollback.sql.
create function public.con_phai_thu_du_an(p_deal uuid) returns boolean
language plpgsql stable security definer set search_path to '' as $$
begin
  if not public.co_quyen_ban_ghi(p_deal, 'xem') then raise exception 'Không có quyền xem dự án này' using errcode = '42501'; end if;
  return public.co_quyen_ban_ghi(p_deal, 'xem_nhay_cam') and coalesce((
    select sum(ct.tong_tien) - coalesce(sum((select sum(kt.so_tien) from public.khoan_thu kt where kt.chung_tu_id = ct.id)), 0)
    from public.chung_tu ct where ct.ban_ghi_id = p_deal and ct.loai = 'hoa_don' and ct.trang_thai <> 'huy'), 0) > 0;
end $$;
revoke execute on function public.con_phai_thu_du_an(uuid) from public, anon;
grant execute on function public.con_phai_thu_du_an(uuid) to authenticated;
