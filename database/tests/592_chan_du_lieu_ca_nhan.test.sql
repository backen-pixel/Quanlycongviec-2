-- Kiểm 592 (Bước 1 Móng, K10): bộ chặn dữ liệu cá nhân ở ô tự do + danh mục cột cá nhân + che trong nhật ký. ROLLBACK.
-- Đỏ khi chưa có 592 (hàm / bảng chưa tồn tại); xanh khi có.
begin;

-- ═════ A. Nhận dạng ═════
do $$
declare r record;
begin
  -- phải bắt được
  for r in select * from (values
    ('gọi 0912345678 nhé', 'sdt'), ('0912 345 678', 'sdt'), ('0912.345.678', 'sdt'), ('0912-345-678', 'sdt'),
    ('+84912345678', 'sdt'), ('+84 912 345 678', 'sdt'), ('84912345678', 'sdt'), ('(091) 234 5678', 'sdt'),
    ('SĐT:0912345678.', 'sdt'), ('a@b.vn', 'email'), ('lien he: Nguyen.Van+x@cong-ty.com.vn nhe', 'email'),
    ('CCCD 012345678901', 'cccd'), ('012 345 678 901', 'cccd'), ('so 079203012345', 'cccd')
  ) t(chu, loai) loop
    assert r.loai = any (public.chua_du_lieu_ca_nhan(r.chu)), 'phải bắt ' || r.loai || ': ' || r.chu;
  end loop;
  -- không được bắt nhầm
  for r in select * from (values
    ('Nghỉ 2 ngày, về quê'), ('Huỷ vì khách đổi ý'), ('2026-11-20 10:30'), ('20/11/2026'), ('Đơn hàng 20261120'),
    ('Tổng 1.234.567.890 đồng'), ('12345678'), ('Quý 4/2026 - Kế hoạch 2027'), (''), ('Phòng KD 01')
  ) t(chu) loop
    assert cardinality(public.chua_du_lieu_ca_nhan(r.chu)) = 0, 'bắt nhầm: ' || r.chu;
  end loop;
  assert public.chua_du_lieu_ca_nhan(null) = '{}', 'null → rỗng';
  assert public.chua_du_lieu_ca_nhan('0912345678 và a@b.vn') @> array['sdt', 'email'], 'bắt cả hai';
end $$;

-- ═════ B. Dữ liệu mẫu ═════
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000064a01', 'h-364', 'H64');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000064a01', '30000000-0000-0000-0000-000000064a01', 'A64', 'Công ty A64', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, ho_ten, email, so_dien_thoai, ngay_vao) values
  ('20000000-0000-0000-0000-000000064a01', '30000000-0000-0000-0000-000000064a01', 'Nhân viên 64', 'nv64@t.local', '0901112223', '2020-01-01');

-- chạy p_sql, mong bị chặn (P0001) với câu "Không ghi dữ liệu cá nhân"
create function pg_temp.chan(p_sql text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when raise_exception then
  if sqlerrm not like 'Không ghi dữ liệu cá nhân%' then raise exception 'chặn sai chỗ: %', sqlerrm; end if;
  if sqlerrm ~ '[0-9]{6}|@' then raise exception 'thông báo lặp lại giá trị: %', sqlerrm; end if;
  return true;
end $$;

-- ═════ C. Ô tự do bị chặn (INSERT) ═════
do $$
begin
  assert pg_temp.chan($q$insert into public.phong_ban (cong_ty_id, ten) values ('10000000-0000-0000-0000-000000064a01', 'Bán hàng 0912345678')$q$), 'phong_ban.ten';
  assert pg_temp.chan($q$insert into public.chuc_danh (cong_ty_id, ten) values ('10000000-0000-0000-0000-000000064a01', 'a.b@c.vn')$q$), 'chuc_danh.ten';
  assert pg_temp.chan($q$insert into public.vai_tro (ma, ten) values ('vt64x', 'Vai +84 912 345 678')$q$), 'vai_tro.ten';
  assert pg_temp.chan($q$insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, ly_do) values (null, 'x', '1', 'UPDATE', 'khách 0912.345.678 đòi')$q$), 'nhat_ky.ly_do SĐT';
  assert pg_temp.chan($q$insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, ly_do) values (null, 'x', '1', 'UPDATE', 'CCCD 012345678901')$q$), 'nhat_ky.ly_do CCCD';
  assert pg_temp.chan($q$insert into public.don_nghi (nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, so_ngay, ly_do)
    values ('20000000-0000-0000-0000-000000064a01', '10000000-0000-0000-0000-000000064a01', 'viec_rieng', '2030-01-02', '2030-01-02', 1, 'gọi 0912345678')$q$), 'don_nghi.ly_do';
end $$;

-- ═════ D. Ô được phép / chữ thường vẫn ghi được ═════
insert into public.phong_ban (id, cong_ty_id, ten) values ('50000000-0000-0000-0000-000000064a01', '10000000-0000-0000-0000-000000064a01', 'Bán hàng 01');
insert into public.don_nghi (nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, so_ngay, ly_do)
  values ('20000000-0000-0000-0000-000000064a01', '10000000-0000-0000-0000-000000064a01', 'viec_rieng', '2030-01-02', '2030-01-02', 1, 'Việc gia đình ngày 02/01/2030');
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, email, ghi_chu)
  values ('60000000-0000-0000-0000-000000064a01', '30000000-0000-0000-0000-000000064a01', '10000000-0000-0000-0000-000000064a01',
          'Khách 64', '0912345678', 'k64@t.local', 'Gọi lại số 0912 345 678 sau 5h');   -- ghi chú khách: được phép chứa SĐT khách

-- ═════ E. UPDATE: chặn khi ĐỔI sang giá trị có PII; sửa ô khác / giữ nguyên không bị chặn ═════
do $$
begin
  assert pg_temp.chan($q$update public.phong_ban set ten = 'Gọi 0912345678' where id = '50000000-0000-0000-0000-000000064a01'$q$), 'update ten';
  -- dòng cũ có sẵn PII (chèn lách bằng tắt trigger) vẫn sửa cột khác được
  alter table public.phong_ban disable trigger chan_ca_nhan;
  update public.phong_ban set ten = 'Cũ 0912345678' where id = '50000000-0000-0000-0000-000000064a01';
  alter table public.phong_ban enable trigger chan_ca_nhan;
  update public.phong_ban set dang_hoat_dong = false where id = '50000000-0000-0000-0000-000000064a01';
  assert not (select dang_hoat_dong from public.phong_ban where id = '50000000-0000-0000-0000-000000064a01'), 'sửa cột khác của dòng cũ không bị chặn';
  update public.phong_ban set ten = 'Sạch' where id = '50000000-0000-0000-0000-000000064a01';
end $$;

-- ═════ F. Nhật ký che cột trong danh mục ═════
do $$
declare v jsonb; v_cu jsonb;
begin
  update public.nhan_vien set so_dien_thoai = '0988777666', email = 'moi64@t.local', ho_ten = 'Nhân viên 64B'
    where id = '20000000-0000-0000-0000-000000064a01';
  select sau, truoc into v, v_cu from public.nhat_ky where bang = 'nhan_vien' and hanh_dong = 'UPDATE'
    and ban_ghi_id = '20000000-0000-0000-0000-000000064a01' order by id desc limit 1;
  assert v ->> 'so_dien_thoai' = '[đã che]' and v ->> 'email' = '[đã che]', 'sau: SĐT / email phải bị che: ' || v::text;
  assert v_cu ->> 'so_dien_thoai' = '[đã che]' and v_cu ->> 'email' = '[đã che]', 'truoc: SĐT / email phải bị che';
  assert v ->> 'ho_ten' = 'Nhân viên 64B', 'họ tên (che_trong_nhat_ky = false) giữ nguyên trong nhật ký';
  assert not (v::text ~ '0988777666|moi64'), 'không còn giá trị thật trong sau';
  assert not (v_cu::text ~ '0901112223|nv64@'), 'không còn giá trị thật trong truoc';
  -- 579: 5 khoá cá nhân vẫn tách khỏi nhat_ky
  update public.nhan_vien set email_ca_nhan = 'rieng64@t.local' where id = '20000000-0000-0000-0000-000000064a01';
  select sau into v from public.nhat_ky where bang = 'nhan_vien' and hanh_dong = 'UPDATE'
    and ban_ghi_id = '20000000-0000-0000-0000-000000064a01' order by id desc limit 1;
  assert not (v ? 'email_ca_nhan') and v ->> 'cot_doi_ca_nhan' is not null, '579 giữ nguyên: email_ca_nhan tách ra, chỉ còn tên cột';
  assert (select sau ->> 'email_ca_nhan' from public.nhat_ky_ca_nhan order by id desc limit 1) = 'rieng64@t.local', '579: bảng hẹp giữ giá trị';
  -- bảng không có trong danh mục (phong_ban) không bị che
  select sau into v from public.nhat_ky where bang = 'phong_ban' and ban_ghi_id = '50000000-0000-0000-0000-000000064a01' order by id desc limit 1;
  assert v ->> 'ten' = 'Sạch', 'bảng ngoài danh mục giữ nguyên';
end $$;

-- ═════ F2. Cột bị che mà ĐỔI thì nhật ký ghi tên cột đã đổi (K10-1, sau soát vòng 1) ═════
do $$
declare v jsonb;
begin
  -- nhan_vien: SĐT + email đổi (ở F) → cot_doi_ca_nhan có đúng hai cột đó, không lộ giá trị
  select sau into v from public.nhat_ky where bang = 'nhan_vien' and hanh_dong = 'UPDATE' and ban_ghi_id = '20000000-0000-0000-0000-000000064a01'
    and sau ? 'cot_doi_ca_nhan' and sau -> 'cot_doi_ca_nhan' ? 'so_dien_thoai' order by id desc limit 1;
  assert v is not null and (v -> 'cot_doi_ca_nhan') @> '["so_dien_thoai", "email"]'::jsonb, 'thiếu cot_doi_ca_nhan cho SĐT / email: ' || coalesce(v::text, 'null');
  assert not (v ->> 'ho_ten' = '[đã che]') and not (v -> 'cot_doi_ca_nhan' ? 'ho_ten'), 'họ tên (không che) không vào cot_doi_ca_nhan';
  -- cột 579 và cột che cùng đổi → gộp một mảng
  update public.nhan_vien set email_ca_nhan = 'rieng64b@t.local', so_dien_thoai = '0977000111' where id = '20000000-0000-0000-0000-000000064a01';
  select sau into v from public.nhat_ky where bang = 'nhan_vien' and hanh_dong = 'UPDATE' and ban_ghi_id = '20000000-0000-0000-0000-000000064a01' order by id desc limit 1;
  assert (v -> 'cot_doi_ca_nhan') @> '["email_ca_nhan", "so_dien_thoai"]'::jsonb and jsonb_array_length(v -> 'cot_doi_ca_nhan') = 2, '579 + 592 gộp một mảng: ' || v::text;
  assert not (v::text ~ '0977000111|rieng64b'), 'cot_doi_ca_nhan không lộ giá trị';
  -- chỉ đổi cột không che → không có khoá
  update public.nhan_vien set ho_ten = 'Nhân viên 64C' where id = '20000000-0000-0000-0000-000000064a01';
  select sau into v from public.nhat_ky where bang = 'nhan_vien' and hanh_dong = 'UPDATE' and ban_ghi_id = '20000000-0000-0000-0000-000000064a01' order by id desc limit 1;
  assert not (v ? 'cot_doi_ca_nhan'), 'đổi cột không che mà vẫn có cot_doi_ca_nhan';
  -- doi_tac có hàm nhật ký riêng (nhat_ky_doi_tac, cột đổi nằm ở khoá cot_doi) — không đi qua ghi_nhat_ky nên không thuộc bước này
end $$;

-- ═════ F3. Bộ chặn ô tự do: de_nghi_khoa_tai_khoan.ly_do (K10-2) + trigger nhat_ky có WHEN (K10-3) ═════
do $$
declare r record;
begin
  assert exists (select 1 from pg_trigger where tgrelid = 'public.de_nghi_khoa_tai_khoan'::regclass and tgname = 'chan_ca_nhan'), 'de_nghi_khoa_tai_khoan.ly_do chưa có bộ chặn';
  assert pg_temp.chan($q$insert into public.de_nghi_khoa_tai_khoan (he_sinh_thai_id, nhan_vien_id, khoa, ly_do, nguoi_de_nghi)
    values ('30000000-0000-0000-0000-000000064a01', '20000000-0000-0000-0000-000000064a01', true, 'khách 0912345678 báo mất máy', '20000000-0000-0000-0000-000000064a01')$q$), 'de_nghi_khoa_tai_khoan.ly_do SĐT';
  insert into public.de_nghi_khoa_tai_khoan (he_sinh_thai_id, nhan_vien_id, khoa, ly_do, nguoi_de_nghi)
    values ('30000000-0000-0000-0000-000000064a01', '20000000-0000-0000-0000-000000064a01', true, 'mất máy, nghi bị chiếm', '20000000-0000-0000-0000-000000064a01');
  -- K10-3: ba bảng có cột ly_do chỉ chạy trigger khi ly_do khác null
  for r in select c.relname, pg_get_triggerdef(t.oid) d from pg_trigger t join pg_class c on c.oid = t.tgrelid
           where t.tgname = 'chan_ca_nhan' and c.relname in ('nhat_ky', 'don_nghi', 'luong_cho_duyet', 'de_nghi_khoa_tai_khoan') loop
    assert r.d ilike '%when%ly_do%is not null%', 'trigger chan_ca_nhan của ' || r.relname || ' thiếu WHEN (ly_do is not null): ' || r.d;
  end loop;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, ly_do) values (null, 'x', '1', 'UPDATE', null);   -- ly_do null vẫn ghi được
end $$;

-- ═════ G. Danh mục hợp lệ + quyền ═════
do $$
declare r record;
begin
  for r in select d.* from public.danh_muc_cot_ca_nhan d
           where not exists (select 1 from information_schema.columns c where c.table_schema = 'public' and c.table_name = d.bang and c.column_name = d.cot) loop
    raise exception 'danh mục khai cột không có thật: %.%', r.bang, r.cot;
  end loop;
  assert (select count(*) from public.danh_muc_cot_ca_nhan) >= 20, 'danh mục đủ cột (nhan_vien, rieng_tu, phụ thuộc, khách)';
  assert not has_table_privilege('authenticated', 'public.danh_muc_cot_ca_nhan', 'select')
     and not has_table_privilege('anon', 'public.danh_muc_cot_ca_nhan', 'select'), 'client không đọc danh mục';
  assert not has_function_privilege('authenticated', 'public.che_cot_ca_nhan(text, jsonb)', 'execute')
     and not has_function_privilege('authenticated', 'public.chan_du_lieu_ca_nhan_o_tu_do()', 'execute')
     and not has_function_privilege('anon', 'public.chua_du_lieu_ca_nhan(text)', 'execute'), 'client không gọi hàm nội bộ';
  assert has_function_privilege('service_role', 'public.che_cot_ca_nhan(text, jsonb)', 'execute'), 'service_role giữ quyền';
end $$;

rollback;
