-- 537: ĐỊA CHỈ LẮP TRÊN LỊCH LẮP TUẦN VÀ BẢNG ĐIỀU PHỐI ĐỘI (thử vai vòng 6, đội lắp; báo cáo tổng hợp mục 4).
--   Trước: tra_lap_dat không trả địa chỉ → điều phối / đội phải mở từng thẻ mới biết lắp ở đâu.
--   Nay: tra_lap_dat (thân 506 — file số lớn nhất định nghĩa hàm này) thêm MỘT trường 'dia_chi_lap' = thong_tin_lap(thẻ).dia_chi_lap (497:
--   địa chỉ lắp riêng của deal gốc, trống thì địa chỉ khách; thẻ không có deal gốc thì null). Mọi phần khác của hàm giữ nguyên.
--   Không NỚI: chỉ điền khi người gọi xem được chính thẻ đó (co_quyen_ban_ghi 'xem' — đúng điều kiện thong_tin_lap đang cho đọc địa chỉ này
--   trên thẻ, và địa chỉ đã nằm trong mô tả thẻ Lắp đặt từ 497). Không sửa thong_tin_lap, 5 hàm chung. Hoàn tác: 537_lich_lap_dia_chi_rollback.sql.
begin;

create or replace function public.tra_lap_dat(p_tu date, p_den date) returns jsonb
language sql stable security definer set search_path to '' as $function$
  select coalesce(jsonb_agg(j order by k), '[]') from (
    select least(coalesce(b.ngay_giao, b.ngay_lap), coalesce(b.ngay_lap, b.ngay_giao)) k, jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de,
      'cong_ty', c.ten, 'giai_doan', g.ten, 'ket_thuc', b.ket_thuc_luc is not null, 'ngay_giao', b.ngay_giao, 'ngay_lap', b.ngay_lap,
      'phu_trach', nv.ho_ten, 'da_tiep_nhan', b.tiep_nhan_luc is not null,
      -- 298: lịch lắp tuần (lắp nhiều ngày, giờ, lọc theo người tham gia)
      'cong_ty_id', b.cong_ty_id, 'buoc_id', b.buoc_id, 'gio_giao', to_char(b.gio_giao, 'HH24:MI'), 'gio_lap', to_char(b.gio_lap, 'HH24:MI'),
      'so_ngay_lap', coalesce(b.so_ngay_lap, 1),
      'nguoi_tham_gia', (select jsonb_agg(x.ho_ten) from public.ban_ghi_nguoi n join public.nhan_vien x on x.id = n.nhan_vien_id where n.ban_ghi_id = b.id),
      'canh_bao', public.canh_bao_the(b.id),   -- 506: nhãn Chưa qua cổng / Tạm dừng
      -- 537: địa chỉ lắp (497) — đúng giá trị và đúng quyền của thong_tin_lap (người xem được thẻ); không xem được thẻ thì null
      'dia_chi_lap', case when public.co_quyen_ban_ghi(b.id, 'xem') then public.thong_tin_lap(b.id) ->> 'dia_chi_lap' end) j
    from public.ban_ghi b
    join public.module m on m.id = b.module_id and m.ma = 'ldvc'
    join public.cong_ty c on c.id = b.cong_ty_id
    join public.module_buoc g on g.id = b.buoc_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    where b.da_xoa_luc is null and (b.ngay_giao between p_tu and p_den
      or (b.ngay_lap <= p_den and b.ngay_lap + coalesce(b.so_ngay_lap, 1) - 1 >= p_tu))   -- 298: lắp nhiều ngày bắt đầu trước khoảng
      and b.cong_ty_id in (select t.cong_ty_id from public.thanh_vien t where t.nhan_vien_id = public.toi()
                           union select c2.id from public.cong_ty c2 where c2.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
      and public.pham_vi_ban_ghi(b.cong_ty_id, 'ldvc.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
    limit 200) x
$function$;

insert into public.schema_migrations (ten) values ('537_lich_lap_dia_chi');
commit;
