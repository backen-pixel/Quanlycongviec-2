-- 028: token ứng dụng ngoài (OAuth / MCP, có claim client_id) KHÔNG vào được kênh realtime.
--   026 chặn đường REST (PostgREST) nhưng realtime không đi qua PostgREST: kênh nv:<id> mang toàn văn tin nhắn chat và thông báo,
--   nên ai cầm token OAuth của một người là nghe được. Quyền vào kênh xét ở duoc_vao_kenh() (policy trên realtime.messages, 017)
--   → thêm điều kiện: có client_id thì từ chối mọi kênh (đọc lẫn gửi). Thân hàm còn lại như 017.
begin;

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
    else false end;
end $$;

commit;
