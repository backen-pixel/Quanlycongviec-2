-- Hoàn tác 574: trả ds_cong_ty_xuong về thân 293.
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
    'cong_ty_ld', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.id <> b.cong_ty_id, c.ten), '[]')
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
