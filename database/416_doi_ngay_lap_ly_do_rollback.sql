-- Hoàn tác 416: trả dat_ngay_lap về thân 280 (2 tham số, không bắt lý do), bỏ xem_truoc_ngay_lap. Chạy trước 415_rollback.
begin;
drop function if exists public.xem_truoc_ngay_lap(uuid, date);
drop function if exists public.dat_ngay_lap(uuid, date, text, text);
CREATE OR REPLACE FUNCTION public.dat_ngay_lap(p_id uuid, p_ngay date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.ban_ghi; v_giao date;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal để đổi ngày lắp' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Ngày lắp đặt ở deal; thẻ Sản xuất nhận theo deal'; end if;
  if b.ngay_lap is not distinct from p_ngay then return; end if;
  -- 279: ngày lắp không ở quá khứ, không trước ngày lấy hàng của thẻ Lắp đặt đang mở
  if p_ngay < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lắp % đã qua — chọn ngày từ hôm nay', to_char(p_ngay, 'DD/MM/YYYY'); end if;
  select max(x.ngay_giao) into v_giao from public.ban_ghi x join public.module m on m.id = x.module_id
  where m.ma = 'ldvc' and x.ket_thuc_luc is null and x.da_xoa_luc is null and x.id in (select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id
                 union select l3.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id
                       join public.ban_ghi_lien_ket l3 on l3.nguon_id = l2.dich_id where l1.nguon_id = p_id);
  if p_ngay < v_giao then
    raise exception 'Ngày lắp % trước ngày lấy hàng % của thẻ Lắp đặt — đổi ngày lấy hàng trước', to_char(p_ngay, 'DD/MM/YYYY'), to_char(v_giao, 'DD/MM/YYYY');
  end if;
  update public.ban_ghi set ngay_lap = p_ngay, cap_nhat_luc = now() where id = p_id;
  -- 262: cả thẻ Lắp đặt (con của thẻ Sản xuất — hai bước)
  for d in select x.* from public.ban_ghi x join public.module m on m.id = x.module_id
           where m.ma in ('san_xuat', 'ldvc') and x.ket_thuc_luc is null and x.da_xoa_luc is null
             and x.id in (select lk.dich_id from public.ban_ghi_lien_ket lk where lk.nguon_id = p_id
                          union select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id) loop
    update public.ban_ghi set ngay_lap = p_ngay, cap_nhat_luc = now(),
      -- 280: ngày hoàn thành SX đang theo quy định (= lắp cũ − 2) thì dời theo; xưởng đã tự xếp thì giữ
      ngay_xong_kh = case when d.ngay_xong_kh = b.ngay_lap - 2 and p_ngay is not null then p_ngay - 2 else d.ngay_xong_kh end,
      han_chot = coalesce((select p_ngay - g.so_ngay_truoc_lap from public.module_buoc g where g.id = d.buoc_id and g.so_ngay_truoc_lap is not null), han_chot)
    where id = d.id;
    perform public.gui_thong_bao(d.he_sinh_thai_id, d.phu_trach_id, 'Ngày lắp của ' || public.nhan_ban_ghi(d) || ' đổi: '
      || coalesce(to_char(b.ngay_lap, 'DD/MM/YYYY'), 'chưa có') || ' → ' || coalesce(to_char(p_ngay, 'DD/MM/YYYY'), 'bỏ ngày'), d.id);
  end loop;
  perform public.dong_bo_lich_hen_ke_hoach(p_id);   -- 279
end $function$;
revoke execute on function public.dat_ngay_lap(uuid, date) from public, anon;
grant execute on function public.dat_ngay_lap(uuid, date) to authenticated;
commit;
