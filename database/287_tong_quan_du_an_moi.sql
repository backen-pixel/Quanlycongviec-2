-- 287: TỔNG QUAN DỰ ÁN MỚI (docs/23 đợt T1) — dải hành trình 7 chặng + hàng đợi "Cần xử lý hôm nay" + bảng ngưỡng theo công ty.
--   · du_an_cau_hinh (mỗi công ty một dòng, nguong jsonb): chỉ đọc / ghi qua hàm; RLS bật, không chính sách, không grant.
--       nguong_du_an(công ty) = mặc định (cho_ban_giao 2 · cho_xuong_nhan 1 · nguy_co 3 · cho_doi_lap 1, đơn vị ngày) đè bằng số công ty đã đặt.
--       dat_cau_hinh_du_an(công ty, {khoá: số | null}): chỉ quản trị hệ sinh thái; null = trả về mặc định.
--   · ds_du_an(p_cong_ty): GIỮ chữ ký và mọi khoá cũ (266, 284; `chang`, `du_bao`… tính như cũ), thêm:
--       - deal ĐÃ CHỐT CHƯA BÀN GIAO (da_chot_de_ban_giao, chưa có thẻ liên kết) cũng vào danh sách (docs/23 Q4);
--       - chang7: cho_ban_giao → cho_xuong_nhan (có thẻ SX mở, chưa thẻ SX nào được tiếp nhận) → san_xuat (thẻ SX còn mở — kể cả khi thẻ
--         Lắp đặt đã lập sẵn) → cho_giao (SX xong; chưa có thẻ Lắp đặt, hoặc thẻ lắp chưa nhận / chưa có ngày lấy hàng) → giao_lap
--         → cho_thu_tien (lắp xong, hoá đơn của deal còn phải thu) → xong;
--       - cho_tu_luc: vào chặng từ lúc nào (chặng xong: xong từ lúc nào); xuong, doi_lap: tên công ty của thẻ Sản xuất / Lắp đặt đầu chuỗi (đã lộ qua tóm tắt);
--       - ngưỡng "nguy cơ" đọc từ cấu hình (thay số 3 ghi trong hàm ở 284).
--       TIỀN: không trả số nào. cho_thu_tien chỉ là cờ, và chỉ người có "xem_nhay_cam" của deal mới thấy — người khác thấy 'xong'.
--   · du_an_can_xu_ly(p_cong_ty): hàng đợi A3, tối đa 100 dòng đã xếp mức gấp, dựng TRÊN ds_du_an nên cùng quyền: chỉ dự án người xem được xem,
--       thẻ công ty khác chỉ là tóm tắt (mo_duoc = false). Sáu loại: tre · phat_sinh_qua_han (chỉ việc trên thẻ mình xem được) · chot_chua_ban_giao
--       · xuong_chua_nhan · sx_xong_chua_co_doi_lap · nguy_co.
--   Không đụng 5 hàm chung, pham_vi_ban_ghi. Hoàn tác: 287_tong_quan_du_an_moi_rollback.sql (trả ds_du_an về thân 284).
begin;

create table public.du_an_cau_hinh (
  cong_ty_id uuid primary key references public.cong_ty(id) on delete cascade,
  nguong jsonb not null default '{}' check (jsonb_typeof(nguong) = 'object'),
  cap_nhat_luc timestamptz not null default now(),
  cap_nhat_boi uuid references public.nhan_vien(id) on delete set null
);
alter table public.du_an_cau_hinh enable row level security;
revoke all on public.du_an_cau_hinh from anon, authenticated;

create function public.nguong_du_an(p_cong_ty uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select '{"cho_ban_giao": 2, "cho_xuong_nhan": 1, "nguy_co": 3, "cho_doi_lap": 1}'::jsonb
         || coalesce((select nguong from public.du_an_cau_hinh where cong_ty_id = p_cong_ty), '{}')
$$;
revoke all on function public.nguong_du_an(uuid) from public, anon, authenticated;

create function public.dat_cau_hinh_du_an(p_cong_ty uuid, p_nguong jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; k text;
begin
  select he_sinh_thai_id into v_hst from public.cong_ty where id = p_cong_ty;
  if v_hst is null then raise exception 'Không có công ty này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_nguong is null or jsonb_typeof(p_nguong) <> 'object' then raise exception 'Ngưỡng phải là một bảng khoá – số ngày'; end if;
  for k in select jsonb_object_keys(p_nguong) loop
    if k not in ('cho_ban_giao', 'cho_xuong_nhan', 'nguy_co', 'cho_doi_lap') then raise exception 'Không có ngưỡng "%"', k; end if;
    if jsonb_typeof(p_nguong -> k) <> 'null' and (jsonb_typeof(p_nguong -> k) <> 'number' or (p_nguong ->> k) !~ '^\d{1,2}$') then
      raise exception 'Ngưỡng "%" là số ngày nguyên từ 0 đến 99', k;
    end if;
  end loop;
  insert into public.du_an_cau_hinh (cong_ty_id, nguong, cap_nhat_boi) values (p_cong_ty, jsonb_strip_nulls(p_nguong), public.toi())
  on conflict (cong_ty_id) do update set nguong = jsonb_strip_nulls(public.du_an_cau_hinh.nguong || p_nguong), cap_nhat_luc = now(), cap_nhat_boi = public.toi();
end $$;
revoke execute on function public.dat_cau_hinh_du_an(uuid, jsonb) from public, anon;
grant execute on function public.dat_cau_hinh_du_an(uuid, jsonb) to authenticated;

create or replace function public.ds_du_an(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  v_nguy_co int := (public.nguong_du_an(p_cong_ty) ->> 'nguy_co')::int;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(x.j order by x.dang_chay desc, x.tre desc, x.ngay_lap nulls last, x.so desc), '[]') from (
    select d.so, d.ngay_lap, (t.dang_chay or d.ket_thuc_luc is null) as dang_chay, (t.tre or d.qua_han) as tre,
      public.tom_tat_the(d.id) || jsonb_build_object('khach', dt.ten, 'ngay_lap', d.ngay_lap, 'dang_chay', t.dang_chay or d.ket_thuc_luc is null,
        'tre', t.tre or d.qua_han, 'the', t.the, 'phat_sinh_mo', t.ps + (select count(*) from public.ban_ghi_viec v where v.ban_ghi_id = d.id and v.ps_nguon is not null and v.xong_luc is null),
        'tien_do', jsonb_build_object('xong', t.v_xong + dv.xong, 'tong', t.v_tong + dv.tong), 'chang', k.chang, 'han_dang_chay', k.han,
        'du_bao', case when k.chang = 'xong' then null when k.han is null then 'chua_han' when k.han < v_nay then 'tre'
                       when k.han - v_nay <= v_nguy_co then 'nguy_co' else 'dung' end,
        'so_ngay', case when k.chang <> 'xong' then abs(k.han - v_nay) end,
        -- 287: hành trình 7 chặng
        'chang7', c7.chang7, 'xuong', t.xuong, 'doi_lap', t.doi_lap,
        'cho_tu_luc', case c7.chang7 when 'cho_ban_giao' then coalesce(d.ket_thuc_luc, d.chuyen_khach_luc, d.cap_nhat_luc)   -- shortcut: chưa có sổ ghi lúc chốt, deal chưa đóng lấy lúc sửa gần nhất
                        when 'cho_xuong_nhan' then t.sx_tao when 'san_xuat' then t.sx_nhan when 'cho_giao' then coalesce(t.sx_xong, t.ld_tao)
                        when 'giao_lap' then greatest(t.ld_nhan, t.sx_xong) when 'cho_thu_tien' then t.ld_xong
                        else greatest(t.ld_xong, t.sx_xong, d.ket_thuc_luc) end) as j   -- xong: xong từ lúc nào (để đếm "xong tháng này")
    from (select b.*, b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date as qua_han
          from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
          left join public.module_buoc g on g.id = b.buoc_id
          where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and coalesce(g.loai, '') <> 'huy'
            and (exists (select 1 from public.ban_ghi_lien_ket lk where lk.nguon_id = b.id) or public.da_chot_de_ban_giao(b.id))
            and public.co_quyen_ban_ghi(b.id, 'xem')
          order by b.cap_nhat_luc desc limit 300) d
    left join public.doi_tac dt on dt.id = d.doi_tac_id
    cross join lateral (
      with recursive c(id, sau, duong, tao_luc) as (
        select lk.dich_id, 1, array[d.id, lk.dich_id], lk.tao_luc from public.ban_ghi_lien_ket lk
        where lk.nguon_id = d.id and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
        union all
        select lk.dich_id, c.sau + 1, c.duong || lk.dich_id, lk.tao_luc from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
        where c.sau < 4 and lk.dich_id <> all (c.duong) and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
      ), the as (select distinct on (id) id, sau, tao_luc from c order by id, sau)
      select coalesce(jsonb_agg(public.tom_tat_the(b.id) || jsonb_build_object('ngay_giao', b.ngay_giao, 'ngay_lap', b.ngay_lap,
               'da_tiep_nhan', b.tiep_nhan_luc is not null, 'sau', the.sau) order by the.sau, the.tao_luc), '[]') as the,
             coalesce(bool_or(b.ket_thuc_luc is null), false) as dang_chay,
             coalesce(bool_or(b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date), false) as tre,
             coalesce(sum((select count(*) from public.ban_ghi_viec v where v.ban_ghi_id = b.id and v.ps_nguon is not null and v.xong_luc is null
                           and public.co_quyen_ban_ghi(b.id, 'xem'))), 0)::int as ps,
             -- 284: việc chỉ đếm trên thẻ mình xem được; chặng và hạn theo thẻ Sản xuất / Lắp đặt trong chuỗi
             coalesce(sum(vc.xong), 0)::int as v_xong, coalesce(sum(vc.tong), 0)::int as v_tong,
             coalesce(bool_or(mm.ma = 'san_xuat'), false) as co_sx, coalesce(bool_or(mm.ma = 'ldvc'), false) as co_ld,
             coalesce(bool_or(mm.ma = 'san_xuat' and b.ket_thuc_luc is null), false) as sx_mo,
             coalesce(bool_or(mm.ma = 'ldvc' and b.ket_thuc_luc is null), false) as ld_mo,
             min(coalesce(b.ngay_xong_kh, coalesce(b.ngay_lap, d.ngay_lap) - 2)) filter (where mm.ma = 'san_xuat' and b.ket_thuc_luc is null) as han_sx,
             min(coalesce(b.ngay_lap, d.ngay_lap)) filter (where mm.ma = 'ldvc' and b.ket_thuc_luc is null) as han_ld,
             -- 287: mốc của 7 chặng
             coalesce(bool_or(mm.ma = 'san_xuat' and b.tiep_nhan_luc is not null), false) as sx_da_nhan,
             coalesce(bool_or(mm.ma = 'ldvc' and b.ket_thuc_luc is null and b.tiep_nhan_luc is not null and b.ngay_giao is not null), false) as ld_san,
             (array_agg(cc.ten order by the.sau, the.tao_luc) filter (where mm.ma = 'san_xuat'))[1] as xuong,
             (array_agg(cc.ten order by the.sau, the.tao_luc) filter (where mm.ma = 'ldvc'))[1] as doi_lap,
             min(b.tao_luc) filter (where mm.ma = 'san_xuat' and b.ket_thuc_luc is null) as sx_tao,
             min(b.tiep_nhan_luc) filter (where mm.ma = 'san_xuat') as sx_nhan,
             max(b.ket_thuc_luc) filter (where mm.ma = 'san_xuat') as sx_xong,
             min(b.tao_luc) filter (where mm.ma = 'ldvc' and b.ket_thuc_luc is null) as ld_tao,
             min(b.tiep_nhan_luc) filter (where mm.ma = 'ldvc' and b.ket_thuc_luc is null) as ld_nhan,
             max(b.ket_thuc_luc) filter (where mm.ma = 'ldvc') as ld_xong
      from the join public.ban_ghi b on b.id = the.id and b.da_xoa_luc is null
      join public.module mm on mm.id = b.module_id
      join public.cong_ty cc on cc.id = b.cong_ty_id
      left join lateral (select count(*) filter (where v.xong_luc is not null) as xong, count(*) as tong from public.ban_ghi_viec v
                         where v.ban_ghi_id = b.id and public.viec_dung_bo(v.ban_ghi_id, v.ma_chuan, v.ps_nguon)) vc on public.co_quyen_ban_ghi(b.id, 'xem')) t
    cross join lateral (select count(*) filter (where v.xong_luc is not null) as xong, count(*) as tong from public.ban_ghi_viec v
                        where v.ban_ghi_id = d.id and public.viec_dung_bo(v.ban_ghi_id, v.ma_chuan, v.ps_nguon)) dv
    cross join lateral (select case when t.ld_mo then 'ldvc' when t.sx_mo then 'san_xuat' when t.co_ld then 'xong'
                                    when not (t.dang_chay or d.ket_thuc_luc is null) then 'xong' when t.co_sx then 'ldvc' else 'crm' end as chang) c0
    cross join lateral (select c0.chang, case c0.chang when 'san_xuat' then t.han_sx when 'ldvc' then coalesce(t.han_ld, d.ngay_lap) end as han) k
    -- còn phải thu: hoá đơn chưa huỷ của deal trừ khoản đã thu (cùng cách tính tien_du_an 286) — chỉ ra cờ, và chỉ cho người xem được tiền của deal
    cross join lateral (select case
        when t.sx_mo then case when t.sx_da_nhan then 'san_xuat' else 'cho_xuong_nhan' end
        when t.ld_mo then case when t.ld_san then 'giao_lap' else 'cho_giao' end
        when t.co_ld then case when public.co_quyen_ban_ghi(d.id, 'xem_nhay_cam') and coalesce((
            select sum(ct.tong_tien) - coalesce(sum((select sum(kt.so_tien) from public.khoan_thu kt where kt.chung_tu_id = ct.id)), 0)
            from public.chung_tu ct where ct.ban_ghi_id = d.id and ct.loai = 'hoa_don' and ct.trang_thai <> 'huy'), 0) > 0 then 'cho_thu_tien' else 'xong' end
        when t.co_sx then 'cho_giao'
        when d.ket_thuc_luc is null or public.da_chot_de_ban_giao(d.id) then 'cho_ban_giao' else 'xong' end as chang7) c7) x);
end $$;

create function public.du_an_can_xu_ly(p_cong_ty uuid) returns jsonb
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
revoke execute on function public.du_an_can_xu_ly(uuid) from public, anon;
grant execute on function public.du_an_can_xu_ly(uuid) to authenticated;

commit;
