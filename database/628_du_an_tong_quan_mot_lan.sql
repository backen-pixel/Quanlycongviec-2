-- 628: MÀN TỔNG QUAN DỰ ÁN CHỈ TÍNH ds_du_an MỘT LẦN. Trước đây mở màn gọi song song ds_du_an và du_an_can_xu_ly; hàm sau tự gọi lại
--   NGUYÊN ds_du_an ngay đầu thân (phần riêng của nó gần bằng 0) → máy chủ tính danh sách hai lần cho một lần mở màn.
--   · du_an_can_xu_ly_tu(công ty, danh sách) — NỘI BỘ: thân 287 của du_an_can_xu_ly, chỉ khác là nhận danh sách đã tính thay vì tự gọi ds_du_an.
--       KHÔNG cấp cho anon / authenticated: phần "phát sinh quá hạn" đọc ban_ghi_viec theo mã thẻ nằm trong danh sách; ai tự đưa danh sách vào
--       là đọc được việc của thẻ mình không được xem. Chỉ hai hàm dưới đây gọi nó, luôn với danh sách vừa lấy từ ds_du_an của chính người gọi.
--   · du_an_can_xu_ly(công ty): giữ chữ ký, quyền và kết quả; thân còn một dòng gọi hàm nội bộ (trợ lý AI và đường /du-an/can-xu-ly vẫn dùng).
--   · du_an_tong_quan(công ty, của tôi) → { ds, can }: gọi ds_du_an MỘT lần rồi chuyền xuống. ds = ds_du_an, hoặc ds_du_an_cua_toi (421) khi
--       p_cua_toi; can = du_an_can_xu_ly (luôn tính trên danh sách đầy đủ, như trước — giao diện tự lọc theo dự án đang hiện).
--   · dem_chang_truc (598): cùng kết quả; hai hàm kiểm quyền từng deal chỉ chạy cho deal ở cột CÓ cờ chặng. Trước đây planner chạy chúng cho mọi
--       deal còn mở của công ty rồi mới nối cột (công ty chưa đặt cờ nào vẫn tốn trọn thời gian kiểm quyền).
--   Không mở thêm dữ liệu, không đổi quyền ai. Không đụng ds_du_an, không đụng 5 hàm chung. Hoàn tác: 628_du_an_tong_quan_mot_lan_rollback.sql.
begin;

create function public.du_an_can_xu_ly_tu(p_cong_ty uuid, v_ds jsonb) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_ng jsonb := public.nguong_du_an(p_cong_ty);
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
revoke all on function public.du_an_can_xu_ly_tu(uuid, jsonb) from public, anon, authenticated;

create or replace function public.du_an_can_xu_ly(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  return public.du_an_can_xu_ly_tu(p_cong_ty, public.ds_du_an(p_cong_ty));   -- kiểm đăng nhập + quyền xem từng dự án, từng thẻ ở ds_du_an
end $$;

create function public.du_an_tong_quan(p_cong_ty uuid, p_cua_toi boolean default false) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_ds jsonb := public.ds_du_an(p_cong_ty);   -- lần tính DUY NHẤT; kiểm đăng nhập + quyền xem từng dự án, từng thẻ ở đây
begin
  return jsonb_build_object(
    'can', public.du_an_can_xu_ly_tu(p_cong_ty, v_ds),
    -- "của tôi": đúng phép lọc của ds_du_an_cua_toi (421), không gọi hàm đó vì nó tính lại ds_du_an
    'ds', case when p_cua_toi then
            (select coalesce(jsonb_agg(x order by o), '[]') from jsonb_array_elements(v_ds) with ordinality e(x, o)
             where exists (select 1 from public.ban_ghi b where b.id = (x ->> 'id')::uuid and b.phu_trach_id = public.toi()))
          else v_ds end);
end $$;
revoke execute on function public.du_an_tong_quan(uuid, boolean) from public, anon;
grant execute on function public.du_an_tong_quan(uuid, boolean) to authenticated;

create or replace function public.dem_chang_truc(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_object_agg(x.c, jsonb_build_object('so', x.so, 'tre', x.tre)), '{}') from (
    select k.c, count(*) as so,
           count(*) filter (where k.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date) as tre
    from (select b.id, b.han_chot, g.chang_truc as c
          from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
          join public.module_buoc g on g.id = b.buoc_id and g.chang_truc is not null
          where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and b.ket_thuc_luc is null
            and not exists (select 1 from public.ban_ghi_lien_ket lk where lk.nguon_id = b.id)
          offset 0) k   -- offset 0: giữ hai hàm kiểm quyền bên dưới chạy SAU phép nối cột có cờ
    where not public.da_chot_de_ban_giao(k.id) and public.co_quyen_ban_ghi(k.id, 'xem')
    group by k.c) x);
end $function$;

commit;
