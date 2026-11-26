-- Kiểm 056: CRM ba pipeline Lead / Deal / Khách hàng trên một thẻ.
--   HST mới có bộ giai đoạn chia pipeline + cờ; thẻ tới cột có cờ tự sang cột đầu pipeline đích (ghé cột có cờ trước, nhật ký đủ hai bước);
--   vào Khách giữ ngày chốt khi đi giữa các cột Hoàn thành; báo cáo vẫn đếm chốt; luu_module chặn sai luật, giữ nhom khi gửi bản cũ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000056001', 'u56@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000056a01', 'h-056', 'H56');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000056c01', '30000000-0000-0000-0000-000000056a01', 'ct56', 'Công ty 56');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000056c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000056a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000056001', '30000000-0000-0000-0000-000000056a01', '00000000-0000-0000-0000-000000056001', 'Quản trị 56', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000056001', '10000000-0000-0000-0000-000000056c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000056a01', '20000000-0000-0000-0000-000000056001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000056a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

-- bộ mẫu: 9 giai đoạn, Lead 4 / Deal 3 / Khách 2, cờ ở "Chuyển Deal" và "Chốt hợp đồng"
do $$ begin
  assert (select count(*) from public.module_buoc where module_id = pg_temp.v('crm')) = 9, 'HST mới có 9 giai đoạn CRM';
  assert (select string_agg(nhom || ':' || coalesce(chuyen_sang, '-'), ',' order by thu_tu) from public.module_buoc where module_id = pg_temp.v('crm'))
       = 'lead:-,lead:-,lead:deal,lead:-,deal:-,deal:khach,deal:-,khach:-,khach:-', 'nhóm + cờ theo bộ mẫu';
  -- CRM đang có trên DB cũng đã chia pipeline (không còn giai đoạn CRM thiếu nhom)
  assert not exists (select 1 from public.module_buoc b join public.module m on m.id = b.module_id where m.ma = 'crm' and b.nhom is null), 'CRM cũ đã chia pipeline';
  assert not exists (select 1 from public.module_buoc b join public.module m on m.id = b.module_id where m.ma <> 'crm' and b.nhom is not null), 'module khác không đụng';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000056001');
do $$ declare b public.ban_ghi; n int; begin
  insert into t values ('the', public.tao_ban_ghi('10000000-0000-0000-0000-000000056c01', pg_temp.v('crm'), '{"tieu_de": "Khách 56"}'));
  select * into b from public.ban_ghi where id = pg_temp.v('the');
  assert b.buoc_id = pg_temp.v('b_1') and b.chuyen_deal_luc is null, 'thẻ mới vào Tiếp nhận (Lead)';

  -- Lead → cột "Chuyển Deal" (cờ) → tự sang "Thiết kế – báo giá" (cột đầu Deal)
  perform public.chuyen_buoc(pg_temp.v('the'), pg_temp.v('b_3'));
  select * into b from public.ban_ghi where id = pg_temp.v('the');
  assert b.buoc_id = pg_temp.v('b_5'), 'tới cột có cờ → sang cột đầu Deal';
  assert b.chuyen_deal_luc is not null and b.chuyen_khach_luc is null and b.ket_thuc_luc is null, 'ghi lúc chuyển Deal, chưa kết thúc';
  select count(*) into n from public.nhat_ky where ban_ghi_id = pg_temp.v('the')::text and bang = 'ban_ghi' and hanh_dong = 'UPDATE'
    and (sau ->> 'buoc_id') in (pg_temp.v('b_3')::text, pg_temp.v('b_5')::text);
  assert n = 2, 'nhật ký đủ hai bước (ghé cột có cờ rồi sang Deal), được ' || n;

  -- Deal → "Chốt hợp đồng" (cờ → Khách) → "Khách mới": kết thúc (chốt), ghi lúc thành khách
  perform public.chuyen_buoc(pg_temp.v('the'), pg_temp.v('b_6'));
  select * into b from public.ban_ghi where id = pg_temp.v('the');
  assert b.buoc_id = pg_temp.v('b_8') and b.ket_thuc_luc is not null and b.chuyen_khach_luc is not null, 'chốt → Khách mới, đã kết thúc';
end $$;
reset role;
update public.ban_ghi set ket_thuc_luc = now() - interval '2 days' where id = pg_temp.v('the');
-- đi giữa hai cột Khách (Hoàn thành) giữ ngày chốt
select pg_temp.la('00000000-0000-0000-0000-000000056001');
do $$ declare b public.ban_ghi; r jsonb; begin
  perform public.chuyen_buoc(pg_temp.v('the'), pg_temp.v('b_9'));
  select * into b from public.ban_ghi where id = pg_temp.v('the');
  assert b.buoc_id = pg_temp.v('b_9') and b.ket_thuc_luc < now() - interval '1 day', 'sang Chăm sóc sau bán giữ ngày chốt';
  -- báo cáo vẫn đếm là chốt (Khách là cột Hoàn thành)
  r := public.bao_cao_module('10000000-0000-0000-0000-000000056c01', pg_temp.v('crm'),
         ((now() at time zone 'Asia/Ho_Chi_Minh')::date - 10), (now() at time zone 'Asia/Ho_Chi_Minh')::date);
  assert (r -> 'tong' ->> 'chot')::int = 1, 'báo cáo đếm 1 thẻ chốt, được ' || (r -> 'tong')::text;
end $$;
reset role;

-- luu_module: luật pipeline
select pg_temp.la('00000000-0000-0000-0000-000000056001');
do $$ declare v_ds jsonb; begin
  select jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'loai', loai, 'nhom', nhom, 'chuyen_sang', chuyen_sang) order by thu_tu) into v_ds
  from public.module_buoc where module_id = pg_temp.v('crm') and dang_hoat_dong;
  -- bản đầy đủ lưu được
  perform public.luu_module('30000000-0000-0000-0000-000000056a01', pg_temp.v('crm'), 'CRM', null, null, v_ds);
  -- sai thứ tự (Khách trước Deal)
  begin perform public.luu_module('30000000-0000-0000-0000-000000056a01', pg_temp.v('crm'), 'CRM', null, null,
      (v_ds - 4) || jsonb_build_array(v_ds -> 4)); raise exception 'LỖI: sai thứ tự lọt';
  exception when others then if sqlerrm like 'LỖI:%' then raise; end if; assert sqlerrm like '%Lead → Deal%', sqlerrm; end;
  -- giai đoạn mở trong pipeline Khách
  begin perform public.luu_module('30000000-0000-0000-0000-000000056a01', pg_temp.v('crm'), 'CRM', null, null,
      v_ds || '[{"ten": "Theo dõi", "loai": "thuong", "nhom": "khach"}]'); raise exception 'LỖI: Khách có giai đoạn mở';
  exception when others then if sqlerrm like 'LỖI:%' then raise; end if; assert sqlerrm like '%Khách hàng chỉ gồm%', sqlerrm; end;
  -- cờ ngược chiều (Deal → Deal)
  begin perform public.luu_module('30000000-0000-0000-0000-000000056a01', pg_temp.v('crm'), 'CRM', null, null,
      jsonb_set(v_ds, '{4,chuyen_sang}', '"deal"')); raise exception 'LỖI: cờ ngược lọt';
  exception when others then if sqlerrm like 'LỖI:%' then raise; end if; assert sqlerrm like '%chỉ đi tiếp%', sqlerrm; end;
  -- trang Quy trình gửi bản cũ (không có nhom / chuyen_sang) + một giai đoạn mới ở cuối → giữ nhom, giai đoạn mới theo cột trước
  perform public.luu_module('30000000-0000-0000-0000-000000056a01', pg_temp.v('crm'), 'CRM', null, null,
    (select jsonb_agg(x - 'nhom' - 'chuyen_sang') from jsonb_array_elements(v_ds) x) || '[{"ten": "Khách VIP", "loai": "thang"}]');
  assert (select chuyen_sang from public.module_buoc where id = pg_temp.v('b_3')) = 'deal', 'giữ cờ khi gửi bản cũ';
  assert (select nhom from public.module_buoc where module_id = pg_temp.v('crm') and ten = 'Khách VIP') = 'khach', 'giai đoạn mới theo pipeline đứng trước';
end $$;
reset role;

rollback;
