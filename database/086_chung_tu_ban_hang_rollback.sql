-- HOÀN TÁC 086: bỏ chứng từ bán hàng, đợt thanh toán, khoản thu (MẤT dữ liệu báo giá / đơn / hoá đơn / thu tiền).
begin;

drop function public.ds_chung_tu(uuid, text, jsonb);
drop function public.chi_tiet_chung_tu(uuid);
drop function public.ds_chung_tu_ban_ghi(uuid);
drop function public.xoa_khoan_thu(uuid);
drop function public.ghi_khoan_thu(uuid, jsonb);
drop function public.luu_dot_tt(uuid, jsonb);
drop function public.doi_trang_thai_chung_tu(uuid, text);
drop function public.chuyen_chung_tu(uuid, date);
drop function public.tao_bao_gia(uuid, date, text);
drop function public.cap_nhat_tt_hoa_don(uuid);
drop function public.tao_chung_tu(public.ban_ghi, text, uuid, date, text);
drop function public.kiem_quyen_tien(uuid, text);
drop function public.ma_chung_tu(text, int, int);
drop table public.khoan_thu;
drop table public.ban_ghi_dot_tt;
drop table public.chung_tu_dong;
drop table public.chung_tu;
delete from public.schema_migrations where ten = '086_chung_tu_ban_hang';

commit;
