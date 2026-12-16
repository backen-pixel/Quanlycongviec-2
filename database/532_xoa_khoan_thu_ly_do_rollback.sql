-- Hoàn tác 532: xoa_khoan_thu về thân 461 (không lý do, không báo).
begin;
drop function public.xoa_khoan_thu(uuid, text);
create function public.xoa_khoan_thu(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; k public.khoan_thu;
begin
  select * into k from public.khoan_thu where id = p_id;
  if not found then raise exception 'Không có khoản thu này'; end if;
  select * into c from public.chung_tu where id = k.chung_tu_id for update;
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  delete from public.khoan_thu where id = p_id;
  perform public.cap_nhat_tt_hoa_don(c.id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'khoan_thu', p_id::text, 'DELETE',
          jsonb_build_object('hoa_don', c.id, 'ma_hoa_don', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'the', c.ban_ghi_id,
            'so_tien', k.so_tien, 'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'dot_id', k.dot_id,
            'dot', (select ten from public.ban_ghi_dot_tt where id = k.dot_id), 'ghi_chu', k.ghi_chu, 'nguoi_tao', k.nguoi_tao, 'tao_luc', k.tao_luc),
          jsonb_build_object('hoa_don', c.id), c.cong_ty_id, c.he_sinh_thai_id);
end $$;
revoke execute on function public.xoa_khoan_thu(uuid) from public, anon;
grant execute on function public.xoa_khoan_thu(uuid) to authenticated;
delete from public.schema_migrations where ten = '532_xoa_khoan_thu_ly_do';
commit;
