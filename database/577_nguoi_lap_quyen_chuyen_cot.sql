-- 577: SỬA SAU THỬ VAI VÒNG 15 (docs/nghien-cuu/thu-vai/vong-15/bao-cao-tong-hop.md, S5 / X4 lượt 3).
--   Ô "Người lắp nhận lệnh" liệt kê cả 28 nhân viên Phúc Đạt: la_nguoi_lap (573) lọc theo ldvc.xem, mà vai nào cũng có
--   ldvc.xem phạm vi "tham gia" (kể cả Kinh doanh). Sửa: lọc theo ldvc.chuyen_buoc — người nhận lệnh phải đi được thẻ qua các cột.
--   Kinh doanh, Admin kinh doanh, Quản đốc xưởng ra khỏi danh sách; Đội lắp, Điều phối VC, quản trị HST vẫn còn.
--   SIẾT: bớt người chọn được làm phụ trách thẻ Lắp đặt (ds_nguoi_lap, tao_the_ldvc dùng chung hàm này). Không đổi chữ ký hàm.
--   Không đụng 5 hàm chung, gop_doi_tac. Hoàn tác: 577_nguoi_lap_quyen_chuyen_cot_rollback.sql (trả thân 573).
begin;

create or replace function public.la_nguoi_lap(p_cong_ty uuid, p_nv uuid) returns boolean
language sql stable security definer set search_path to '' as $function$
  select exists (select 1 from public.thanh_vien t
    where t.nhan_vien_id = p_nv and t.cong_ty_id = p_cong_ty and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date)
      and (t.he_sinh_thai_id in (select h.he_sinh_thai_id from public.quan_tri_he_sinh_thai h where h.nhan_vien_id = p_nv)
           or public.pham_vi_hieu_luc(t.he_sinh_thai_id, t.vai_tro, t.nhan_vien_id, t.cong_ty_id, 'ldvc.chuyen_buoc') is not null))
$function$;
revoke execute on function public.la_nguoi_lap(uuid, uuid) from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('577_nguoi_lap_quyen_chuyen_cot');
commit;
