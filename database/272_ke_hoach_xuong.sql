-- 272: KẾ HOẠCH SẢN XUẤT — trang lịch xưởng (quản đốc xếp ngày xong cho từng đơn, so với sức làm mỗi ngày).
--   · ban_ghi.ngay_xong_kh: ngày xưởng dự kiến làm xong thẻ Sản xuất (xưởng tự xếp; khác ngày lắp — lời hứa với khách, do deal giữ).
--     Không được sau ngày lấy hàng (thẻ Lắp đặt) / ngày lắp.
--   · cong_ty_module.suc_lam_ngay: số đơn xưởng làm xong tối đa mỗi ngày — ngày nào xếp quá thì lịch báo đỏ (không chặn).
--   · ke_hoach_xuong(cong_ty | null, tu, den): thẻ đang làm (đã / chưa xếp, xếp trước khoảng = trễ kế hoạch) + thẻ xếp trong khoảng, sức làm.
--     Quyền xem như Kanban (pham_vi_ban_ghi san_xuat.xem). null = mọi công ty xưởng người hỏi thuộc (Trợ lý AI / MCP).
--   · dat_ngay_xong_kh(thẻ, ngày | null): quyền sửa thẻ Sản xuất. dat_suc_lam(công ty, số | null): "Chốt / thắng" Sản xuất phạm vi cả công ty.
--   Hoàn tác: 272_ke_hoach_xuong_rollback.sql.
begin;

alter table public.ban_ghi add column ngay_xong_kh date;
alter table public.cong_ty_module add column suc_lam_ngay int constraint cong_ty_module_suc_lam_ngay_check check (suc_lam_ngay between 1 and 999);

-- hạn cuối của xưởng = ngày lấy hàng (thẻ Lắp đặt đã có) hoặc ngày lắp
create function public.han_xuong(p_sx uuid) returns date
language sql stable security definer set search_path to '' as $function$
  select coalesce((select l.ngay_giao from public.ban_ghi l where l.id = public.the_ldvc_cua(p_sx)), (select ngay_lap from public.ban_ghi where id = p_sx))
$function$;

create function public.ke_hoach_xuong(p_cong_ty uuid, p_tu date, p_den date) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare v_ct uuid[];
begin
  if p_tu is null or p_den is null or p_den < p_tu or p_den - p_tu > 92 then raise exception 'Khoảng ngày không hợp lệ (tối đa 93 ngày)'; end if;
  select array_agg(c.id) into v_ct from public.cong_ty c
  where (p_cong_ty is null or c.id = p_cong_ty)
    and (c.id in (select t.cong_ty_id from public.thanh_vien t where t.nhan_vien_id = public.toi() and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
         or c.he_sinh_thai_id in (select public.hst_toi_quan_tri()));
  return jsonb_build_object(
    'suc_lam', (select coalesce(jsonb_object_agg(cm.cong_ty_id, cm.suc_lam_ngay), '{}') from public.cong_ty_module cm
                join public.module m on m.id = cm.module_id and m.ma = 'san_xuat' where cm.cong_ty_id = any (v_ct) and cm.suc_lam_ngay is not null),
    'sua_suc_lam', p_cong_ty is not null and public.pham_vi_ban_ghi(p_cong_ty, 'san_xuat.chot', null, null, null, null),
    'the', (select coalesce(jsonb_agg(x.j order by x.k nulls first, x.so), '[]') from (
      select b.ngay_xong_kh k, b.so, jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'cong_ty_id', b.cong_ty_id, 'cong_ty', c.ten,
        'giai_doan', g.ten, 'ket_thuc', b.ket_thuc_luc is not null, 'han_chot', b.han_chot,
        'tre', b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date,
        'ngay_lap', b.ngay_lap, 'ngay_giao', (select l.ngay_giao from public.ban_ghi l where l.id = public.the_ldvc_cua(b.id)),
        'ngay_xong_kh', b.ngay_xong_kh, 'da_tiep_nhan', b.tiep_nhan_luc is not null, 'phu_trach', nv.ho_ten,
        'phan_loai', (select string_agg(b.truong ->> t.id::text, ', ') from public.module_truong t where t.module_id = b.module_id and t.ten = 'Phân loại'),
        'sua', public.co_quyen_ban_ghi(b.id, 'sua')) j
      from public.ban_ghi b
      join public.module m on m.id = b.module_id and m.ma = 'san_xuat'
      join public.cong_ty c on c.id = b.cong_ty_id
      join public.module_buoc g on g.id = b.buoc_id
      left join public.nhan_vien nv on nv.id = b.phu_trach_id
      where b.cong_ty_id = any (v_ct) and b.da_xoa_luc is null and g.loai <> 'huy'
        and ((b.ket_thuc_luc is null and (b.ngay_xong_kh is null or b.ngay_xong_kh <= p_den)) or b.ngay_xong_kh between p_tu and p_den)
        and public.pham_vi_ban_ghi(b.cong_ty_id, 'san_xuat.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
      limit 500) x));
end $function$;

create function public.dat_ngay_xong_kh(p_id uuid, p_ngay date) returns void
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; v_han date;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Cần quyền sửa thẻ Sản xuất để xếp lịch' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'san_xuat' then raise exception 'Chỉ xếp lịch cho thẻ Sản xuất'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc — không xếp lịch nữa'; end if;
  v_han := public.han_xuong(p_id);
  if p_ngay > v_han then
    raise exception 'Ngày xong % sau ngày % (%) — lùi ngày lắp ở deal trước', to_char(p_ngay, 'DD/MM/YYYY'),
      case when public.the_ldvc_cua(p_id) is not null then 'lấy hàng' else 'lắp' end, to_char(v_han, 'DD/MM/YYYY');
  end if;
  if b.ngay_xong_kh is not distinct from p_ngay then return; end if;
  update public.ban_ghi set ngay_xong_kh = p_ngay, cap_nhat_luc = now() where id = p_id;
end $function$;

create function public.dat_suc_lam(p_cong_ty uuid, p_so int) returns void
language plpgsql security definer set search_path to '' as $function$
begin
  -- pham_vi_ban_ghi với thẻ / người null: chỉ đúng khi phạm vi "cả công ty" hoặc quản trị HST
  if not public.pham_vi_ban_ghi(p_cong_ty, 'san_xuat.chot', null, null, null, null) then
    raise exception 'Cần quyền "Chốt / thắng" Sản xuất cả công ty để đặt sức làm' using errcode = '42501';
  end if;
  if p_so is not null and (p_so < 1 or p_so > 999) then raise exception 'Sức làm 1–999 đơn / ngày'; end if;
  update public.cong_ty_module cm set suc_lam_ngay = p_so from public.module m
  where cm.cong_ty_id = p_cong_ty and m.id = cm.module_id and m.ma = 'san_xuat';
  if not found then raise exception 'Công ty này chưa dùng module Sản xuất'; end if;
end $function$;

revoke execute on function public.han_xuong(uuid) from public, anon, authenticated;
revoke execute on function public.ke_hoach_xuong(uuid, date, date), public.dat_ngay_xong_kh(uuid, date), public.dat_suc_lam(uuid, int) from public, anon;
grant execute on function public.ke_hoach_xuong(uuid, date, date), public.dat_ngay_xong_kh(uuid, date), public.dat_suc_lam(uuid, int) to authenticated;

commit;
