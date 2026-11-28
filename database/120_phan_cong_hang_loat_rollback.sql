-- HOÀN TÁC 120: bỏ thao tác hàng loạt + người mặc định theo giai đoạn (mất cấu hình người mặc định).
begin;

drop trigger giao_nguoi_mac_dinh on public.ban_ghi;
drop function public.giao_nguoi_mac_dinh();
drop function public.luu_nguoi_mac_dinh(uuid, uuid, jsonb);
drop table public.module_buoc_nguoi;
drop function public.thao_tac_hang_loat(uuid[], text, jsonb);

delete from public.schema_migrations where ten = '120_phan_cong_hang_loat';
commit;
