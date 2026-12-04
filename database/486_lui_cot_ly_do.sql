-- 486: LÙI CỘT / MỞ LẠI THẺ ĐÃ KẾT THÚC PHẢI CÓ LÝ DO, BÁO SALE + NGƯỜI CỦA THẺ (bai-hoc.md 5.1 #6, ca 5, 6; lỗ H7, H9).
--   Ca 5: xưởng lùi thẻ SX "Hoàn thành" về "Kiểm tra" để làm lại — Sale không biết. Ca 6: điều phối kéo thẻ Lắp đặt về cột đầu, không lý do.
--   Trigger before update of buoc_id (như 460):
--   · Sản xuất / Lắp đặt – Vận chuyển: mọi lần LÙI (về cột thu_tu nhỏ hơn trong cùng pipeline, trừ sang cột huỷ — chuyen_buoc đã bắt lý do huỷ)
--     và MỞ LẠI (thẻ đã kết thúc về cột không phải thắng / huỷ).
--   · CRM: chỉ khi thẻ ĐÃ KẾT THÚC — mở lại deal thắng / thua, lùi trong pipeline Khách (toàn cột "thắng"). Lead / Deal đang chạy lùi cột
--     như cũ (thao tác thường ngày của Sale, không phải sửa sai sau khi đã chốt).
--   · Lý do lấy từ app.ly_do (chuyen_buoc đặt từ p_ly_do, như 296 / 405), ít nhất 3 ký tự; thiếu → lỗi bắt đầu "Ghi lý do".
--   · Báo (gui_thong_bao): người phụ trách thẻ, người tham gia thẻ, Sale (phụ trách deal gốc — link mở deal). Không báo người tự làm.
--     Tin chỉ có tên thẻ, tên cột, người làm, lý do — không số tiền.
--   · KHÔNG chặn đường hệ thống: không đăng nhập, đổi cột từ trong trigger khác, đổi pipeline (khu vực / công ty / loại).
--   Không sửa 5 hàm chung, không nới quyền. Hoàn tác: 486_lui_cot_ly_do_rollback.sql.
begin;

create function public.bat_ly_do_lui_cot() returns trigger
language plpgsql security definer set search_path = '' as $$
declare cu public.module_buoc; d public.module_buoc; v_toi uuid := public.toi(); v_mo boolean; v_tin text; n uuid; dl public.ban_ghi; v_ma text;
  v_ly text := trim(coalesce(current_setting('app.ly_do', true), ''));
begin
  if new.buoc_id is not distinct from old.buoc_id or old.buoc_id is null then return new; end if;
  if v_toi is null or pg_trigger_depth() > 1 then return new; end if;   -- đường hệ thống
  select ma into v_ma from public.module where id = new.module_id;
  if v_ma not in ('crm', 'san_xuat', 'ldvc') or (v_ma = 'crm' and old.ket_thuc_luc is null) then return new; end if;
  select * into cu from public.module_buoc where id = old.buoc_id;
  select * into d from public.module_buoc where id = new.buoc_id;
  if d.loai = 'huy' or cu.pipeline_id is distinct from d.pipeline_id then return new; end if;
  v_mo := old.ket_thuc_luc is not null and d.loai not in ('thang', 'huy');
  if not v_mo and d.thu_tu >= cu.thu_tu then return new; end if;
  if length(v_ly) < 3 then
    raise exception 'Ghi lý do %', case when v_mo then 'mở lại thẻ đã kết thúc' else 'lùi về giai đoạn "' || d.ten || '"' end;
  end if;
  v_tin := left((select ho_ten from public.nhan_vien where id = v_toi) || case when v_mo then ' mở lại ' else ' lùi ' end
    || public.nhan_ban_ghi(new) || ' từ "' || cu.ten || '" về "' || d.ten || '". Lý do: ' || v_ly, 500);
  for n in select distinct x from (select new.phu_trach_id union all select nhan_vien_id from public.ban_ghi_nguoi where ban_ghi_id = new.id) s(x)
           where x is not null and x <> v_toi loop
    perform public.gui_thong_bao(new.he_sinh_thai_id, n, v_tin, new.id);
  end loop;
  select * into dl from public.ban_ghi where id = public.the_deal_goc(new.id) and id <> new.id and da_xoa_luc is null;
  if found and dl.phu_trach_id is not null and dl.phu_trach_id <> v_toi and dl.phu_trach_id is distinct from new.phu_trach_id
     and not exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = new.id and nhan_vien_id = dl.phu_trach_id) then
    perform public.gui_thong_bao(dl.he_sinh_thai_id, dl.phu_trach_id, v_tin, dl.id);
  end if;
  return new;
end $$;
create trigger bat_ly_do_lui_cot before update of buoc_id on public.ban_ghi for each row execute function public.bat_ly_do_lui_cot();

revoke execute on function public.bat_ly_do_lui_cot() from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('486_lui_cot_ly_do');

commit;
