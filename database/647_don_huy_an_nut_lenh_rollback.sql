-- Hoàn tác 647: don_cua_the về thân 645 (không có 'da_huy'; giao diện lại hiện nút trên thẻ đơn đã huỷ, bấm vẫn bị chặn).
begin;

create or replace function public.don_cua_the(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare o public.don_dat_xuong; y public.ban_ghi;
begin
  if not public.co_quyen_ban_ghi(p_the, 'ban_giao') then return null; end if;
  select * into o from public.don_dat_xuong where deal_ban_id = p_the;
  if o.id is null then return null; end if;
  select * into y from public.ban_ghi where id = o.deal_mua_id;
  return jsonb_build_object('cong_ty_dat', (select ten from public.cong_ty where id = y.cong_ty_id), 'ngay_lap', y.ngay_lap,
    'co_lenh', public.the_sx_cua_deal(p_the) is not null);
end $$;

delete from public.schema_migrations where ten = '647_don_huy_an_nut_lenh';
commit;
