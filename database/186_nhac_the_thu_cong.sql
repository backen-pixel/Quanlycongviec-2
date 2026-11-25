-- 186: NÚT "NHẮC" Ở THEO DÕI HẠN (docs/16 nhánh II). nhac_the(p_ids): người dùng chọn nhiều thẻ → thông báo cho người phụ trách từng thẻ.
--   Phải xem được MỌI thẻ đã chọn (co_quyen_ban_ghi 'xem'), không thì từ chối cả lượt. Tối đa 100 thẻ một lần.
--   Bỏ qua thẻ chưa giao và thẻ chính người bấm phụ trách. Trả số thông báo đã gửi. Không ghi nhac_da_gui (nhắc tay luôn gửi).
--   Hoàn tác: 186_nhac_the_thu_cong_rollback.sql.
begin;

create function public.nhac_the(p_ids uuid[]) returns int
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_ten text; v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_so int := 0; b public.ban_ghi;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if coalesce(cardinality(p_ids), 0) = 0 then raise exception 'Chọn ít nhất một thẻ'; end if;
  if cardinality(p_ids) > 100 then raise exception 'Nhắc tối đa 100 thẻ một lần'; end if;
  if exists (select 1 from unnest(p_ids) x where not public.co_quyen_ban_ghi(x, 'xem')) then
    raise exception 'Không có quyền với một số thẻ đã chọn' using errcode = '42501';
  end if;
  select ho_ten into v_ten from public.nhan_vien where id = v_toi;
  for b in select * from public.ban_ghi where id = any (p_ids) and phu_trach_id is not null and phu_trach_id <> v_toi loop
    perform public.gui_thong_bao(b.he_sinh_thai_id, b.phu_trach_id,
      v_ten || ' nhắc bạn: ' || public.nhan_ban_ghi(b)
        || case when b.han_chot < v_nay then ' — quá hạn ' || to_char(b.han_chot, 'DD/MM/YYYY')
                when b.han_chot is not null then ' — hạn ' || to_char(b.han_chot, 'DD/MM/YYYY') else '' end, b.id);
    v_so := v_so + 1;
  end loop;
  return v_so;
end $$;

revoke execute on function public.nhac_the(uuid[]) from public, anon;
grant execute on function public.nhac_the(uuid[]) to authenticated;

insert into public.schema_migrations (ten) values ('186_nhac_the_thu_cong');
commit;
