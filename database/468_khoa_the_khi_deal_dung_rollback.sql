-- Hoàn tác 468: bỏ khoá thẻ con khi deal dừng, trả yêu cầu "tạm dừng" về "chờ mua", trả ràng buộc trạng thái 264 và thân 282 của huy_yeu_cau_vat_tu.
--   Hoàn tác 468 trước 466 (468 dùng nguoi_quan_ly_module của 466).
begin;

drop trigger khoa_the_khi_deal_dung on public.ban_ghi;
drop trigger chan_the_khoa_chuyen_cot on public.ban_ghi;
drop trigger chan_vat_tu_the_khoa on public.yeu_cau_vat_tu;
drop function public.khoa_the_khi_deal_dung();
drop function public.chan_the_khoa_chuyen_cot();
drop function public.chan_vat_tu_the_khoa();
drop function public.the_khoa_do_deal(uuid);

update public.yeu_cau_vat_tu set trang_thai = 'cho_mua', cap_nhat_luc = now() where trang_thai = 'tam_dung';
alter table public.yeu_cau_vat_tu drop constraint yeu_cau_vat_tu_trang_thai_check;
alter table public.yeu_cau_vat_tu add constraint yeu_cau_vat_tu_trang_thai_check check (trang_thai in ('cho_mua', 'da_dat', 'da_ve', 'huy'));

CREATE OR REPLACE FUNCTION public.huy_yeu_cau_vat_tu(p_id uuid, p_ly_do text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare y public.yeu_cau_vat_tu;
begin
  select * into y from public.yeu_cau_vat_tu where id = p_id for update;
  if not found or not ((public.co_quyen_ban_ghi(y.ban_ghi_id, 'sua') and not public.toi_la_thanh_vien_cheo(y.ban_ghi_id)) or public.co_quyen(y.cong_ty_id, 'thu_mua.tao')) then
    raise exception 'Không có quyền huỷ yêu cầu này' using errcode = '42501';
  end if;
  if y.trang_thai <> 'cho_mua' then raise exception 'Chỉ huỷ được yêu cầu đang chờ mua'; end if;
  if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ'; end if;
  if exists (select 1 from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id where l.yeu_cau_id = p_id and d.trang_thai = 'nhap') then
    raise exception 'Yêu cầu đang nằm trong đơn mua nháp — bỏ dòng khỏi đơn trước';
  end if;
  update public.yeu_cau_vat_tu set trang_thai = 'huy', ly_do_huy = left(trim(p_ly_do), 500), cap_nhat_luc = now() where id = p_id;
end $function$;

commit;
