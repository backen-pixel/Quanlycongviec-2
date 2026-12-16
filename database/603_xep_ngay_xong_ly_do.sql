-- 603: XƯỞNG ĐỔI NGÀY XONG CỦA LỆNH PHẢI GHI LÝ DO VÀ BÁO SALE (docs/36 D1 — phần còn lại sau 600).
--   Trước: kéo lệnh ở trang Kế hoạch sản xuất (hoặc sửa "Xưởng dự kiến xong" trên thẻ) gọi thẳng dat_ngay_xong_kh (272/280):
--     đổi ngày không lý do, Sale của đơn không biết.
--   xep_ngay_xong(thẻ SX, ngày | null, lý do): cổng DUY NHẤT từ ứng dụng.
--     · Cùng quyền với 272 ("Xếp kế hoạch sản xuất" trên thẻ — kiểm trước, để người không có quyền không thấy câu hỏi lý do).
--     · Xếp lần đầu (đang chưa xếp) hoặc không đổi: không cần lý do, không báo ai.
--     · ĐỔI ngày đã xếp (kể cả bỏ xếp): lý do 3–500 ký tự → nhật ký (app.ly_do), rồi báo người giữ deal gốc (phụ trách deal) nếu không phải chính mình.
--     · Ràng buộc ngày (sau ngày lấy hàng / lắp, thẻ kết thúc…) giữ nguyên ở dat_ngay_xong_kh.
--   SIẾT: thu quyền gọi thẳng dat_ngay_xong_kh của authenticated — chỉ còn qua hàm này và qua duyệt đề nghị (600, security definer, đã tự ghi lý do + báo).
--   Không sửa thân hàm nào. Hoàn tác: 603_xep_ngay_xong_ly_do_rollback.sql.
create function public.xep_ngay_xong(p_id uuid, p_ngay date, p_ly_do text) returns void
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; v_toi uuid := public.toi(); v_ly text := trim(coalesce(p_ly_do, '')); v_ly_cu text; v_deal uuid; v_sale uuid;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'ke_hoach') then raise exception 'Cần quyền "Xếp kế hoạch sản xuất" để xếp lịch' using errcode = '42501'; end if;
  if b.ngay_xong_kh is null or b.ngay_xong_kh is not distinct from p_ngay then
    perform public.dat_ngay_xong_kh(p_id, p_ngay);   -- xếp lần đầu / không đổi
    return;
  end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do đổi ngày xưởng xong (từ 3 ký tự) — Sale của đơn sẽ được báo'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  v_ly_cu := current_setting('app.ly_do', true);
  perform set_config('app.ly_do', 'Đổi ngày xưởng xong: ' || v_ly, true);
  perform public.dat_ngay_xong_kh(p_id, p_ngay);
  perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true);
  v_deal := public.the_deal_goc(p_id);
  if v_deal is not null then
    select phu_trach_id into v_sale from public.ban_ghi where id = v_deal;
    if v_sale is not null and v_sale is distinct from v_toi then
      perform public.gui_thong_bao(b.he_sinh_thai_id, v_sale, left(
        coalesce((select ho_ten from public.nhan_vien where id = v_toi), 'Xưởng') || ' đổi ngày xưởng xong ' || public.nhan_ban_ghi(b) || ': '
        || to_char(b.ngay_xong_kh, 'DD/MM/YYYY') || ' → ' || coalesce(to_char(p_ngay, 'DD/MM/YYYY'), 'bỏ xếp') || ' — ' || v_ly, 500), v_deal);
    end if;
  end if;
end $function$;
revoke execute on function public.xep_ngay_xong(uuid, date, text) from public, anon;
grant execute on function public.xep_ngay_xong(uuid, date, text) to authenticated;

-- SIẾT: không gọi thẳng hàm cũ từ ứng dụng nữa (bỏ qua lý do). Hàm security definer (600 duyệt đề nghị, 603) vẫn gọi được.
revoke execute on function public.dat_ngay_xong_kh(uuid, date) from authenticated;
