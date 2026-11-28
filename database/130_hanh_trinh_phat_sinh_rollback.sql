-- HOÀN TÁC 130: bỏ hành trình, tạo thẻ Sản xuất, loại phát sinh, phát sinh. Hoá đơn đã sinh từ phát sinh có phí GIỮ LẠI (là chứng từ 086);
-- thẻ Sản xuất đã tạo và liên kết của chúng cũng giữ lại.
begin;

drop function public.ds_phat_sinh_ban_ghi(uuid);
drop function public.xoa_phat_sinh(uuid);
drop function public.ghi_phat_sinh(uuid, jsonb);
drop table public.ban_ghi_phat_sinh;
drop function public.luu_module_phat_sinh_loai(uuid, jsonb);
drop table public.module_phat_sinh_loai;
drop function public.tao_the_san_xuat(uuid);
drop function public.hanh_trinh_ban_ghi(uuid);
drop function public.the_sx_cua_deal(uuid);
drop function public.tom_tat_the(uuid);

update public.module set chuc_nang = chuc_nang - 'hanh_trinh' - 'phat_sinh' where ma = 'crm';
update public.module_mau set chuc_nang = chuc_nang - 'hanh_trinh' - 'phat_sinh' where ma = 'crm';

delete from public.schema_migrations where ten = '130_hanh_trinh_phat_sinh';

commit;
