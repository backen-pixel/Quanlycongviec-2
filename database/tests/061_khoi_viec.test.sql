-- Kiểm 061: khối Việc. Thêm / sửa / đánh dấu xong / checklist / xoá; người làm phải thuộc công ty và được thêm vào người tham gia
--   (nhờ đó nhân viên phạm vi "tham gia" xem và đánh dấu xong được); người ngoài thẻ bị chặn; CRM mẫu bật tep/viec; khoá mới hợp lệ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000061001', 'u61a@t.local'), ('00000000-0000-0000-0000-000000061002', 'u61b@t.local'),
  ('00000000-0000-0000-0000-000000061003', 'u61c@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000061a01', 'h-061', 'H61');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000061c01', '30000000-0000-0000-0000-000000061a01', 'ct61', 'Công ty 61');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000061c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000061a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000061001', '30000000-0000-0000-0000-000000061a01', '00000000-0000-0000-0000-000000061001', 'Quản trị 61', '2024-01-01'),
  ('20000000-0000-0000-0000-000000061002', '30000000-0000-0000-0000-000000061a01', '00000000-0000-0000-0000-000000061002', 'Thợ 61', '2024-01-01'),
  ('20000000-0000-0000-0000-000000061003', '30000000-0000-0000-0000-000000061a01', '00000000-0000-0000-0000-000000061003', 'Người ngoài 61', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000061001', '10000000-0000-0000-0000-000000061c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000061002', '10000000-0000-0000-0000-000000061c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000061a01', '20000000-0000-0000-0000-000000061001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000061a01' and ma = 'crm';

do $$ begin
  assert (select chuc_nang from public.module where id = pg_temp.v('crm')) @> '{"tep": true, "viec": true}', 'CRM của HST mới bật tep/viec';
  assert exists (select 1 from public.module where ma = 'crm' and chuc_nang @> '{"viec": true}' and he_sinh_thai_id <> '30000000-0000-0000-0000-000000061a01')
    or not exists (select 1 from public.module where ma = 'crm' and he_sinh_thai_id <> '30000000-0000-0000-0000-000000061a01'), 'CRM đang có bật viec';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000061001');
do $$ declare r jsonb; v_id uuid; begin
  perform public.dat_chuc_nang_module(pg_temp.v('crm'), '{"tep": false, "viec": true}');
  assert (select chuc_nang ->> 'tep' from public.module where id = pg_temp.v('crm')) = 'false', 'tắt được tep';
  begin perform public.dat_chuc_nang_module(pg_temp.v('crm'), '{"bay": true}'); assert false, 'khoá lạ → chặn';
  exception when raise_exception then null; end;

  insert into t values ('a', public.tao_ban_ghi('10000000-0000-0000-0000-000000061c01', pg_temp.v('crm'), '{"tieu_de": "Thẻ A"}'));
  begin perform public.luu_viec_ban_ghi(pg_temp.v('a'), null, '{"tieu_de": "  "}'); assert false, 'tên trống → chặn';
  exception when raise_exception then assert sqlerrm = 'Nhập tên việc', sqlerrm; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('a'), null, '{"tieu_de": "x", "nguoi_lam_id": "20000000-0000-0000-0000-000000061003"}'); assert false, 'người ngoài công ty';
  exception when raise_exception then assert sqlerrm = 'Người làm không thuộc công ty này', sqlerrm; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('a'), null, '{"tieu_de": "x", "checklist": [{"ten": "", "xong": false}]}'); assert false, 'mục rỗng';
  exception when raise_exception then assert sqlerrm = 'Mục checklist không hợp lệ', sqlerrm; end;

  v_id := public.luu_viec_ban_ghi(pg_temp.v('a'), null, '{"tieu_de": " Đo đạc tại nhà ", "nguoi_lam_id": "20000000-0000-0000-0000-000000061002", "han": "2026-12-01",
    "checklist": [{"ten": "Đo bếp", "xong": false}, {"ten": " Chụp ảnh ", "xong": true}]}');
  insert into t values ('v1', v_id);
  perform public.luu_viec_ban_ghi(pg_temp.v('a'), null, '{"tieu_de": "Gửi báo giá"}');
  r := public.ds_viec_ban_ghi(pg_temp.v('a'));
  assert jsonb_array_length(r) = 2, 'hai việc';
  assert r -> 0 ->> 'tieu_de' = 'Đo đạc tại nhà' and r -> 0 ->> 'nguoi_lam' = 'Thợ 61' and r -> 0 ->> 'han' = '2026-12-01', 'việc có hạn lên trước: ' || r::text;
  assert r -> 0 -> 'checklist' = '[{"ten": "Đo bếp", "xong": false}, {"ten": "Chụp ảnh", "xong": true}]', 'checklist cắt khoảng trắng';
  assert exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('a') and nhan_vien_id = '20000000-0000-0000-0000-000000061002' and vai = 'tham_gia'),
    'người làm vào người tham gia';
end $$;
reset role;

-- người làm (nhân viên, phạm vi tham gia) xem và đánh dấu xong được
select pg_temp.la('00000000-0000-0000-0000-000000061002');
do $$ declare r jsonb; begin
  perform public.luu_viec_ban_ghi(null, pg_temp.v('v1'), '{"xong": true, "checklist": [{"ten": "Đo bếp", "xong": true}, {"ten": "Chụp ảnh", "xong": true}]}');
  r := public.ds_viec_ban_ghi(pg_temp.v('a'));
  assert (r -> 1 ->> 'xong')::boolean and r -> 1 ->> 'tieu_de' = 'Đo đạc tại nhà', 'việc xong xuống cuối, giữ tên: ' || r::text;
  assert (select count(*) from public.ban_ghi_viec) = 2, 'RLS: người tham gia đọc bảng';
end $$;
reset role;

-- người ngoài (không thuộc công ty)
select pg_temp.la('00000000-0000-0000-0000-000000061003');
do $$ begin
  begin perform public.ds_viec_ban_ghi(pg_temp.v('a')); assert false, 'ngoài không xem';
  exception when insufficient_privilege then null; end;
  begin perform public.luu_viec_ban_ghi(null, pg_temp.v('v1'), '{"xong": false}'); assert false, 'ngoài không sửa';
  exception when insufficient_privilege then null; end;
  begin perform public.xoa_viec_ban_ghi(pg_temp.v('v1')); assert false, 'ngoài không xoá';
  exception when insufficient_privilege then null; end;
  assert (select count(*) from public.ban_ghi_viec) = 0, 'ngoài không đọc bảng';
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000061001');
do $$ declare v_luc timestamptz; begin
  select xong_luc into v_luc from public.ban_ghi_viec where id = pg_temp.v('v1');
  perform public.luu_viec_ban_ghi(null, pg_temp.v('v1'), '{"xong": true, "han": null}');
  assert (select xong_luc = v_luc and han is null from public.ban_ghi_viec where id = pg_temp.v('v1')), 'xong lại giữ giờ xong cũ; bỏ hạn được';
  perform public.luu_viec_ban_ghi(null, pg_temp.v('v1'), '{"xong": false}');
  assert (select xong_luc is null from public.ban_ghi_viec where id = pg_temp.v('v1')), 'mở lại';
  perform public.xoa_viec_ban_ghi(pg_temp.v('v1'));
  assert jsonb_array_length(public.ds_viec_ban_ghi(pg_temp.v('a'))) = 1, 'xoá';
end $$;
reset role;
rollback;
