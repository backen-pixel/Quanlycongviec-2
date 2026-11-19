-- 045: TIN VÀO — ÍT LẦN GỌI DB HƠN (backend Singapore ↔ Supabase Sydney ~0,1 giây mỗi lần gọi)
--   Trước: mỗi tin 3–4 lần gọi (khach_can_ten, ghi_tin_khach, dat_ten_khach, tin_vao_xong). Giờ:
--     · khach_can_ten_nhieu: một lần cho cả lượt — khách nào chưa có trên kênh (cần hỏi tên) + token Trang / OA (mã hoá)
--     · ghi_tin_vao: một lần mỗi tin — ghi tin (ghi_tin_khach), ghi kết quả hỏi tên (dat_ten_khach), báo xong / lỗi (tin_vao_xong)
--   Hành vi giữ nguyên: ghi lỗi → tin_vao_xong hẹn lại như cũ; ghi tên lỗi không làm hỏng tin (chỉ cảnh báo).
--   Chỉ service_role (thợ chạy nền). Hàm cũ giữ nguyên (backend cũ vẫn chạy được).
--   PHẢI áp trước khi deploy backend mới (thiếu hàm → tin kẹt "đang chạy", nhặt lại mỗi 10 phút).
--   Hoàn tác: drop khach_can_ten_nhieu, ghi_tin_vao (backend cũ dùng hàm cũ).
begin;

-- Khách chưa có trên kênh trong danh sách [{kenh, tai_khoan, ma}] (tối đa 200) → [{kenh, tai_khoan, ma, token}]
create function public.khach_can_ten_nhieu(p_ds jsonb) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('kenh', x.kenh, 'tai_khoan', x.tai_khoan, 'ma', x.ma, 'token', b.token)), '[]')
  from (select distinct kenh, tai_khoan, ma from jsonb_to_recordset(
          case when jsonb_typeof(p_ds) = 'array' then (select jsonb_agg(e) from (select e from jsonb_array_elements(p_ds) e limit 200) s) end)
          as r(kenh text, tai_khoan text, ma text)) x
  join public.ket_noi_kenh k on k.kenh = x.kenh and k.tai_khoan = x.tai_khoan and k.dang_bat
  join public.ket_noi_bi_mat b on b.ket_noi_id = k.id
  where not exists (select 1 from public.doi_tac_kenh d where d.kenh = x.kenh and d.tai_khoan = x.tai_khoan and d.ma = x.ma)
$$;

-- Một tin của hàng đợi: ghi + (nếu đã hỏi tên) ghi tên + báo xong / lỗi — một lần gọi
create function public.ghi_tin_vao(p_id bigint, p_tham jsonb, p_hoi_ten boolean default false, p_loi_ten text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare kq jsonb; v_loi text;
begin
  begin
    kq := public.ghi_tin_khach(p_tham ->> 'p_kenh', p_tham ->> 'p_tai_khoan', p_tham ->> 'p_ma_khach', p_tham ->> 'p_ten_khach',
                               p_tham ->> 'p_chieu', p_tham ->> 'p_ma_tin', p_tham ->> 'p_noi_dung',
                               coalesce(p_tham -> 'p_tep', '[]'), (p_tham ->> 'p_luc')::timestamptz);
  exception when others then v_loi := sqlerrm;
  end;
  if v_loi is null and coalesce(p_hoi_ten, false) then
    begin   -- ghi tên lỗi: tin vẫn xong (khách được hỏi lại tên ở lượt bổ sung)
      perform public.dat_ten_khach(p_tham ->> 'p_kenh', p_tham ->> 'p_tai_khoan', p_tham ->> 'p_ma_khach', p_tham ->> 'p_ten_khach', p_loi_ten);
    exception when others then raise warning 'Ghi tên khách lỗi: %', sqlerrm;
    end;
  end if;
  perform public.tin_vao_xong(p_id, v_loi);
  return coalesce(kq, '{}') || jsonb_build_object('loi', v_loi);
end $$;

revoke execute on function public.khach_can_ten_nhieu(jsonb), public.ghi_tin_vao(bigint, jsonb, boolean, text) from public, anon, authenticated;
grant execute on function public.khach_can_ten_nhieu(jsonb), public.ghi_tin_vao(bigint, jsonb, boolean, text) to service_role;

commit;
