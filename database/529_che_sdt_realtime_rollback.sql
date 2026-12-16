-- Hoàn tác 529: gui_thong_bao về thân 023 (gói realtime gửi tham số gốc).
begin;

create or replace function public.gui_thong_bao(p_hst uuid, p_nv uuid, p_noi_dung text, p_ban_ghi uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if p_nv is null then return; end if;
  insert into public.thong_bao (he_sinh_thai_id, nhan_vien_id, noi_dung, ban_ghi_id) values (p_hst, p_nv, left(p_noi_dung, 500), p_ban_ghi)
  returning id into v_id;
  begin
    perform realtime.send(jsonb_build_object('id', v_id, 'noi_dung', left(p_noi_dung, 500), 'ban_ghi_id', p_ban_ghi), 'thong_bao', 'nv:' || p_nv, true);
  exception when others then null; -- realtime lỗi không được chặn bàn giao
  end;
end $$;

delete from public.schema_migrations where ten = '529_che_sdt_realtime';

commit;
