-- 261: ERP ĐỢT 1 — CẤU HÌNH + QUYỀN CHO MODULE SẢN XUẤT (docs/18 §5.1, 1.5).
--   · Trường "Phân loại" (chọn một, bắt buộc: Tủ bếp / Cửa / Cánh kính / Khác) cho module Sản xuất mọi HST + module mẫu (HST mới tự có).
--   · Bật khối Tệp, Việc, Phát sinh, Hành trình cho Sản xuất (module + mẫu). Không bật Chứng từ: xưởng không làm tiền.
--   · Hai vai trò mẫu (vai_tro_mau → mọi HST): Quản đốc xưởng (Sản xuất cả công ty, trừ xem tiền) và Thợ xưởng (thẻ mình tham gia:
--     xem / sửa / chuyển giai đoạn; không tạo, chốt, huỷ, xem tiền). Quyền ngoài module (nghỉ phép, chat, báo cáo ngày…) chép từ
--     vai trò Nhân viên; quyền module khác (CRM, Marketing, Lắp đặt) KHÔNG chép — xưởng không thấy khách / tiền của Kinh doanh.
--     Module dùng chung (Sự kiện, Không gian chung, Kế hoạch) giữ như Nhân viên.
--   Cần 260. Hoàn tác: 261_san_xuat_quyen_cau_hinh_rollback.sql.
begin;

insert into public.module_truong (module_id, he_sinh_thai_id, ten, kieu, lua_chon, bat_buoc, thu_tu)
select m.id, m.he_sinh_thai_id, 'Phân loại', 'chon_mot', '["Tủ bếp", "Cửa", "Cánh kính", "Khác"]', true,
       coalesce((select max(t.thu_tu) from public.module_truong t where t.module_id = m.id), 0) + 1
from public.module m
where m.ma = 'san_xuat' and not exists (select 1 from public.module_truong t where t.module_id = m.id and t.ten = 'Phân loại');
update public.module_mau set truong = coalesce(truong, '[]') || '[{"ten": "Phân loại", "kieu": "chon_mot", "lua_chon": ["Tủ bếp", "Cửa", "Cánh kính", "Khác"], "bat_buoc": true}]'
where ma = 'san_xuat' and not coalesce(truong, '[]') @> '[{"ten": "Phân loại"}]';
-- HST mới chép cả cờ bắt buộc của trường mẫu (trước đây bỏ qua)
CREATE OR REPLACE FUNCTION public.chep_module_mau(p_hst uuid)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  insert into public.module (he_sinh_thai_id, ma, ten, mo_ta, mau, co_san, thu_tu, chuc_nang)
    select p_hst, ma, ten, mo_ta, mau, true, thu_tu, chuc_nang from public.module_mau on conflict do nothing;
  insert into public.module_buoc (module_id, he_sinh_thai_id, ten, loai, thu_tu, nhom, chuyen_sang, cho_tra_ve, doanh_thu)
    select m.id, p_hst, b.ten, b.loai, b.thu_tu, b.nhom, b.chuyen_sang,
      coalesce(b.nhom in ('deal', 'khach'), false),
      case when b.nhom = 'deal' and b.loai = 'thuong' then 'du_kien' when b.nhom in ('deal', 'khach') and b.loai = 'thang' then 'da_ky' end
    from public.module_buoc_mau b join public.module m on m.he_sinh_thai_id = p_hst and m.ma = b.module_ma
    where not exists (select 1 from public.module_buoc x where x.module_id = m.id);
  insert into public.module_nguon (module_id, he_sinh_thai_id, ma, ten, thu_tu)
    select m.id, p_hst, n.ma, n.ten, n.thu_tu
    from public.module m cross join (values ('facebook', 'Facebook', 1), ('zalo', 'Zalo', 2), ('nhap_tay', 'Nhập tay', 3), ('khac', 'Khác', 4)) n(ma, ten, thu_tu)
    where m.he_sinh_thai_id = p_hst and m.ma in ('crm', 'marketing') on conflict do nothing;
  insert into public.module_truong (module_id, he_sinh_thai_id, ten, kieu, lua_chon, thu_tu, bat_buoc)
    select m.id, p_hst, f.x ->> 'ten', f.x ->> 'kieu', coalesce(f.x -> 'lua_chon', '[]'), f.i::int, coalesce((f.x ->> 'bat_buoc')::boolean, false)   -- 261
    from public.module_mau mm join public.module m on m.he_sinh_thai_id = p_hst and m.ma = mm.ma
    cross join lateral jsonb_array_elements(mm.truong) with ordinality f(x, i)
    where not exists (select 1 from public.module_truong t where t.module_id = m.id);
$function$;

update public.module set chuc_nang = coalesce(chuc_nang, '{}') || '{"tep": true, "viec": true, "phat_sinh": true, "hanh_trinh": true}' where ma = 'san_xuat';
update public.module_mau set chuc_nang = coalesce(chuc_nang, '{}') || '{"tep": true, "viec": true, "phat_sinh": true, "hanh_trinh": true}' where ma = 'san_xuat';

-- Vai trò mẫu
insert into public.vai_tro_mau (ma, ten, mo_ta, thu_tu) values
  ('quan_doc_xuong', 'Quản đốc xưởng', 'Điều hành Sản xuất cả công ty: tiếp nhận lệnh, giao việc, chuyển giai đoạn, chốt / huỷ. Không xem tiền, không thấy CRM.', 60),
  ('tho_xuong', 'Thợ xưởng', 'Làm việc trên thẻ Sản xuất mình tham gia: xem, đánh dấu việc, chuyển giai đoạn. Không tạo / chốt / huỷ, không xem tiền.', 61)
on conflict (ma) do nothing;
create temp table q261 (vai_tro text, quyen text, pham_vi text) on commit drop;
insert into q261
select v.ma, q.quyen, q.pham_vi from (values ('quan_doc_xuong'), ('tho_xuong')) v(ma)
cross join public.vai_tro_quyen_mau q
where q.vai_tro = 'nhan_vien'
  and q.quyen not in (select ma from public.quyen where module in ('crm', 'marketing', 'san_xuat', 'ldvc'));
insert into q261 values
  ('quan_doc_xuong', 'san_xuat.xem', 'cong_ty'), ('quan_doc_xuong', 'san_xuat.tao', 'cong_ty'), ('quan_doc_xuong', 'san_xuat.sua', 'cong_ty'),
  ('quan_doc_xuong', 'san_xuat.chuyen_buoc', 'cong_ty'), ('quan_doc_xuong', 'san_xuat.chot', 'cong_ty'), ('quan_doc_xuong', 'san_xuat.huy', 'cong_ty'),
  ('tho_xuong', 'san_xuat.xem', 'tham_gia'), ('tho_xuong', 'san_xuat.sua', 'tham_gia'), ('tho_xuong', 'san_xuat.chuyen_buoc', 'tham_gia');
insert into public.vai_tro_quyen_mau (vai_tro, quyen, pham_vi) select vai_tro, quyen, pham_vi from q261 on conflict do nothing;

-- HST đang có: thêm vai trò + quyền (HST mới tự chép từ mẫu — 004)
insert into public.vai_tro (he_sinh_thai_id, ma, ten, mo_ta, he_thong, thu_tu)
select h.id, m.ma, m.ten, m.mo_ta, true, m.thu_tu from public.he_sinh_thai h cross join public.vai_tro_mau m
where m.ma in ('quan_doc_xuong', 'tho_xuong') on conflict do nothing;
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
select h.id, q.vai_tro, q.quyen, q.pham_vi from public.he_sinh_thai h cross join q261 q on conflict do nothing;

commit;
