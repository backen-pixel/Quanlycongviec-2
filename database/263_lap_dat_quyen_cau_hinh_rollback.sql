-- Hoàn tác 263: bỏ hai vai trò Lắp đặt (chỉ khi chưa ai giữ), bỏ loại phát sinh "Sự cố" chưa dùng, tắt khối đã bật.
begin;

do $$ begin
  if exists (select 1 from public.thanh_vien where vai_tro in ('dieu_phoi_vc', 'doi_lap')) then
    raise exception 'Còn người giữ vai trò Điều phối VC – LĐ / Đội lắp đặt — đổi vai trò trước khi hoàn tác';
  end if;
end $$;
delete from public.vai_tro_quyen where vai_tro in ('dieu_phoi_vc', 'doi_lap');
delete from public.vai_tro where ma in ('dieu_phoi_vc', 'doi_lap');
delete from public.vai_tro_quyen_mau where vai_tro in ('dieu_phoi_vc', 'doi_lap');
delete from public.vai_tro_mau where ma in ('dieu_phoi_vc', 'doi_lap');

delete from public.module_phat_sinh_loai l using public.module m
where m.id = l.module_id and m.ma = 'ldvc' and l.ten = 'Sự cố' and not exists (select 1 from public.ban_ghi_phat_sinh p where p.loai_id = l.id);

update public.module set chuc_nang = chuc_nang - 'tep' - 'viec' - 'phat_sinh' - 'hanh_trinh' where ma = 'ldvc';
update public.module_mau set chuc_nang = chuc_nang - 'tep' - 'viec' - 'phat_sinh' - 'hanh_trinh' where ma = 'ldvc';

commit;
