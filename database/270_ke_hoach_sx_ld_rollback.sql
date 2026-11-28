-- Hoàn tác 270: trả ds_cong_ty_xuong (thân 260) và tom_tat_the (thân 130).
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
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.id <> b.cong_ty_id, c.ten), '[]')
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
           'mo_duoc', public.co_quyen_ban_ghi(b.id, 'xem'))
  from public.ban_ghi b join public.module m on m.id = b.module_id join public.cong_ty c on c.id = b.cong_ty_id
  left join public.module_buoc mb on mb.id = b.buoc_id
  where b.id = p_id
$$;

commit;
