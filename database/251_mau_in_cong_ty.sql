-- 251: MẪU IN CHỨNG TỪ THEO CÔNG TY (QLCV1 PDFSettingsPage / companyInfo): cong_ty.mau_in jsonb — logo (ảnh nhúng data:image, ≤ ~300KB),
--   hotline, website, tài khoản ngân hàng, lời chào, bảo hành, tiêu đề từng loại (báo giá / đơn hàng / hoá đơn), nhãn hai ô ký.
--   Sửa qua PATCH /to-chuc/cong-ty/:id như các trường công ty khác (RLS cong_ty quyết ai sửa); kiểm hình dạng ở backend (zod).
--   chi_tiet_chung_tu trả thêm cong_ty.mau_in để tờ in dùng. Không đưa vào cây tổ chức (tải mọi trang) — đọc riêng khi cần.
begin;

alter table public.cong_ty add column mau_in jsonb not null default '{}'
  constraint cong_ty_mau_in_check check (jsonb_typeof(mau_in) = 'object' and pg_column_size(mau_in) <= 450000);
-- cong_ty cấp UPDATE theo từng cột: thêm cột mới vào danh sách (RLS cong_ty vẫn quyết ai sửa)
grant update (mau_in) on public.cong_ty to authenticated;

CREATE OR REPLACE FUNCTION public.chi_tiet_chung_tu(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c public.chung_tu; b public.ban_ghi;
begin
  select * into c from public.chung_tu where id = p_id;
  if not found then raise exception 'Không có chứng từ này'; end if;
  b := public.kiem_quyen_tien(c.ban_ghi_id, null);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'XEM', c.cong_ty_id, c.he_sinh_thai_id);
  return to_jsonb(c) || jsonb_build_object(
    'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban),
    'het_han', public.bao_gia_het_han(c.loai, c.trang_thai, c.han),
    'xoa_duoc', c.loai = 'bao_gia' and c.trang_thai = 'nhap' and public.co_quyen_ban_ghi(b.id, 'sua'),
    'goc', (select jsonb_build_object('id', g.id, 'loai', g.loai, 'ma', public.ma_chung_tu(g.loai, g.so, g.phien_ban)) from public.chung_tu g where g.id = c.goc_id),
    'tiep', (select jsonb_agg(jsonb_build_object('id', x.id, 'loai', x.loai, 'ma', public.ma_chung_tu(x.loai, x.so, x.phien_ban), 'trang_thai', x.trang_thai))
             from public.chung_tu x where x.goc_id = c.id),
    'nguoi_tao_ten', (select ho_ten from public.nhan_vien where id = c.nguoi_tao),
    'cong_ty', (select jsonb_build_object('ten', ct.ten, 'ma_so_thue', ct.ma_so_thue, 'dia_chi', ct.dia_chi, 'so_dien_thoai', ct.so_dien_thoai, 'email', ct.email, 'mau_in', ct.mau_in)
                from public.cong_ty ct where ct.id = c.cong_ty_id),
    'khach', (select jsonb_build_object('ten', d.ten, 'sdt', d.sdt, 'email', d.email, 'dia_chi', d.dia_chi, 'ma_so_thue', d.ma_so_thue, 'ten_cong_ty', d.ten_cong_ty) from public.doi_tac d where d.id = b.doi_tac_id),
    'the', jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
             'module', (select ma from public.module where id = b.module_id)),
    'dong', coalesce((select jsonb_agg(jsonb_build_object('ten', d.ten, 'mo_ta', d.mo_ta, 'don_vi', d.don_vi, 'so_luong', d.so_luong, 'don_gia', d.don_gia,
             'chiet_khau', d.chiet_khau, 'thue', d.thue, 'thanh_tien', d.thanh_tien, 'tien_thue', d.tien_thue, 'ma', h.ma, 'nhom', d.nhom, 'quy_cach', d.quy_cach, 'he_so', d.he_so, 'tang', d.tang, 'thanh_tien_khoa', d.thanh_tien_khoa) order by d.thu_tu)
             from public.chung_tu_dong d left join public.hang_hoa h on h.id = d.hang_hoa_id where d.chung_tu_id = p_id), '[]'),
    'thu', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'so_tien', k.so_tien, 'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'ghi_chu', k.ghi_chu)
             order by k.ngay, k.tao_luc) from public.khoan_thu k where k.chung_tu_id = p_id), '[]'),
    'da_thu', coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p_id), 0),
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(b.id, 'sua'), 'chot', public.co_quyen_ban_ghi(b.id, 'chot')));
end $function$;

commit;
