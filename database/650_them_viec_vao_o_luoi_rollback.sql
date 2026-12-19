-- Hoàn tác 650. Việc đã thêm vào ô giữ nguyên; việc luồng 'lam' đổi luồng về null (lưới xếp theo luật cũ) để gỡ được ràng buộc.
begin;

-- thân 649
create or replace function public.viec_mau_du_an_theo_the() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_table_name = 'ban_ghi_lien_ket' then perform public.chay_viec_mau_du_an(public.the_deal_goc(new.nguon_id));
  else perform public.chay_viec_mau_du_an(public.the_deal_goc(new.id)); end if;
  return null;
end $$;

drop function public.kich_hoat_viec_o(uuid);
drop function public.them_viec_o(uuid, text, text, jsonb);
update public.ban_ghi_viec set luong = null where luong = 'lam';
alter table public.ban_ghi_viec drop constraint ban_ghi_viec_luong_check;
alter table public.ban_ghi_viec add constraint ban_ghi_viec_luong_check check (luong in ('hua', 'tien'));

delete from public.schema_migrations where ten = '650_them_viec_vao_o_luoi';
commit;
