-- 583: AI ghi sổ chỉ bằng khoá service + công tắc/hạn mức AI lưu được (T-447: DEF-3 = AI-2, AI-3, COV-1).
--   • ai_ghi_su_dung cũ (024) mở cho authenticated, nhận số token do client tự báo → thành viên bất kỳ đốt hết hạn mức AI cả
--     tháng của công ty. Thay bằng bản có p_nhan_vien, CHỈ service_role gọi (backend lấy nhan_vien_id / cong_ty từ ai_bat_dau
--     đã chạy bằng token người dùng) + trần mỗi lượt (vào <= 1.000.000, ra <= 100.000).
--   • dat_ai_cong_ty: ai_bat / ai_han_muc_thang chưa từng được cấp UPDATE nên Cấu hình công ty không lưu được. Hàm DEFINER,
--     đòi to_chuc.sua; nhật ký do trigger nhat_ky_cong_ty (001) ghi.
begin;

drop function public.ai_ghi_su_dung(uuid, text, integer, integer, integer, integer, text[], text, text);

create function public.ai_ghi_su_dung(p_cong_ty uuid, p_nhan_vien uuid, p_mo_hinh text, p_vao integer, p_ra integer,
  p_cache_doc integer, p_cache_ghi integer, p_cong_cu text[], p_cau_hoi text, p_loi text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid;
begin
  select he_sinh_thai_id into v_hst from public.cong_ty where id = p_cong_ty;
  if v_hst is null or not exists (select 1 from public.nhan_vien where id = p_nhan_vien and he_sinh_thai_id = v_hst) then
    raise exception 'Người hoặc công ty không hợp lệ' using errcode = '42501';
  end if;
  if coalesce(p_vao, 0) > 1000000 or coalesce(p_ra, 0) > 100000 then
    raise exception 'Số token một lượt vượt trần (vào <= 1.000.000, ra <= 100.000)' using errcode = '22003';
  end if;
  insert into public.ai_su_dung (he_sinh_thai_id, cong_ty_id, nhan_vien_id, mo_hinh, token_vao, token_ra, cache_doc, cache_ghi, cong_cu, cau_hoi, loi)
  values (v_hst, p_cong_ty, p_nhan_vien, left(p_mo_hinh, 60),
          greatest(coalesce(p_vao, 0), 0), greatest(coalesce(p_ra, 0), 0), least(greatest(coalesce(p_cache_doc, 0), 0), 5000000),
          least(greatest(coalesce(p_cache_ghi, 0), 0), 5000000),
          coalesce(p_cong_cu[1:20], '{}'), left(p_cau_hoi, 300), left(p_loi, 300));
end $$;
revoke execute on function public.ai_ghi_su_dung(uuid, uuid, text, integer, integer, integer, integer, text[], text, text) from public, anon, authenticated;
grant execute on function public.ai_ghi_su_dung(uuid, uuid, text, integer, integer, integer, integer, text[], text, text) to service_role;

-- Bật/tắt AI và đặt hạn mức tháng của công ty. null = giữ nguyên.
create function public.dat_ai_cong_ty(p_cong_ty uuid, p_bat boolean default null, p_han_muc integer default null) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if public.toi() is null or not public.co_quyen(p_cong_ty, 'to_chuc.sua') then
    raise exception 'Không có quyền sửa cấu hình công ty' using errcode = '42501';
  end if;
  if p_han_muc is not null and p_han_muc not between 0 and 1000000000 then
    raise exception 'Hạn mức AI phải từ 0 đến 1.000.000.000 token' using errcode = '22023';
  end if;
  update public.cong_ty set ai_bat = coalesce(p_bat, ai_bat), ai_han_muc_thang = coalesce(p_han_muc, ai_han_muc_thang) where id = p_cong_ty;
end $$;
revoke execute on function public.dat_ai_cong_ty(uuid, boolean, integer) from public, anon;
grant execute on function public.dat_ai_cong_ty(uuid, boolean, integer) to authenticated;

insert into public.schema_migrations (ten) values ('583_ai_ghi_so_va_cong_tac');
commit;
