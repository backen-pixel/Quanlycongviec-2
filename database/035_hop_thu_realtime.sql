-- 035: HỘP THƯ REALTIME — tin khách mới / tin gửi đổi trạng thái → phát tín hiệu ngay qua Supabase Realtime
--   Kênh riêng tư "hst:<HST>" (đã có từ chat 017, chỉ thành viên HST vào được). Chỉ phát MÃ hội thoại, không nội dung:
--   màn Nhắn tin nghe tín hiệu rồi tải lại qua API như cũ → quyền xem tin vẫn kiểm đầy đủ ở hop_thu / hop_thu_chi_tiet.
--   Phát lỗi không được làm hỏng việc ghi tin (nuốt lỗi); trang vẫn tự tải lại định kỳ làm đường dự phòng.
begin;

create function public.hop_thu_bao_doi() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid;
begin
  select k.he_sinh_thai_id into v_hst
  from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id where h.id = new.hoi_thoai_id;
  if v_hst is not null then
    begin
      perform realtime.send(jsonb_build_object('hoi_thoai_id', new.hoi_thoai_id), 'hop_thu', 'hst:' || v_hst, true);
    exception when others then null;   -- Realtime trục trặc không chặn ghi tin
    end;
  end if;
  return null;
end $$;

-- tin mới (khách gửi / mình gửi / echo) và tin gửi đổi trạng thái (đang gửi → đã gửi / lỗi, mã tin thật)
create trigger hop_thu_bao_doi after insert or update of trang_thai, ma_tin on public.kh_tin_nhan
  for each row execute function public.hop_thu_bao_doi();

revoke execute on function public.hop_thu_bao_doi() from public, anon, authenticated;

commit;
