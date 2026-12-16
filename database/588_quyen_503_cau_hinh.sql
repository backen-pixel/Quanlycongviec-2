-- 588 (T-454 K3 — Bước 1 — Móng — ADR-QLCV2-02 §5.1, K3; T-451 T3-01): bỏ vai gõ cứng 'quan_tri' trong pham_vi_hieu_luc (022:34).
--   Trước: "vai trò quan_tri bỏ qua quyền riêng" là so chuỗi trong SQL. Nay là DỮ LIỆU: cột vai_tro.toan_quyen (và vai_tro_mau.toan_quyen)
--   = vai trò luôn toàn quyền theo ma trận, quyền riêng (thêm / bớt) không áp. Dữ liệu mặc định: chỉ 'quan_tri' = true → hành vi y hệt.
--   Phần 503 + kiểm quyền /cau-hinh nằm ở backend (không cần SQL). Hàm vẫn DEFINER + search_path rỗng; EXECUTE giữ nguyên
--   (create or replace giữ grant: 022 đã thu public / anon / authenticated — hàm nội bộ). Không sửa 001–586.
begin;

alter table public.vai_tro_mau add column toan_quyen boolean not null default false;
alter table public.vai_tro add column toan_quyen boolean not null default false;
update public.vai_tro_mau set toan_quyen = true where ma = 'quan_tri';
-- giữ đúng hành vi cũ: mã cũ so chuỗi 'quan_tri' không xét he_thong (soát K3-2)
update public.vai_tro set toan_quyen = true where ma = 'quan_tri';

-- HST mới sao vai trò mẫu: mang theo cột mới (bản 008 + toan_quyen)
create or replace function public.chep_vai_tro_mau(p_hst uuid) returns void
language sql security definer set search_path = '' as $$
  insert into public.vai_tro (he_sinh_thai_id, ma, ten, mo_ta, he_thong, thu_tu, toan_quyen)
    select p_hst, ma, ten, mo_ta, true, thu_tu, toan_quyen from public.vai_tro_mau on conflict do nothing;
  insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
    select p_hst, vai_tro, quyen, pham_vi from public.vai_tro_quyen_mau on conflict do nothing;
$$;

-- Bản 022 với 1 thay đổi: so chuỗi 'quan_tri' → đọc vai_tro.toan_quyen
create or replace function public.pham_vi_hieu_luc(p_hst uuid, p_vai_tro text, p_nv uuid, p_cong_ty uuid, p_quyen text) returns text
language sql stable security definer set search_path = '' as $$
  select case when r.nhan_vien_id is not null and not coalesce(v.toan_quyen, false) then r.pham_vi else vq.pham_vi end
  from (select 1) x
  left join public.quyen_rieng r on r.nhan_vien_id = p_nv and r.cong_ty_id = p_cong_ty and r.quyen = p_quyen
  left join public.vai_tro v on v.he_sinh_thai_id = p_hst and v.ma = p_vai_tro
  left join public.vai_tro_quyen vq on vq.he_sinh_thai_id = p_hst and vq.vai_tro = p_vai_tro and vq.quyen = p_quyen
$$;

insert into public.schema_migrations (ten) values ('588_quyen_503_cau_hinh');
commit;
