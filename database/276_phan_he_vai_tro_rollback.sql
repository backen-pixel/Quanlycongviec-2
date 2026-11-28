-- Hoàn tác 276: bỏ phân hệ của vai trò (chỉ là cách xếp nhóm, không ảnh hưởng quyền).
begin;
drop function public.dat_phan_he_vai_tro(uuid, text, text);
drop trigger vai_tro_phan_he_mac_dinh on public.vai_tro;
drop function public.vai_tro_phan_he_mac_dinh();
alter table public.vai_tro drop column phan_he;
alter table public.vai_tro_mau drop column phan_he;
commit;
