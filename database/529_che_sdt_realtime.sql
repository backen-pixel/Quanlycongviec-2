-- 529: SOÁT LẮP ĐẶT, K-1 (docs/soat/lap-dat.md mục "Kiểm lại 527–528") — gói realtime của thông báo mang nội dung ĐÃ LƯU, không phải tham số gốc.
--   Lỗi: gui_thong_bao (023) ghi bảng thong_bao (trigger 527 che SĐT cho người không xem được deal) rồi realtime.send bằng p_noi_dung gốc,
--   nên gói "thong_bao" trên kênh nv:<người nhận> vẫn chở SĐT khách tới trình duyệt người công ty khác (và nằm trong realtime.messages). SIẾT.
--   · gui_thong_bao (thân 023): insert … returning id, noi_dung → gửi đúng nội dung đã lưu. Giữ chữ ký, quyền (đã thu của public / anon /
--     authenticated ở 023 — create or replace giữ nguyên), người nhận null thì bỏ qua, cắt 500 ký tự, realtime lỗi không chặn.
--     Mọi nơi gọi nhận tin như cũ; khác duy nhất: gói realtime = dòng trong bảng (đã qua mọi trigger before insert, kể cả 440 / 481 chỉ đặt cờ gấp).
--   Rà realtime.send còn lại: 283 the_doi chỉ gửi id thẻ; 017 / 018 / 035 / 246 là chat, hộp thư, bình luận (không chèn tiêu đề thẻ).
--   Gói đã phát trước 529 không sửa. Hoàn tác: 529_che_sdt_realtime_rollback.sql.
begin;

create or replace function public.gui_thong_bao(p_hst uuid, p_nv uuid, p_noi_dung text, p_ban_ghi uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_nd text;
begin
  if p_nv is null then return; end if;
  insert into public.thong_bao (he_sinh_thai_id, nhan_vien_id, noi_dung, ban_ghi_id) values (p_hst, p_nv, left(p_noi_dung, 500), p_ban_ghi)
  returning id, noi_dung into v_id, v_nd;   -- 529: nội dung sau trigger (527 che SĐT)
  begin
    perform realtime.send(jsonb_build_object('id', v_id, 'noi_dung', v_nd, 'ban_ghi_id', p_ban_ghi), 'thong_bao', 'nv:' || p_nv, true);
  exception when others then null; -- realtime lỗi không được chặn bàn giao
  end;
end $$;

insert into public.schema_migrations (ten) values ('529_che_sdt_realtime');

commit;
