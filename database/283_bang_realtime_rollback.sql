-- Gỡ 283: bỏ kênh "bang:", trigger phát đổi thẻ; duoc_vao_kenh và policy gửi trở về thân 246 / 017.
begin;

drop trigger if exists ban_ghi_bao_doi_them on public.ban_ghi;
drop trigger if exists ban_ghi_bao_doi_sua on public.ban_ghi;
drop function if exists public.ban_ghi_bao_doi();

drop policy qlcv_chat_gui on realtime.messages;
create policy qlcv_chat_gui on realtime.messages for insert to authenticated
  with check (extension in ('broadcast', 'presence') and public.duoc_vao_kenh(topic)
              and split_part(topic, ':', 1) in ('hoi_thoai', 'hst'));

create or replace function public.duoc_vao_kenh(p_topic text) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare v_loai text := split_part(p_topic, ':', 1); v_id uuid;
begin
  if (auth.jwt() ->> 'client_id') is not null then return false; end if; -- ứng dụng kết nối chỉ dùng cổng MCP (chỉ đọc)
  begin v_id := split_part(p_topic, ':', 2)::uuid; exception when others then return false; end;
  return case v_loai
    when 'nv' then v_id = public.toi()
    when 'hoi_thoai' then public.la_thanh_vien_hoi_thoai(v_id)
    when 'hst' then exists (select 1 from public.nhan_vien where id = public.toi() and he_sinh_thai_id = v_id)
    when 'the' then public.co_quyen_ban_ghi(v_id, 'xem')
    else false end;
end $$;

commit;
