-- 532: XOÁ KHOẢN THU PHẢI CÓ LÝ DO VÀ CÓ BÁO (thử vai vòng 6, G15; cùng kiểu 481).
--   Trước: xoa_khoan_thu (thân 461) xoá ngay, chỉ ghi nhật ký; hộp xác nhận không hỏi lý do, không ai được báo.
--   Nay: thêm p_ly_do (≥ 10 ký tự như 481), nhật ký ghi lý do ở "sau", báo người chốt tiền công ty bán + Sale phụ trách (bao_nguoi_chot_tien 481;
--   tin KHÔNG có số tiền, không báo chính người làm). Chữ ký đổi (uuid) → (uuid, text): bỏ hàm cũ để không còn đường xoá không lý do.
--   SIẾT. Không đổi ai được xoá (vẫn kiem_quyen_tien 'chot'). Không sửa 5 hàm chung, gui_thong_bao, bao_nguoi_chot_tien.
--   Hoàn tác: 532_xoa_khoan_thu_ly_do_rollback.sql.
begin;

drop function public.xoa_khoan_thu(uuid);
create function public.xoa_khoan_thu(p_id uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; k public.khoan_thu; b public.ban_ghi; v_ly text := nullif(trim(coalesce(p_ly_do, '')), '');
begin
  select * into k from public.khoan_thu where id = p_id;
  if not found then raise exception 'Không có khoản thu này'; end if;
  select * into c from public.chung_tu where id = k.chung_tu_id for update;
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if length(coalesce(v_ly, '')) < 10 then raise exception 'Xoá khoản thu cần ghi lý do (từ 10 ký tự)'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  delete from public.khoan_thu where id = p_id;
  perform public.cap_nhat_tt_hoa_don(c.id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'khoan_thu', p_id::text, 'DELETE',
          jsonb_build_object('hoa_don', c.id, 'ma_hoa_don', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'the', c.ban_ghi_id,
            'so_tien', k.so_tien, 'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'dot_id', k.dot_id,
            'dot', (select ten from public.ban_ghi_dot_tt where id = k.dot_id), 'ghi_chu', k.ghi_chu, 'nguoi_tao', k.nguoi_tao, 'tao_luc', k.tao_luc),
          jsonb_build_object('hoa_don', c.id, 'ly_do', v_ly), c.cong_ty_id, c.he_sinh_thai_id);
  select * into b from public.ban_ghi where id = c.ban_ghi_id;
  if found then
    perform public.bao_nguoi_chot_tien(b, 'Xoá một khoản thu của hoá đơn ' || public.ma_chung_tu(c.loai, c.so, c.phien_ban) || ' — ' || public.nhan_ban_ghi(b)
      || '. Lý do: ' || v_ly, true);
  end if;
end $$;
revoke execute on function public.xoa_khoan_thu(uuid, text) from public, anon;
grant execute on function public.xoa_khoan_thu(uuid, text) to authenticated;

insert into public.schema_migrations (ten) values ('532_xoa_khoan_thu_ly_do');
commit;
