-- 564: ĐÓNG QUYỀN CHẠY 4 HÀM KIỂM KHUÔN QUY CÁCH (563) với public / anon / authenticated.
--   Các hàm chỉ dùng trong CHECK của hang_hoa_nhom / hang_hoa / ban_ghi_dong và trong luu_hang_hoa. Mọi lần ghi đi qua hàm
--   SECURITY DEFINER (chủ postgres) nên CHECK vẫn chạy được; người dùng không còn gọi thẳng qua /rpc.
--   Không nới, không siết dữ liệu: hàm không đọc bảng nào. Hoàn tác: 564_dong_quyen_ham_quy_cach_rollback.sql.
begin;

revoke execute on function public.quy_cach_gt_hop_le(jsonb), public.quy_cach_mau_hop_le(jsonb),
  public.quy_cach_dong_hop_le(jsonb), public.quy_cach_ct_hang(jsonb) from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('564_dong_quyen_ham_quy_cach');
commit;
