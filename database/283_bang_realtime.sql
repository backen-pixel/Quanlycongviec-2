-- 283: KANBAN REALTIME — thẻ tự cập nhật khi người khác đổi; thấy ai đang kéo / đang xem thẻ nào.
--   Kênh riêng tư "bang:<công ty>:<module>" (cùng khuôn 017 / 246):
--   · duoc_vao_kenh: vào được khi là quản trị HST của công ty, hoặc đang làm ở công ty đó và có quyền <module>.xem (phạm vi nào cũng được,
--     vì mỗi tín hiệu chỉ có MÃ thẻ; Kanban tải lại qua API nên RLS vẫn lọc thẻ ngoài phạm vi). Người công ty khác được thêm vào một thẻ (282),
--     người HST khác, ứng dụng kết nối (client_id): không vào.
--   · Trigger trên ban_ghi: thêm thẻ, hoặc đổi cột / phụ trách / hạn / tên / ưu tiên / kết thúc / xoá / chuyển module → phát 'the_doi'
--     kèm { id thẻ, boi = người đổi }. Không kèm nội dung thẻ. Phát lỗi không chặn ghi thẻ (nuốt lỗi, như 035 / 246).
--   · Client chỉ được phát PRESENCE trên kênh bang: (ai đang kéo / đang xem: tên + mã thẻ); không tự phát broadcast được.
--   Không sửa thân 5 hàm chung. Hoàn tác: 283_bang_realtime_rollback.sql.
begin;

create or replace function public.duoc_vao_kenh(p_topic text) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare v_loai text := split_part(p_topic, ':', 1); v_id uuid; v_md uuid;
begin
  if (auth.jwt() ->> 'client_id') is not null then return false; end if; -- ứng dụng kết nối chỉ dùng cổng MCP (chỉ đọc)
  begin v_id := split_part(p_topic, ':', 2)::uuid; exception when others then return false; end;
  if v_loai = 'bang' then
    begin v_md := split_part(p_topic, ':', 3)::uuid; exception when others then return false; end;
    if p_topic <> 'bang:' || v_id || ':' || v_md then return false; end if;   -- đúng dạng chuẩn, không đuôi thừa
  end if;
  return case v_loai
    when 'nv' then v_id = public.toi()
    when 'hoi_thoai' then public.la_thanh_vien_hoi_thoai(v_id)
    when 'hst' then exists (select 1 from public.nhan_vien where id = public.toi() and he_sinh_thai_id = v_id)
    when 'the' then public.co_quyen_ban_ghi(v_id, 'xem')
    -- 283: bảng Kanban của một module ở một công ty
    when 'bang' then exists (
      select 1 from public.cong_ty c join public.module m on m.id = v_md and m.he_sinh_thai_id = c.he_sinh_thai_id
      where c.id = v_id and (
        c.he_sinh_thai_id in (select public.hst_toi_quan_tri())
        or exists (select 1 from public.thanh_vien t
                   where t.nhan_vien_id = public.toi() and t.cong_ty_id = c.id
                     and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date)
                     and public.pham_vi_hieu_luc(t.he_sinh_thai_id, t.vai_tro, t.nhan_vien_id, t.cong_ty_id, m.ma || '.xem') is not null)))
    else false end;
end $$;

-- Client phát được: broadcast + presence ở hoi_thoai / hst (như 017); CHỈ presence ở bang: (tín hiệu đổi thẻ chỉ DB phát).
drop policy qlcv_chat_gui on realtime.messages;
create policy qlcv_chat_gui on realtime.messages for insert to authenticated
  with check (extension in ('broadcast', 'presence') and public.duoc_vao_kenh(topic)
              and (split_part(topic, ':', 1) in ('hoi_thoai', 'hst') or (split_part(topic, ':', 1) = 'bang' and extension = 'presence')));

create function public.ban_ghi_bao_doi() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_tin jsonb := jsonb_build_object('id', new.id, 'boi', public.toi());
begin
  begin
    perform realtime.send(v_tin, 'the_doi', 'bang:' || new.cong_ty_id || ':' || new.module_id, true);
    if tg_op = 'UPDATE' and (old.cong_ty_id, old.module_id) is distinct from (new.cong_ty_id, new.module_id) then
      perform realtime.send(v_tin, 'the_doi', 'bang:' || old.cong_ty_id || ':' || old.module_id, true);   -- bảng cũ bỏ thẻ đi
    end if;
  exception when others then null;   -- Realtime trục trặc không chặn ghi thẻ
  end;
  return null;
end $$;

create trigger ban_ghi_bao_doi_them after insert on public.ban_ghi
  for each row execute function public.ban_ghi_bao_doi();
create trigger ban_ghi_bao_doi_sua after update on public.ban_ghi
  for each row when ((old.buoc_id, old.phu_trach_id, old.han_chot, old.han_gio, old.tieu_de, old.uu_tien, old.ket_thuc_luc, old.da_xoa_luc,
                      old.module_id, old.cong_ty_id)
             is distinct from (new.buoc_id, new.phu_trach_id, new.han_chot, new.han_gio, new.tieu_de, new.uu_tien, new.ket_thuc_luc, new.da_xoa_luc,
                      new.module_id, new.cong_ty_id))
  execute function public.ban_ghi_bao_doi();

revoke execute on function public.ban_ghi_bao_doi() from public, anon, authenticated;

commit;
