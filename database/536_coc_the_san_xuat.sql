-- 536: DÒNG "CỌC: ĐÃ THU / CHƯA THU" TRÊN THẺ SẢN XUẤT CÙNG CÔNG TY VỚI DEAL (thử vai vòng 6, xưởng X1; báo cáo tổng hợp mục 4).
--   Trước: xưởng không biết deal đã thu cọc chưa (490 chỉ báo người xem tiền công ty bán); thứ duy nhất nói về cọc là mô tả deal chép sang.
--   Nay: coc_the_sx(thẻ Sản xuất) trả 'da_thu' | 'chua_thu' | null cho người XEM ĐƯỢC thẻ đó:
--     · null (giao diện không hiện gì): thẻ không phải Sản xuất, không có deal gốc, deal gốc Ở CÔNG TY KHÁC thẻ (việc giữa hai công ty là
--       TRÌNH anh Hùng — không đổi), hoặc deal chưa có đợt thanh toán nào.
--     · "cọc" = đợt thanh toán đầu của deal (thứ tự hạn rồi thứ tự lưu, như coc_chua_thu 490 / cổng giao hàng 460); 'da_thu' khi tổng đã thu
--       của deal (khoản thu trên chứng từ chưa huỷ — cùng cách cộng của 490) ≥ số tiền đợt đó. Không xét hạn: chưa tới hạn mà chưa thu vẫn là "chưa thu".
--   NỚI (nhỏ, có chủ đích): người xem được thẻ Sản xuất cùng công ty với deal biết thêm MỘT cờ đã / chưa thu cọc. Không số tiền, không tên đợt,
--     không hạn, không gì về công ty khác. Không sửa hàm nào có sẵn. Hoàn tác: 536_coc_the_san_xuat_rollback.sql.
begin;

create function public.coc_the_sx(p_sx uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare s public.ban_ghi; d public.ban_ghi; v_coc numeric; v_thu numeric;
begin
  select * into s from public.ban_ghi where id = p_sx;
  if not found or not public.co_quyen_ban_ghi(p_sx, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  if (select ma from public.module where id = s.module_id) <> 'san_xuat' then return null; end if;
  select * into d from public.ban_ghi where id = public.the_deal_goc(p_sx);
  if not found or d.cong_ty_id is distinct from s.cong_ty_id then return null; end if;
  select so_tien into v_coc from public.ban_ghi_dot_tt where ban_ghi_id = d.id order by han, thu_tu limit 1;
  if v_coc is null then return null; end if;
  select coalesce(sum(k.so_tien), 0) into v_thu from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id
  where c.ban_ghi_id = d.id and c.trang_thai <> 'huy';
  return case when v_thu >= v_coc then 'da_thu' else 'chua_thu' end;
end $$;
revoke execute on function public.coc_the_sx(uuid) from public, anon;
grant execute on function public.coc_the_sx(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('536_coc_the_san_xuat');
commit;
