-- Gỡ 246: bỏ kênh "the:", trigger phát bình luận mới, tin mẫu trả lời nhanh. duoc_vao_kenh trở về thân 028.
begin;

drop trigger if exists binh_luan_bao_moi on public.ban_ghi_binh_luan;
drop function if exists public.binh_luan_bao_moi();
drop function if exists public.dat_tin_mau_binh_luan(uuid, jsonb);
alter table public.module drop column if exists tin_mau_binh_luan;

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
