-- 246: BÌNH LUẬN THẺ — REALTIME + TIN MẪU TRẢ LỜI NHANH (QLCV1 commentThreadLiveUx, CRM_DEAL_COMMENT_QUICK_REPLIES)
--   A. Kênh riêng tư "the:<thẻ>": duoc_vao_kenh cho vào khi co_quyen_ban_ghi(thẻ, 'xem'). Bình luận mới (kể cả trả lời) → trigger phát
--      tín hiệu 'binh_luan' chỉ kèm MÃ bình luận + người viết, không nội dung: chi tiết thẻ nghe rồi tải lại qua API như cũ, nên bình
--      luận riêng tư (243) vẫn lọc đủ ở chi_tiet_ban_ghi. Phát lỗi không chặn ghi bình luận (nuốt lỗi, như 035).
--   B. module.tin_mau_binh_luan: tối đa 12 câu, mỗi câu 1–200 ký tự, mặc định rỗng. dat_tin_mau_binh_luan: chỉ quản trị HST (như 244).
begin;

-- ── A. Kênh realtime của thẻ ──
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

create function public.binh_luan_bao_moi() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  begin
    perform realtime.send(jsonb_build_object('id', new.id, 'nguoi_id', new.nguoi_id), 'binh_luan', 'the:' || new.ban_ghi_id, true);
  exception when others then null;   -- Realtime trục trặc không chặn ghi bình luận
  end;
  return null;
end $$;

create trigger binh_luan_bao_moi after insert on public.ban_ghi_binh_luan
  for each row execute function public.binh_luan_bao_moi();

revoke execute on function public.binh_luan_bao_moi() from public, anon, authenticated;

-- ── B. Tin mẫu trả lời nhanh ──
alter table public.module add column tin_mau_binh_luan text[] not null default '{}'
  constraint module_tin_mau_binh_luan_check check (cardinality(tin_mau_binh_luan) <= 12);

create function public.dat_tin_mau_binh_luan(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) > 12 or exists (select 1 from jsonb_array_elements(p_ds) x
      where jsonb_typeof(x) <> 'string' or length(trim(x #>> '{}')) not between 1 and 200) then
    raise exception 'Tin mẫu: tối đa 12 câu, mỗi câu 1–200 ký tự';
  end if;
  update public.module set tin_mau_binh_luan = array(
    select trim(x #>> '{}') from jsonb_array_elements(p_ds) with ordinality as u(x, i) order by i)
  where id = p_module;
end $$;

revoke execute on function public.dat_tin_mau_binh_luan(uuid, jsonb) from public, anon;
grant execute on function public.dat_tin_mau_binh_luan(uuid, jsonb) to authenticated;

commit;
