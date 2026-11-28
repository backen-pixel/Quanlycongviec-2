-- 270: KẾ HOẠCH SX & VC/LĐ trên deal (nút Thao tác, theo QLCV1 "Thiết lập kế hoạch SX & VC/LĐ") — chỉ đọc thêm, không đổi luật.
--   · ds_cong_ty_xuong: mỗi xưởng kèm các cột Sản xuất (pipeline xưởng đó dùng — cùng cách tao_the_san_xuat chọn cột bắt đầu)
--     và số ngày trước lắp → web dựng lịch lùi từ ngày lắp trước khi bàn giao.
--   · tom_tat_the: thêm cong_ty_id, ngay_lap, ngay_giao, tiep_nhan_luc → hành trình deal hiện xưởng / đơn vị lắp đã nhận chưa, ngày giao.
--   Hoàn tác: 270_ke_hoach_sx_ld_rollback.sql.
begin;

create or replace function public.ds_cong_ty_xuong(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare b public.ban_ghi; v_sx uuid;
begin
  select * into b from public.ban_ghi where id = p_deal;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'sua') then
    raise exception 'Cần quyền sửa deal để bàn giao Sản xuất' using errcode = '42501';
  end if;
  select id into v_sx from public.module where he_sinh_thai_id = b.he_sinh_thai_id and ma = 'san_xuat' and dang_hoat_dong;
  return jsonb_build_object(
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten,
                  -- 270: cột (trừ huỷ) của pipeline chứa cột bắt đầu ở xưởng này, kèm số ngày trước lắp
                  'buoc', (select coalesce(jsonb_agg(jsonb_build_object('ten', g.ten, 'loai', g.loai, 'so_ngay_truoc_lap', g.so_ngay_truoc_lap) order by g.thu_tu), '[]')
                           from public.module_buoc g
                           where g.pipeline_id = (select pipeline_id from public.module_buoc where id = public.buoc_bat_dau(v_sx, c.id, null))
                             and g.dang_hoat_dong and g.loai <> 'huy'))
                  order by c.id <> b.cong_ty_id, c.ten), '[]')
                from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = v_sx
                where c.he_sinh_thai_id = b.he_sinh_thai_id),
    'truong', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'ten', t.ten, 'kieu', t.kieu, 'lua_chon', t.lua_chon, 'bat_buoc', t.bat_buoc) order by t.thu_tu), '[]')
               from public.module_truong t where t.module_id = v_sx),
    'ngay_lap', b.ngay_lap,
    'co_san_xuat', public.the_sx_cua_deal(p_deal) is not null);
end $function$;

create or replace function public.tom_tat_the(p_id uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'module', m.ten, 'module_ma', m.ma, 'cong_ty', c.ten,
           'buoc', mb.ten, 'buoc_loai', mb.loai, 'han_chot', b.han_chot, 'ket_thuc_luc', b.ket_thuc_luc,
           'qua_han', b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date,
           'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
           'mo_duoc', public.co_quyen_ban_ghi(b.id, 'xem'),
           -- 270: kế hoạch SX & VC/LĐ
           'cong_ty_id', b.cong_ty_id, 'ngay_lap', b.ngay_lap, 'ngay_giao', b.ngay_giao, 'tiep_nhan_luc', b.tiep_nhan_luc)
  from public.ban_ghi b join public.module m on m.id = b.module_id join public.cong_ty c on c.id = b.cong_ty_id
  left join public.module_buoc mb on mb.id = b.buoc_id
  where b.id = p_id
$$;

commit;
