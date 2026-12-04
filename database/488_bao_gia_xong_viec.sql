-- 488: VIỆC "BÁO GIÁ" TỰ XONG KHI TRÊN THẺ CÓ BÁO GIÁ ĐÃ GỬI / CHẤP NHẬN (bai-hoc.md 5.1 #13, ca 1).
--   Ca 1: việc "Báo giá" bắt tải tệp Excel làm minh chứng, dù BG-00004 do chính hệ thống lập ngay trên thẻ → Sale tải tệp .xlsx giả cho qua.
--   Trigger sau khi chứng từ báo giá vào "đã gửi" hoặc "chấp nhận" (doi_trang_thai_chung_tu, chuyen_chung_tu): việc chưa xong của thẻ là
--   việc "Úp báo giá" (253 up_bao_gia) hoặc tên có "báo giá" → xong, kết quả ghi mã báo giá (minh chứng là chứng từ trong hệ thống),
--   người xong = người đổi trạng thái. Việc đã xong giữ nguyên. Bộ tuần tự: mở lượt việc kế (mo_luot_viec).
--   Phần "minh chứng không chỉ kiểm đuôi tệp" làm ở máy chủ API (kiểm đầu tệp khi gắn tệp vào việc) — không ở SQL.
--   Không nới quyền: chỉ người đã đổi được trạng thái báo giá mới kích. Hoàn tác: 488_bao_gia_xong_viec_rollback.sql.
begin;

create function public.bao_gia_xong_viec() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.loai <> 'bao_gia' or new.trang_thai not in ('da_gui', 'chap_nhan') or new.trang_thai is not distinct from old.trang_thai then return null; end if;
  update public.ban_ghi_viec v set xong_luc = now(), xong_boi = public.toi(),
    ket_qua = coalesce(v.ket_qua, 'Tự xong: báo giá ' || public.ma_chung_tu(new.loai, new.so, new.phien_ban)
      || case new.trang_thai when 'da_gui' then ' đã gửi khách' else ' được khách chấp nhận' end)
  where v.ban_ghi_id = new.ban_ghi_id and v.xong_luc is null and (v.up_bao_gia or v.tieu_de ilike '%báo giá%');
  if found then perform public.mo_luot_viec(new.ban_ghi_id); end if;
  return null;
end $$;
create trigger bao_gia_xong_viec after update of trang_thai on public.chung_tu
  for each row execute function public.bao_gia_xong_viec();

revoke execute on function public.bao_gia_xong_viec() from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('488_bao_gia_xong_viec');

commit;
