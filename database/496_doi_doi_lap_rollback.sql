-- Hoàn tác 496: đổi đội không gỡ đội cũ nữa, bỏ số đơn của đội khi hẹn ngày lắp, bỏ giờ lắp do điều phối đặt (giờ đã đặt trên thẻ giữ nguyên).
begin;

drop trigger if exists doi_doi_lap on public.ban_ghi;
drop function if exists public.dat_gio_lap_the(uuid, time);
drop function if exists public.doi_lap_ngay(uuid, date);
drop function if exists public.doi_doi_lap();
drop function if exists public.lich_the_lap(public.ban_ghi);
drop function if exists public.ld_cua_deal(uuid);

delete from public.schema_migrations where ten = '496_doi_doi_lap';

commit;
