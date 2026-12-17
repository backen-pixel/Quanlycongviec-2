-- Hoàn tác 628: bỏ du_an_tong_quan; trả du_an_can_xu_ly về thân 287 (tự gọi ds_du_an) rồi bỏ hàm nội bộ; trả dem_chang_truc về thân 598.
-- Trước khi chạy: giao diện phải đã quay về gọi /du-an + /du-an/can-xu-ly (đường /du-an/tong-quan sẽ lỗi sau khi lui).
begin;

drop function public.du_an_tong_quan(uuid, boolean);

create or replace function public.du_an_can_xu_ly(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_ng jsonb := public.nguong_du_an(p_cong_ty);
  v_ds jsonb := public.ds_du_an(p_cong_ty);   -- kiểm đăng nhập + quyền xem từng dự án, từng thẻ ở đây
begin
  return (
    with d as (select x, (x ->> 'id')::uuid as id, x ->> 'chang7' as c7, x ->> 'phu_trach' as pt,
                      v_nay - ((x ->> 'cho_tu_luc')::timestamptz at time zone 'Asia/Ho_Chi_Minh')::date as cho
               from jsonb_array_elements(v_ds) x),
    dong as (
      select 'chot_chua_ban_giao' as loai, 3 as muc, d.x, 'crm' as phan, d.id as the_id, true as mo_duoc, d.pt as nguoi, d.cho as so_ngay, null::text as viec
      from d where d.c7 = 'cho_ban_giao' and d.cho > (v_ng ->> 'cho_ban_giao')::int
      union all
      select 'xuong_chua_nhan', 3, d.x, 'san_xuat', (s.e ->> 'id')::uuid, (s.e ->> 'mo_duoc')::boolean, s.e ->> 'phu_trach', d.cho, null
      from d cross join lateral (select e from jsonb_array_elements(d.x -> 'the') e
                                 where e ->> 'module_ma' = 'san_xuat' and e ->> 'ket_thuc_luc' is null order by (e ->> 'sau')::int limit 1) s
      where d.c7 = 'cho_xuong_nhan' and d.cho > (v_ng ->> 'cho_xuong_nhan')::int
      union all
      -- trễ / nguy cơ: thẻ còn mở của chặng đang chạy (luật L4, L5); Sản xuất xong mà chưa có thẻ Lắp đặt thì trỏ về deal
      select d.x ->> 'du_bao', case d.x ->> 'du_bao' when 'tre' then 1 else 4 end, d.x, d.x ->> 'chang', coalesce((s.e ->> 'id')::uuid, d.id),
             coalesce((s.e ->> 'mo_duoc')::boolean, true), coalesce(s.e ->> 'phu_trach', d.pt), (d.x ->> 'so_ngay')::int, null
      from d left join lateral (select e from jsonb_array_elements(d.x -> 'the') e
                                where e ->> 'module_ma' = d.x ->> 'chang' and e ->> 'ket_thuc_luc' is null order by (e ->> 'sau')::int limit 1) s on true
      where d.x ->> 'du_bao' in ('tre', 'nguy_co')
      union all
      select 'sx_xong_chua_co_doi_lap', 3, d.x, 'ldvc', d.id, true, d.pt, d.cho, null
      from d where d.c7 = 'cho_giao' and d.x ->> 'doi_lap' is null and d.cho > (v_ng ->> 'cho_doi_lap')::int
      union all
      -- phát sinh quá hạn: chỉ việc trên deal và trên thẻ mình xem được (không mở qua tóm tắt, như ds_phat_sinh 265)
      select 'phat_sinh_qua_han', 2, k.x, k.phan, k.the_id, true, nv.ho_ten, v_nay - v.han, v.tieu_de
      from (select d.x, 'crm' as phan, d.id as the_id from d
            union all
            select d.x, e ->> 'module_ma', (e ->> 'id')::uuid from d, jsonb_array_elements(d.x -> 'the') e where (e ->> 'mo_duoc')::boolean) k
      join public.ban_ghi_viec v on v.ban_ghi_id = k.the_id and v.ps_nguon is not null and v.xong_luc is null and v.han < v_nay
      left join public.nhan_vien nv on nv.id = v.nguoi_lam_id)
    select coalesce(jsonb_agg(jsonb_build_object('loai', s.loai, 'deal_id', s.x -> 'id', 'so', s.x -> 'so', 'tieu_de', s.x -> 'tieu_de', 'khach', s.x -> 'khach',
             'phan', s.phan, 'the_id', s.the_id, 'mo_duoc', s.mo_duoc, 'nguoi', s.nguoi, 'so_ngay', s.so_ngay, 'viec', s.viec) order by s.stt), '[]')
    from (select dong.*, row_number() over (order by muc, case when loai = 'nguy_co' then so_ngay else -so_ngay end, x ->> 'so') as stt
          from dong order by stt limit 100) s);
end $$;

drop function public.du_an_can_xu_ly_tu(uuid, jsonb);

create or replace function public.dem_chang_truc(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_object_agg(x.c, jsonb_build_object('so', x.so, 'tre', x.tre)), '{}') from (
    select g.chang_truc as c, count(*) as so,
           count(*) filter (where b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date) as tre
    from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
    join public.module_buoc g on g.id = b.buoc_id and g.chang_truc is not null
    where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and b.ket_thuc_luc is null
      and not exists (select 1 from public.ban_ghi_lien_ket lk where lk.nguon_id = b.id) and not public.da_chot_de_ban_giao(b.id)
      and public.co_quyen_ban_ghi(b.id, 'xem')
    group by g.chang_truc) x);
end $function$;

commit;
