-- Kiểm 210: sửa nguồn của khách — đổi sang nguồn có trong danh mục, bỏ nguồn, không gửi thì giữ; nguồn ngoài danh mục bị chặn;
--   nguồn của hệ sinh thái khác không dùng được; nhân viên cùng công ty không sửa được khách (không tạo, không có thẻ) và
--   quản trị hệ sinh thái khác đều không đổi được nguồn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- 01 QT công ty 1 (tạo khách) · 02 X quản trị HST khác · 03 NV cùng công ty 1, không liên quan tới khách
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002100' || x)::uuid, 'u210' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000210a01', 'h-210', 'H210'), ('30000000-0000-0000-0000-000000210a02', 'h-210b', 'H210b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000210c01', '30000000-0000-0000-0000-000000210a01', 'ct210a', 'Công ty 210A'),
  ('10000000-0000-0000-0000-000000210c02', '30000000-0000-0000-0000-000000210a02', 'ct210x', 'Công ty 210X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000210001', '30000000-0000-0000-0000-000000210a01', '00000000-0000-0000-0000-000000210001', 'QT210', '2024-01-01'),
  ('20000000-0000-0000-0000-000000210002', '30000000-0000-0000-0000-000000210a02', '00000000-0000-0000-0000-000000210002', 'X210', '2024-01-01'),
  ('20000000-0000-0000-0000-000000210003', '30000000-0000-0000-0000-000000210a01', '00000000-0000-0000-0000-000000210003', 'NV210', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000210001', '10000000-0000-0000-0000-000000210c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000210002', '10000000-0000-0000-0000-000000210c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000210003', '10000000-0000-0000-0000-000000210c01', 'nhan_vien', '2024-01-01');
-- danh mục: HST 1 có sẵn facebook / zalo / nhap_tay / khac (054); "hoi_cho" chỉ có ở HST 2
insert into public.module_nguon (module_id, he_sinh_thai_id, ma, ten)
select id, he_sinh_thai_id, 'hoi_cho', 'Hội chợ' from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000210a02' and ma = 'crm';
-- "rieng_mot" chỉ có ở HST 1 — để thử X dò danh mục của HST 1 qua câu báo lỗi
insert into public.module_nguon (module_id, he_sinh_thai_id, ma, ten)
select id, he_sinh_thai_id, 'rieng_mot', 'Riêng HST 1' from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000210a01' and ma = 'crm';
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000210001');
do $$ declare v_id uuid; begin
  assert exists (select 1 from public.module_nguon where he_sinh_thai_id = '30000000-0000-0000-0000-000000210a01' and ma = 'zalo'), 'HST 1 có nguồn zalo trong danh mục';
  v_id := public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', null, '{"ten": "Chị E", "sdt": "0903333444"}');
  insert into t values ('kh', v_id);
  assert (select nguon from public.doi_tac where id = v_id) = 'nhap_tay', 'thêm không gửi nguồn → nhap_tay';
  perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', v_id, '{"nguon": "zalo"}');
  assert (select nguon from public.doi_tac where id = v_id) = 'zalo', 'đổi sang nguồn trong danh mục';
  perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', v_id, '{"ten": "Chị E2"}');
  assert (select nguon || '|' || ten from public.doi_tac where id = v_id) = 'zalo|Chị E2', 'không gửi nguồn → giữ';
  perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', v_id, '{"nguon": "zalo", "ghi_chu": "x"}');
  assert (select nguon from public.doi_tac where id = v_id) = 'zalo', 'gửi lại nguồn đang có → giữ';
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', v_id, '{"nguon": "tu_bia"}'); raise exception 'LỖI: nguồn ngoài danh mục lọt';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', v_id, '{"nguon": "hoi_cho"}'); raise exception 'LỖI: dùng được nguồn của HST khác';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  assert (select nguon from public.doi_tac where id = v_id) = 'zalo', 'bị chặn → nguồn giữ nguyên';
  perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', v_id, '{"nguon": null}');
  assert (select nguon from public.doi_tac where id = v_id) is null, 'gửi null → bỏ nguồn';
  perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', v_id, '{"nguon": "facebook", "ten_cong_ty": "Công ty E"}');
  assert (select nguon || '|' || ten_cong_ty from public.doi_tac where id = v_id) = 'facebook|Công ty E', 'đổi nguồn cùng trường khác';
  -- THÊM khách kèm nguồn: trong danh mục thì nhận, ngoài danh mục / của HST khác thì chặn
  v_id := public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', null, '{"ten": "Anh F", "nguon": "zalo"}');
  assert (select nguon from public.doi_tac where id = v_id) = 'zalo', 'thêm kèm nguồn trong danh mục';
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', null, '{"ten": "Anh G", "nguon": "tu_bia"}'); raise exception 'LỖI: thêm khách với nguồn ngoài danh mục';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', null, '{"ten": "Anh G", "nguon": "hoi_cho"}'); raise exception 'LỖI: thêm khách với nguồn của HST khác';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  assert not exists (select 1 from public.doi_tac where ten = 'Anh G'), 'bị chặn → không thêm khách';
end $$;
reset role;

-- QUYỀN: nhân viên cùng công ty nhưng không tạo khách, không có thẻ gắn khách → không sửa được nguồn
select pg_temp.la('00000000-0000-0000-0000-000000210003');
do $$ begin
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', (select v from t where k = 'kh'), '{"nguon": "zalo"}');
    raise exception 'LỖI: NV không liên quan sửa nguồn'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- QUYỀN: quản trị hệ sinh thái khác → không sửa được, kể cả khi gửi công ty của mình
select pg_temp.la('00000000-0000-0000-0000-000000210002');
do $$ begin
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', (select v from t where k = 'kh'), '{"nguon": "zalo"}');
    raise exception 'LỖI: X sửa nguồn'; exception when insufficient_privilege then null; end;
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c02', (select v from t where k = 'kh'), '{"nguon": "hoi_cho"}');
    raise exception 'LỖI: X sửa nguồn qua công ty mình'; exception when insufficient_privilege then null; end;
end $$;
-- X sửa khách CỦA MÌNH nhưng gửi công ty của HST 1: mã có / không có trong danh mục HST 1 phải báo cùng một câu (không dò được danh mục)
do $$ declare v_k uuid; v_co text; v_khong text; begin
  v_k := public.luu_doi_tac('10000000-0000-0000-0000-000000210c02', null, '{"ten": "Khách của X"}');
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', v_k, '{"nguon": "rieng_mot"}'); raise exception 'LỖI: X sửa khách qua công ty HST 1';
    exception when others then if sqlerrm like 'LỖI%' then raise; end if; v_co := sqlerrm; end;
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000210c01', v_k, '{"nguon": "khong_co_dau"}'); raise exception 'LỖI: X sửa khách qua công ty HST 1';
    exception when others then if sqlerrm like 'LỖI%' then raise; end if; v_khong := sqlerrm; end;
  assert v_co = v_khong, format('câu báo lỗi lộ danh mục HST khác: "%s" ≠ "%s"', v_co, v_khong);
  assert (select nguon from public.doi_tac where id = v_k) = 'nhap_tay', 'khách của X giữ nguyên nguồn';
end $$;
reset role;

do $$ begin
  assert (select nguon from public.doi_tac where id = (select v from t where k = 'kh')) = 'facebook', 'người không có quyền không đổi được nguồn';
end $$;

rollback;
