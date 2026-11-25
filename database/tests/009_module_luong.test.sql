-- Kiểm 009: module mẫu theo HST, module tự tạo, luồng nháp / kiểm tra / phát hành, cách ly HST. Chạy rồi ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000009a1', 'qt9@t.local'),
  ('00000000-0000-0000-0000-0000000009a2', 'nv9@t.local'),
  ('00000000-0000-0000-0000-0000000009a3', 'qt9b@t.local');
insert into public.he_sinh_thai (id, ma, ten) values
  ('30000000-0000-0000-0000-0000000009a1', 'h-009', 'H9'),
  ('30000000-0000-0000-0000-0000000009a2', 'h-009b', 'H9B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-0000000009a1', '30000000-0000-0000-0000-0000000009a1', 'A9', 'A9'),
  ('10000000-0000-0000-0000-0000000009a2', '30000000-0000-0000-0000-0000000009a2', 'B9', 'B9');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten) values
  ('20000000-0000-0000-0000-0000000009a1', '30000000-0000-0000-0000-0000000009a1', '00000000-0000-0000-0000-0000000009a1', 'QT9'),
  ('20000000-0000-0000-0000-0000000009a2', '30000000-0000-0000-0000-0000000009a1', '00000000-0000-0000-0000-0000000009a2', 'NV9'),
  ('20000000-0000-0000-0000-0000000009a3', '30000000-0000-0000-0000-0000000009a2', '00000000-0000-0000-0000-0000000009a3', 'QT9B');
insert into public.quan_tri_he_sinh_thai values
  ('30000000-0000-0000-0000-0000000009a1', '20000000-0000-0000-0000-0000000009a1'),
  ('30000000-0000-0000-0000-0000000009a2', '20000000-0000-0000-0000-0000000009a3');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro) values
  ('20000000-0000-0000-0000-0000000009a2', '10000000-0000-0000-0000-0000000009a1', 'nhan_vien');

create temp table g (k text primary key, v text);
grant all on g to authenticated;
do $$ begin
  assert (select count(*) from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-0000000009a1' and co_san) = 7,
    'HST mới có sẵn Marketing (029), CRM, Sản xuất, LĐVC, Không gian chung, Sự kiện, Kế hoạch (170)';
  assert (select count(*) from public.module_buoc b join public.module m on m.id = b.module_id
          where m.he_sinh_thai_id = '30000000-0000-0000-0000-0000000009a1' and m.ma = 'crm') = 9, 'CRM có 9 giai đoạn mẫu (3 pipeline, 056)';
  insert into g select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-0000000009a1' and ma = 'crm';
  insert into g select 'sx', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-0000000009a1' and ma = 'san_xuat';
  insert into g select 'sx_b', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-0000000009a2' and ma = 'san_xuat';
  insert into g select 'thang', b.id from public.module_buoc b where b.module_id = (select v::uuid from g where k = 'crm') and b.ten = 'Chốt hợp đồng';
end $$;

-- ── Quản trị HST: module tự tạo, sửa giai đoạn ──
select pg_temp.la('00000000-0000-0000-0000-0000000009a1');
do $$ declare v_m uuid; v_b uuid; begin
  v_m := public.luu_module('30000000-0000-0000-0000-0000000009a1', null, 'Bảo hành', 'Ca bảo hành', 'tim',
    '[{"ten": "Nhận yêu cầu", "loai": "bat_dau"}, {"ten": "Xử lý", "loai": "thuong"}, {"ten": "Đóng ca", "loai": "thang"}]');
  assert (select co_san from public.module where id = v_m) = false, 'module tự tạo';
  select id into v_b from public.module_buoc where module_id = v_m and ten = 'Xử lý';
  -- bỏ "Xử lý", đổi tên "Đóng ca"
  perform public.luu_module('30000000-0000-0000-0000-0000000009a1', v_m, 'Bảo hành', null, 'tim', jsonb_build_array(
    jsonb_build_object('id', (select id from public.module_buoc where module_id = v_m and ten = 'Nhận yêu cầu'), 'ten', 'Nhận yêu cầu', 'loai', 'bat_dau'),
    jsonb_build_object('id', (select id from public.module_buoc where module_id = v_m and ten = 'Đóng ca'), 'ten', 'Hoàn tất', 'loai', 'thang')));
  assert (select dang_hoat_dong from public.module_buoc where id = v_b) = false, 'giai đoạn bỏ đi bị ngừng, không xoá';
  assert exists (select 1 from public.module_buoc where module_id = v_m and ten = 'Hoàn tất' and thu_tu = 2), 'sửa tên + thứ tự';
  begin
    perform public.luu_module('30000000-0000-0000-0000-0000000009a1', null, 'X', null, null, '[{"ten": "A", "loai": "thuong"}]');
    raise exception 'LỖI: module không có giai đoạn bắt đầu';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin
    perform public.luu_module('30000000-0000-0000-0000-0000000009a1', (select v::uuid from g where k = 'sx'), 'SX', null, null,
      jsonb_build_array(jsonb_build_object('id', (select v from g where k = 'thang'), 'ten', 'Cướp', 'loai', 'bat_dau')));
    raise exception 'LỖI: sửa được giai đoạn của module khác';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
reset role;

-- ── Luồng: nháp, kiểm tra, phát hành ──
select pg_temp.la('00000000-0000-0000-0000-0000000009a1');
do $$ declare v_l uuid; v_dt jsonb; v_so int; begin
  v_l := public.luu_luong('30000000-0000-0000-0000-0000000009a1', null, 'Đơn tủ bếp', null, null);
  assert exists (select 1 from public.kiem_tra_luong('30000000-0000-0000-0000-0000000009a1', '{"nut": [], "canh": []}')
                 where loi like '%ít nhất một module%'), 'đồ thị rỗng bị báo';
  -- CRM --(Chốt hợp đồng)--> Duyệt (chưa chọn vai) --(đồng ý)--> SX ; thêm 1 ghi chú
  v_dt := jsonb_build_object(
    'nut', jsonb_build_array(
      jsonb_build_object('id', 'n1', 'loai', 'module', 'x', 0, 'y', 0, 'module_id', (select v from g where k = 'crm')),
      jsonb_build_object('id', 'n2', 'loai', 'duyet', 'x', 300, 'y', 0, 'cau_hinh', '{}'::jsonb),
      jsonb_build_object('id', 'n3', 'loai', 'module', 'x', 600, 'y', 0, 'module_id', (select v from g where k = 'sx')),
      jsonb_build_object('id', 'n4', 'loai', 'ghi_chu', 'x', 0, 'y', 300, 'cau_hinh', '{"noi_dung": "Đơn > 50tr cần GĐ duyệt"}'::jsonb)),
    'canh', jsonb_build_array(
      jsonb_build_object('id', 'c1', 'tu', 'n1', 'tu_cong', (select v from g where k = 'thang'), 'den', 'n2'),
      jsonb_build_object('id', 'c2', 'tu', 'n2', 'tu_cong', 'dong_y', 'den', 'n3')));
  perform public.luu_luong('30000000-0000-0000-0000-0000000009a1', v_l, null, null, v_dt);
  assert exists (select 1 from public.kiem_tra_luong('30000000-0000-0000-0000-0000000009a1', v_dt) where nut_id = 'n2' and loi like '%vai trò duyệt%'),
    'thiếu vai trò duyệt bị báo đúng nút';
  begin
    perform public.phat_hanh_luong(v_l);
    raise exception 'LỖI: phát hành được đồ thị có lỗi';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;

  v_dt := jsonb_set(v_dt, '{nut,1,cau_hinh}', '{"vai_tro": "quan_tri"}');
  -- nối sai: từ CRM nhưng cổng là giai đoạn của module SX ở HST khác
  assert exists (select 1 from public.kiem_tra_luong('30000000-0000-0000-0000-0000000009a1',
      jsonb_set(v_dt, '{nut,2,module_id}', to_jsonb((select v from g where k = 'sx_b')))) where nut_id = 'n3'),
    'module của HST khác bị báo';
  assert not exists (select 1 from public.kiem_tra_luong('30000000-0000-0000-0000-0000000009a1', v_dt)), 'đồ thị đúng không còn lỗi';
  perform public.luu_luong('30000000-0000-0000-0000-0000000009a1', v_l, null, null, v_dt);
  v_so := public.phat_hanh_luong(v_l);
  assert v_so = 1, 'phiên bản 1';
  assert public.phat_hanh_luong(v_l) = 2, 'phát hành lại = phiên bản 2';
  insert into g values ('luong', v_l);
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'luong_phien_ban' and he_sinh_thai_id = '30000000-0000-0000-0000-0000000009a1'),
    'phát hành có nhật ký';
end $$;

-- ── Nhân viên cùng HST: xem được, không sửa được; HST khác: không thấy ──
select pg_temp.la('00000000-0000-0000-0000-0000000009a2');
do $$ begin
  assert (select count(*) from public.luong_phien_ban where luong_id = (select v::uuid from g where k = 'luong')) = 2, 'nhân viên xem được phiên bản';
  begin
    perform public.luu_luong('30000000-0000-0000-0000-0000000009a1', (select v::uuid from g where k = 'luong'), 'Đổi', null, null);
    raise exception 'LỖI: nhân viên sửa được quy trình';
  exception when insufficient_privilege then null; end;
  begin
    update public.luong_phien_ban set do_thi = '{}';
    raise exception 'LỖI: sửa được phiên bản đã phát hành';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-0000000009a3');
do $$ begin
  assert not exists (select 1 from public.luong where id = (select v::uuid from g where k = 'luong')), 'HST khác không thấy quy trình';
  assert not exists (select 1 from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-0000000009a1'), 'HST khác không thấy module';
  begin
    perform public.phat_hanh_luong((select v::uuid from g where k = 'luong'));
    raise exception 'LỖI: quản trị HST khác phát hành được';
  exception when insufficient_privilege then null; when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
reset role;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
