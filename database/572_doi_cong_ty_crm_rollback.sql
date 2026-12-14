-- Hoàn tác 572: bỏ đổi công ty CRM tự phục vụ và khôi phục. Thẻ đã đổi ở nguyên công ty mới; chứng từ đã huỷ giữ trạng thái huỷ;
--   dòng Theo dõi chéo của người đổi giữ nguyên (quản trị bỏ tay nếu cần). Lịch sử đổi (ban_ghi_chuyen_ct) mất — nhật ký vẫn còn dòng ban_ghi_chuyen_cong_ty.
begin;

drop function public.doi_cong_ty_crm_gan_nhat(uuid);
drop function public.khoi_phuc_doi_cong_ty_crm(uuid, text);
drop function public.doi_cong_ty_crm(uuid, uuid, uuid, text);
drop function public.cong_ty_nhan_crm(uuid);
drop function public.da_thu_cua_the(uuid);
drop function public.duoc_doi_cong_ty_crm(uuid);
drop function public.buoc_o_pipeline(uuid, uuid);
drop table public.ban_ghi_chuyen_ct;

delete from public.schema_migrations where ten = '572_doi_cong_ty_crm';
commit;
