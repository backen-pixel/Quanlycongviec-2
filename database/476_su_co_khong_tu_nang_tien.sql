-- 476: PHÁT SINH TIỀN KHÔNG TỰ THÀNH SỰ CỐ (báo cáo thử vai vòng 4, 03/12/2026, bai-hoc-2 mục 2 và 5.1 #2; ca 24, 26, 28).
--   Lỗi của 471: trigger su_co_truoc_them coi MỌI dòng phát sinh trên thẻ Lắp đặt có tên loại "Sự cố…" là sự cố, kể cả phát sinh CÓ PHÍ
--   và phát sinh GIẢM (giảm luôn có phí, 425). Điều phối ghi tiền "nhà xe đền", "đền sàn trầy" → sinh một sự cố giả mức "ảnh hưởng",
--   không xoá được (471), mở mãi; Sale nhận tin "Sự cố…" thừa.
--   Sửa (chỉ thân su_co_truoc_them, thân 471): đường phát sinh chung (ghi_phat_sinh, không qua bao_su_co) chỉ tự thành sự cố khi
--   thẻ Lắp đặt + tên loại "Sự cố…" (như 471) + KHÔNG phí (co_phi = false; phát sinh giảm có co_phi = true nên cũng loại).
--   Giữ nguyên các hành vi khác của 471: bao_su_co (người báo tự chọn mức) vẫn ghi được sự cố có phí → mức "ảnh hưởng"; dòng không phí
--   có ảnh hưởng hạn vẫn tự nâng "ảnh hưởng"; ai được báo, không xoá, đóng kèm cách xử lý, trang_thai_su_co: như cũ.
--   Dòng tiền có phí loại "Sự cố…" giờ là phát sinh thường: xoá được như trước 471 (hoá đơn đi theo ghi_phat_sinh / xoa_phat_sinh, không đổi).
--   Không làm: sự cố giả đã sinh trước 476 không sửa dữ liệu (không phân biệt được với sự cố có phí báo qua bao_su_co) — đóng bằng
--   dong_su_co. Loại "Bồi thường / ghi chú tiền", ô "bên chịu", báo kế toán: chưa làm (bên chịu là tiền giữa công ty — TRÌNH anh Hùng).
--   SIẾT (ít dòng thành sự cố hơn → ít tin hơn). Không ai thấy thêm gì. Không sửa 5 hàm chung, ghi_phat_sinh, gui_thong_bao.
--   Hoàn tác: 476_su_co_khong_tu_nang_tien_rollback.sql.
begin;

create or replace function public.su_co_truoc_them() returns trigger
language plpgsql set search_path = '' as $$
declare b public.ban_ghi; v_muc text := nullif(current_setting('app.su_co', true), '');
begin
  select * into b from public.ban_ghi where id = new.ban_ghi_id;
  if (select ma from public.module where id = b.module_id) is distinct from 'ldvc' then return new; end if;
  -- 476: đường chung chỉ tự thành sự cố khi loại "Sự cố…" và không phí (dòng có phí / giảm là tiền, không phải sự cố)
  if v_muc is null and (new.loai_ten not like 'Sự cố%' or new.co_phi) then return new; end if;
  new.su_co := case when coalesce(v_muc, 'tai_cho') = 'tai_cho' and (new.co_phi or new.so_ngay_han is not null) then 'anh_huong' else coalesce(v_muc, 'tai_cho') end;
  perform public.bao_tin_su_co(b, new.su_co, 'Sự cố ở ' || public.nhan_ban_ghi(b) || ' ('
    || case new.su_co when 'tai_cho' then 'xử lý tại chỗ' when 'anh_huong' then 'ảnh hưởng ngày hoặc tiền' else 'thiếu / sai hàng' end || '): '
    || coalesce(new.ghi_chu, new.loai_ten) || coalesce(' · ảnh hưởng hạn +' || new.so_ngay_han || ' ngày', ''));
  return new;
end $$;
revoke execute on function public.su_co_truoc_them() from public, anon, authenticated;

commit;
