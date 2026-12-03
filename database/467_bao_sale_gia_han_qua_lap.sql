-- 467: XƯỞNG GIA HẠN THẺ SẢN XUẤT QUA NGÀY LẮP → BÁO SALE NGAY (báo cáo thử bốn vai 03/12/2026, mục 4 #16: N2).
--   Trigger sau khi hạn chót thẻ Sản xuất tăng mà hạn mới SAU ngày lắp: báo người phụ trách deal gốc (Sale), kèm lý do gia hạn (app.ly_do
--   của sua_ban_ghi 405). Mọi đường gia hạn đều đi qua (sua_ban_ghi, gia hạn theo phát sinh 465, duyệt đề nghị đổi hạn 415).
--   Không báo khi: hạn đổi vì ngày lắp đổi (dat_ngay_lap) hoặc vì thẻ chuyển cột (chuyen_buoc); Sale tự làm; thẻ đã kết thúc / đã xoá.
--   Tin chỉ có tên thẻ, tên deal, hai ngày, lý do — Sale đã thấy hạn cột thẻ Sản xuất qua xem trước dời ngày lắp (416). Không nới quyền.
--   Không làm: bắt gia hạn qua ngày lắp thành đề nghị dời ngày lắp (TRÌNH anh Hùng, D4). Hoàn tác: 467_bao_sale_gia_han_qua_lap_rollback.sql.
begin;

create function public.bao_sale_gia_han_qua_lap() returns trigger
language plpgsql security definer set search_path = '' as $$
declare d public.ban_ghi;
begin
  if (select ma from public.module where id = new.module_id) <> 'san_xuat' then return null; end if;
  select * into d from public.ban_ghi where id = public.the_deal_goc(new.id);
  if not found or d.phu_trach_id is null or d.phu_trach_id is not distinct from public.toi() then return null; end if;
  perform public.gui_thong_bao(d.he_sinh_thai_id, d.phu_trach_id, left('Xưởng gia hạn ' || public.nhan_ban_ghi(new) || ' tới '
    || to_char(new.han_chot, 'DD/MM/YYYY') || ', sau ngày lắp ' || to_char(new.ngay_lap, 'DD/MM/YYYY') || ' của ' || public.nhan_ban_ghi(d)
    || coalesce(' — ' || nullif(current_setting('app.ly_do', true), ''), '') || '. Báo khách hoặc đề nghị xưởng xong sớm hơn.', 500), d.id);
  return null;
end $$;
create trigger bao_sale_gia_han_qua_lap after update of han_chot on public.ban_ghi
  for each row when (new.han_chot > coalesce(old.han_chot, '-infinity'::date) and new.han_chot > new.ngay_lap
                     and old.ngay_lap is not distinct from new.ngay_lap and old.buoc_id is not distinct from new.buoc_id
                     and new.ket_thuc_luc is null and new.da_xoa_luc is null)
  execute function public.bao_sale_gia_han_qua_lap();
-- hàm trigger SECURITY DEFINER: client không gọi trực tiếp (049 DEF-4)
revoke execute on function public.bao_sale_gia_han_qua_lap() from public, anon, authenticated;

commit;
