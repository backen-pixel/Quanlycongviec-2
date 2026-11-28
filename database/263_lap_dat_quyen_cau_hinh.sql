-- 263: ERP ĐỢT 2 — CẤU HÌNH + QUYỀN CHO MODULE LẮP ĐẶT – VẬN CHUYỂN (docs/18 §5.1, 2.4).
--   · Bật khối Tệp, Việc, Phát sinh, Hành trình cho Lắp đặt (module + mẫu). Giá trị thẻ Lắp đặt = phí vận chuyển – lắp đặt (tiền nhạy cảm).
--   · Loại phát sinh "Sự cố" (không phí) cho module Lắp đặt mọi HST (chưa có loại nào).
--   · Hai vai trò mẫu (→ mọi HST): Điều phối VC – LĐ (Lắp đặt cả công ty, gồm xem / nhập phí và chốt, ghi đè cổng giao hàng) và
--     Đội lắp đặt (thẻ mình tham gia: xem / sửa / chuyển giai đoạn; không chốt, không xem phí). Quyền ngoài module chép từ Nhân viên;
--     không chép quyền CRM / Marketing / Sản xuất / Lắp đặt.
--   Cần 262. Hoàn tác: 263_lap_dat_quyen_cau_hinh_rollback.sql.
begin;

update public.module set chuc_nang = coalesce(chuc_nang, '{}') || '{"tep": true, "viec": true, "phat_sinh": true, "hanh_trinh": true}' where ma = 'ldvc';
update public.module_mau set chuc_nang = coalesce(chuc_nang, '{}') || '{"tep": true, "viec": true, "phat_sinh": true, "hanh_trinh": true}' where ma = 'ldvc';

insert into public.module_phat_sinh_loai (module_id, he_sinh_thai_id, ten, co_phi, thu_tu, dang_dung)
select m.id, m.he_sinh_thai_id, 'Sự cố', false, 1, true from public.module m
where m.ma = 'ldvc' and not exists (select 1 from public.module_phat_sinh_loai l where l.module_id = m.id);

insert into public.vai_tro_mau (ma, ten, mo_ta, thu_tu) values
  ('dieu_phoi_vc', 'Điều phối VC – LĐ', 'Điều phối Lắp đặt – Vận chuyển cả công ty: tiếp nhận, lên lịch giao, nhập phí, chốt nghiệm thu, ghi đè cổng giao hàng. Không thấy CRM.', 62),
  ('doi_lap', 'Đội lắp đặt', 'Làm việc trên thẻ Lắp đặt mình tham gia: xem, đánh dấu việc, chuyển giai đoạn. Không chốt, không xem phí.', 63)
on conflict (ma) do nothing;
create temp table q263 (vai_tro text, quyen text, pham_vi text) on commit drop;
insert into q263
select v.ma, q.quyen, q.pham_vi from (values ('dieu_phoi_vc'), ('doi_lap')) v(ma)
cross join public.vai_tro_quyen_mau q
where q.vai_tro = 'nhan_vien'
  and q.quyen not in (select ma from public.quyen where module in ('crm', 'marketing', 'san_xuat', 'ldvc'));
insert into q263
select 'dieu_phoi_vc', ma, 'cong_ty' from public.quyen where module = 'ldvc' and ma like 'ldvc.%'
union all
select 'doi_lap', x, 'tham_gia' from unnest(array['ldvc.xem', 'ldvc.sua', 'ldvc.chuyen_buoc']) x;
insert into public.vai_tro_quyen_mau (vai_tro, quyen, pham_vi) select vai_tro, quyen, pham_vi from q263 on conflict do nothing;

insert into public.vai_tro (he_sinh_thai_id, ma, ten, mo_ta, he_thong, thu_tu)
select h.id, m.ma, m.ten, m.mo_ta, true, m.thu_tu from public.he_sinh_thai h cross join public.vai_tro_mau m
where m.ma in ('dieu_phoi_vc', 'doi_lap') on conflict do nothing;
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
select h.id, q.vai_tro, q.quyen, q.pham_vi from public.he_sinh_thai h cross join q263 q on conflict do nothing;

commit;
