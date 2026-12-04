-- Hoàn tác 480: trả thân 244 của xoa_the (không chặn deal còn hoá đơn / khoản thu / thẻ con). Không đổi dữ liệu.
begin;

create or replace function public.xoa_the(p_the uuid, p_ly_do text, p_chan_sdt boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_ly text := trim(coalesce(p_ly_do, '')); v_sdt text; v_chan boolean := false;
begin
  select * into b from public.ban_ghi where id = p_the for update;
  -- thẻ đã xoá cũng rơi vào đây (pham_vi_ban_ghi coi là ngoài phạm vi)
  if b.id is null or not public.co_quyen_ban_ghi(p_the, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để xoá thẻ này' using errcode = '42501';
  end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do xoá thẻ'; end if;
  if coalesce(p_chan_sdt, false) then
    select public.chuan_sdt(x.sdt) into v_sdt from public.doi_tac x where x.id = b.doi_tac_id;
    if v_sdt is null or v_sdt !~ '^\+?[0-9]{8,15}$' or public.sdt9(v_sdt) is null then raise exception 'Khách của thẻ chưa có SĐT để chặn'; end if;
    -- như chan_sdt (072) nhưng người xoá thẻ không cần là quản trị HST; số đã chặn thì giữ ghi chú cũ
    insert into public.sdt_chan (he_sinh_thai_id, so9, sdt, ghi_chu, tao_boi)
    values (b.he_sinh_thai_id, public.sdt9(v_sdt), v_sdt, left('Xoá thẻ #' || b.so || ': ' || v_ly, 300), public.toi())
    on conflict (he_sinh_thai_id, so9) do nothing;
    v_chan := true;
  end if;
  perform set_config('app.ly_do', left('Xoá thẻ: ' || v_ly, 500), true);
  update public.ban_ghi set da_xoa_luc = now(), da_xoa_boi = public.toi(), ly_do_xoa = left(v_ly, 500), cap_nhat_luc = now() where id = p_the;
  -- tin sau của khách không đổ vào thẻ đã xoá (SĐT không bị chặn thì tạo lead mới như QLCV1)
  update public.kh_hoi_thoai set ban_ghi_id = null where ban_ghi_id = p_the;
  return jsonb_build_object('chan_sdt', v_chan);
end $$;

delete from public.schema_migrations where ten = '480_chan_xoa_deal_con_tien';

commit;
