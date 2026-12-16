-- 511: VÁ V2-1 (docs/soat/tien.md, vòng 2): #3 còn đường "Huỷ hoá đơn". Phát sinh tăng đã bị đảo (510 chặn xoá phát sinh) nhưng huỷ thẳng
--   hoá đơn +N của nó vẫn được → hoá đơn giảm −N còn → trừ hai lần (14 → 11 → 8 tr). Chỉ SIẾT, không nới quyền.
--   doi_trang_thai_chung_tu (thân 086, bản duy nhất): hoá đơn của phát sinh đã bị đảo thì không huỷ được — xoá phát sinh giảm trước
--   (huỷ hoá đơn giảm), rồi xoá phát sinh tăng (huỷ hoá đơn tăng). Không đụng 5 hàm chung, gop_doi_tac.
--   Hoàn tác: 511_chan_huy_hoa_don_da_dao_rollback.sql.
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
    if exists (select 1 from public.ban_ghi_phat_sinh p where p.hoa_don_id = p_id
               and exists (select 1 from public.ban_ghi_phat_sinh g where g.dao_id = p.id)) then
      raise exception 'Phát sinh của hoá đơn này đã bị đảo bằng phát sinh giảm — xoá phát sinh giảm trước';
    end if;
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
