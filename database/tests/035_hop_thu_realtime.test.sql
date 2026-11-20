-- Kiểm 035 (bản sau cùng 361): tin mới / đổi trạng thái → phát "hop_thu" chỉ kèm mã hội thoại (không nội dung)
--   vào kênh hop_thu:<công ty giữ hộp thư>; KHÔNG còn phát vào hst:<HST> (361, ISO-5 / PII-8). ROLLBACK.
begin;

create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000035a01', 'h-035', 'H35');
create temp table t (k text primary key, v uuid);
grant all on t to service_role;
insert into t select 'ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000035a01' and loai = 'chung';
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
select '70000000-0000-0000-0000-000000035a01', '30000000-0000-0000-0000-000000035a01', c.id, 'facebook', '353535', 'Trang 35', m.id
from public.cong_ty c, public.module m
where c.he_sinh_thai_id = '30000000-0000-0000-0000-000000035a01' and c.loai = 'chung'
  and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000035a01' and m.ma = 'marketing';
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000035a01', 'v1:token-ma-hoa');
delete from realtime.messages;

select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '353535', 'psid-35', 'Khách 35', 'vao', 'm.35', 'Nội dung bí mật', '[]', now());
  insert into t values ('ht', (r ->> 'hoi_thoai_id')::uuid);
end $$;
reset role;
do $$ begin
  assert (select count(*) from realtime.messages where topic = 'hop_thu:' || (select v from t where k = 'ct') and event = 'hop_thu'
          and payload = jsonb_build_object('hoi_thoai_id', (select v from t where k = 'ht'))) >= 1, 'tin khách mới → phát tín hiệu';
  assert not exists (select 1 from realtime.messages where payload::text like '%bí mật%'), 'không phát nội dung tin';
  assert not exists (select 1 from realtime.messages where topic like 'hst:%' and event = 'hop_thu'), '361: không phát hộp thư cho cả HST';
end $$;

-- tin gửi đổi trạng thái → phát lại
delete from realtime.messages;
insert into public.kh_tin_nhan (hoi_thoai_id, chieu, ma_tin, noi_dung, luc, trang_thai)
values ((select v from t where k = 'ht'), 'ra', 'qlcv:thu35', 'Chào', now(), 'dang_gui');
update public.kh_tin_nhan set trang_thai = 'da_gui', ma_tin = 'mid.that' where ma_tin = 'qlcv:thu35';
do $$ begin
  assert (select count(*) from realtime.messages where topic = 'hop_thu:' || (select v from t where k = 'ct') and event = 'hop_thu') = 2,
    'gửi tin (insert) + đổi trạng thái (update) → 2 tín hiệu';
  assert (select count(*) from realtime.messages) = 2, 'không phát thêm kênh nào khác';
end $$;

-- người dùng không gọi thẳng được hàm trigger
do $$ begin
  assert not has_function_privilege('authenticated', 'public.hop_thu_bao_doi()', 'execute'), 'không mở hàm trigger cho người dùng';
end $$;

rollback;
