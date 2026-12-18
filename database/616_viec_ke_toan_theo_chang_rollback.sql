-- Lui 616: bỏ trigger + hàm sinh việc kế toán; việc đã sinh giữ lại như việc thường (bỏ cột đánh dấu). luoi_truc_du_an: áp lại thân 614.
drop trigger if exists viec_ke_toan_theo_chang on public.ban_ghi;
drop function if exists public.viec_ke_toan_theo_chang();
drop function if exists public.tao_viec_ke_toan(uuid, text);
drop function if exists public.chang_truc_cua_cot(uuid);
drop index if exists public.ban_ghi_viec_he_thong_uq;
alter table public.ban_ghi_viec drop column if exists viec_he_thong;
