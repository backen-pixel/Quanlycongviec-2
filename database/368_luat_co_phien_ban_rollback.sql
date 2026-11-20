-- Lui 368 (T-454 K8 — bảng luật có phiên bản). Không phải migration (runner bỏ qua *_rollback.sql). Chạy tay khi cần lui.
-- Bỏ: 9 cửa + hàm nội bộ của luật, 4 bảng luật (MẤT sổ luật đã ghi trong các bảng đó), trigger khuôn trên yeu_cau_ghi,
-- 3 hàm trigger dùng chung, ngay_vn().
-- Trả: yeu_cau_ghi.cong_ty_id NOT NULL (xoá trước các dòng yêu cầu cấp HST — chỉ là sổ chống trùng, không phải dữ liệu nghiệp vụ).
-- GIỮ: dòng nhat_ky đã ghi (sổ chỉ ghi thêm). Không đụng 367.
begin;

drop function public.luat_thieu_doc(uuid, date, int, text, uuid);
drop function public.luat_ban_doc(uuid, uuid, text, int, int);
drop function public.luat_khoa_doc(uuid, uuid, text, text, date, int, text);
drop function public.luat_kha_nang();
drop function public.luat_hieu_luc(text, uuid, date);
drop function public.luat_phat_hanh(uuid, uuid, int, jsonb);
drop function public.luat_rut_de_nghi(uuid, uuid, int);
drop function public.luat_de_nghi(uuid, uuid, int);
drop function public.luat_nhap(uuid, uuid, uuid, text, jsonb, date, uuid, int);
drop function public.luat_bat_buoc(text, uuid, date);
drop function public.luat_doc(text, uuid, date);
drop function public.luat_quyen_cua_toi(uuid, uuid);
drop function public.luat_co_uy_quyen(uuid, uuid, uuid, text);
drop function public.luat_la_nhay(text);

drop table public.luat_ghi_chu;
drop table public.luat_uy_quyen;
drop table public.luat_phien_ban;
drop table public.luat_khoa;
drop function public.luat_pb_bao_ve();
drop function public.luat_gia_tri_hop_le(text, jsonb, numeric, numeric);
drop function public.luat_tu_hop_hop_le(jsonb);

drop trigger bat_bien on public.yeu_cau_ghi;
drop trigger ghi_mot_lan on public.yeu_cau_ghi;
delete from public.yeu_cau_ghi where cong_ty_id is null;
alter table public.yeu_cau_ghi alter column cong_ty_id set not null;

drop function public.chan_doi_bat_bien();
drop function public.chan_doi_ghi_mot_lan();
drop function public.chan_chi_ghi_them();
drop function public.ngay_vn();

delete from public.schema_migrations where ten = '368_luat_co_phien_ban';
commit;
