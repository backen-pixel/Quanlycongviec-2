-- 565: CỔNG GIAO HÀNG — tiền của đợt khác không che được đợt đang nợ (vòng thử 10, L7, deal #413). Chỉ SIẾT, không nới quyền ai.
--   Lỗ: thieu_thanh_toan (460) cộng TOÀN BỘ tiền đã thu của deal nhưng chỉ cộng các đợt CÓ HẠN ≤ ngày giao. Đợt không hạn đứng trước
--   (Đặt cọc, Trước giao hàng, Sau nghiệm thu…) có tiền thu được tính vào "đã thu" mà không tính vào "phải thu" → đợt có hạn đang nợ
--   bị che. #413: đợt "Trước giao lần 2" 6 tr hạn 09/12 chưa thu, đã thu 110 tr cho ba đợt không hạn → cổng cho qua.
--   Sửa: phải thu = các đợt có hạn ≤ max(hôm nay, ngày giao) + các đợt KHÔNG hạn đứng TRƯỚC (thu_tu nhỏ hơn) đợt tới hạn cuối cùng.
--   Đợt không hạn đứng sau mọi đợt tới hạn, hoặc deal không có đợt nào tới hạn: vẫn không tính như 460 (K1 "tính theo ngày giao"
--   là luật tiền, đang TRÌNH anh Hùng). Câu lỗi vẫn bắt đầu 'đợt "…"' (giao diện và ghi_de_cong_giao dựa vào chữ "Chưa qua cổng").
--   Người gọi giữ nguyên: trigger chan_nhay_cong_giao, ghi_de_cong_giao, trang_thai_cong, tổng quan ERP (288), nhãn cảnh báo (506).
--   Không sửa: tien_cac_du_an (290) và cọc khi bàn giao (490) có cách tính riêng — chưa đổi. Không đụng 5 hàm chung.
--   Hoàn tác: 565_cong_giao_dot_khong_han_rollback.sql.
begin;

create or replace function public.thieu_thanh_toan(p_id uuid) returns text
language plpgsql stable security definer set search_path to '' as $function$
declare v_deal uuid; v_thu numeric; v_ton numeric := 0; r record; v_moc int;
        v_hom date := greatest((now() at time zone 'Asia/Ho_Chi_Minh')::date, (select ngay_giao from public.ban_ghi where id = p_id));
begin
  v_deal := public.the_deal_goc(p_id);
  if v_deal is null then return 'không tìm thấy deal gốc để kiểm thanh toán'; end if;
  if not exists (select 1 from public.ban_ghi_dot_tt where ban_ghi_id = v_deal) then return 'deal chưa có lịch thanh toán (đợt cọc)'; end if;
  -- đợt tới hạn đứng sau cùng; không có thì không đợt nào phải thu
  select max(thu_tu) into v_moc from public.ban_ghi_dot_tt where ban_ghi_id = v_deal and han <= v_hom;
  if v_moc is null then return null; end if;
  select coalesce(sum(k.so_tien), 0) into v_thu from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id
  where c.ban_ghi_id = v_deal and c.trang_thai <> 'huy';
  for r in select ten, so_tien, han from public.ban_ghi_dot_tt
           where ban_ghi_id = v_deal and (han <= v_hom or (han is null and thu_tu < v_moc)) order by thu_tu, han loop
    v_ton := v_ton + r.so_tien;
    if v_ton > v_thu then
      return format('đợt "%s" (%s) chưa thu đủ', r.ten,
                    case when r.han is null then 'không hạn, đứng trước đợt đã tới hạn' else 'hạn ' || to_char(r.han, 'DD/MM/YYYY') end);
    end if;
  end loop;
  return null;
end $function$;
revoke execute on function public.thieu_thanh_toan(uuid) from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('565_cong_giao_dot_khong_han');
commit;
