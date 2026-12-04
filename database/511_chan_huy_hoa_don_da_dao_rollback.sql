-- Hoàn tác 511: trả thân 086 của doi_trang_thai_chung_tu. Không đụng dữ liệu.
begin;

create or replace function public.doi_trang_thai_chung_tu(p_id uuid, p_trang_thai text) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu;
begin
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if;
  perform public.kiem_quyen_tien(c.ban_ghi_id, case c.loai when 'bao_gia' then 'sua' else 'chot' end);
  if c.loai = 'hoa_don' then
    if p_trang_thai <> 'huy' then raise exception 'Trạng thái hoá đơn tự tính theo khoản thu'; end if;
    if exists (select 1 from public.khoan_thu where chung_tu_id = p_id) then raise exception 'Hoá đơn đã có khoản thu — xoá khoản thu trước khi huỷ'; end if;
  end if;
  if c.loai = 'don_hang' and p_trang_thai = 'huy' and exists (select 1 from public.chung_tu where goc_id = p_id and trang_thai <> 'huy') then
    raise exception 'Đơn đã có hoá đơn — huỷ hoá đơn trước';
  end if;
  begin
    update public.chung_tu set trang_thai = p_trang_thai, cap_nhat_luc = now() where id = p_id;
  exception when check_violation then raise exception 'Trạng thái không hợp lệ cho loại chứng từ này'; end;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'UPDATE', jsonb_build_object('trang_thai', c.trang_thai), jsonb_build_object('trang_thai', p_trang_thai),
          c.cong_ty_id, c.he_sinh_thai_id);
end $$;

revoke execute on function public.doi_trang_thai_chung_tu(uuid, text) from public, anon;
grant execute on function public.doi_trang_thai_chung_tu(uuid, text) to authenticated;

commit;
