-- Hoàn tác 564: mở lại quyền chạy 4 hàm kiểm khuôn quy cách như sau 563.
begin;
grant execute on function public.quy_cach_gt_hop_le(jsonb), public.quy_cach_mau_hop_le(jsonb),
  public.quy_cach_dong_hop_le(jsonb), public.quy_cach_ct_hang(jsonb) to public;
delete from public.schema_migrations where ten = '564_dong_quyen_ham_quy_cach';
commit;
