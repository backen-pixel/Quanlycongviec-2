-- 574: SỬA SAU THỬ VAI VÒNG 13 (docs/nghien-cuu/thu-vai/vong-13/bao-cao-tong-hop.md, chỗ nặng 1) — L1 qua hộp Kế hoạch của deal.
--   Lỗi: thẻ Lắp đặt #6, #7, #8 Sale lập từ hộp Kế hoạch SX & VC/LĐ (ke_hoach_ldvc) ra "Chưa giao", 0 thành viên — hộp không có ô chọn người lắp.
--     573 chỉ thêm ô cho hộp Bàn giao Lắp đặt của Xưởng.
--   Sửa: ds_cong_ty_xuong (thân 293) trả 'nguoi' cho mỗi đơn vị lắp ('cong_ty_ld'), dùng ds_nguoi_lap của 573.
--     ke_hoach_ldvc không đổi: đã chuyển nguyên p_du_lieu sang tao_the_ldvc, mà 573 cho hàm này nhận và kiểm phu_trach_id.
--   Cần 573 áp trước. NỚI nhẹ: người có quyền "Bàn giao" của deal thấy tên (không SĐT, không email) nhân viên có quyền Lắp đặt
--     của đơn vị lắp trong cùng HST — như 573 với người sửa thẻ Sản xuất.
--   Không đụng 5 hàm chung, gop_doi_tac. Hoàn tác: 574_ke_hoach_ld_chon_nguoi_rollback.sql.
begin;

CREATE OR REPLACE FUNCTION public.ds_cong_ty_xuong(p_deal uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_sx uuid;
begin
  select * into b from public.ban_ghi where id = p_deal;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501';
  end if;
  select id into v_sx from public.module where he_sinh_thai_id = b.he_sinh_thai_id and ma = 'san_xuat' and dang_hoat_dong;
  return jsonb_build_object(
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten,
                  -- 270: cột (trừ huỷ) của pipeline chứa cột bắt đầu ở xưởng này, kèm số ngày trước lắp
                  'buoc', (select coalesce(jsonb_agg(jsonb_build_object('ten', g.ten, 'loai', g.loai, 'so_ngay_truoc_lap', g.so_ngay_truoc_lap) order by g.thu_tu), '[]')
                           from public.module_buoc g
                           where g.pipeline_id = (select pipeline_id from public.module_buoc where id = public.buoc_bat_dau(v_sx, c.id, null))
                             and g.dang_hoat_dong and g.loai <> 'huy'),
                  -- 293: đội thành viên dự án của xưởng (người còn làm ở xưởng)
                  'thanh_vien', (select coalesce(jsonb_agg(jsonb_build_object('id', nv.id, 'ho_ten', nv.ho_ten) order by s.thu_tu), '[]')
                                 from public.sx_thanh_vien s join public.nhan_vien nv on nv.id = s.nhan_vien_id
                                 where s.cong_ty_id = c.id and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = s.nhan_vien_id
                                   and t.cong_ty_id = c.id and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))))
                  order by c.id <> b.cong_ty_id, c.ten), '[]')
                from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = v_sx
                where c.he_sinh_thai_id = b.he_sinh_thai_id),
    -- 271: đơn vị lắp đặt chọn được khi lập kế hoạch
    -- 574 (vòng 13 L1): kèm người lắp của từng đơn vị (ds_nguoi_lap 573) để hộp Kế hoạch có ô chọn người nhận lệnh
    'cong_ty_ld', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten, 'nguoi', public.ds_nguoi_lap(c.id, m.id)) order by c.id <> b.cong_ty_id, c.ten), '[]')
                   from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id
                   join public.module m on m.id = cm.module_id and m.ma = 'ldvc' and m.dang_hoat_dong and m.he_sinh_thai_id = b.he_sinh_thai_id
                   where c.he_sinh_thai_id = b.he_sinh_thai_id),
    'truong', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'ten', t.ten, 'kieu', t.kieu, 'lua_chon', t.lua_chon, 'bat_buoc', t.bat_buoc) order by t.thu_tu), '[]')
               from public.module_truong t where t.module_id = v_sx),
    'ngay_lap', b.ngay_lap,
    'co_san_xuat', public.the_sx_cua_deal(p_deal) is not null,
    'da_chot', public.da_chot_de_ban_giao(p_deal), 'cot_ban_giao', public.cot_ban_giao(p_deal));   -- 279
end $function$;

commit;
