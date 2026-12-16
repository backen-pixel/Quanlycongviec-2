-- 566: MỘT CÁCH TÍNH "ĐỢT CÒN THIẾU" CHO MỌI NƠI (soát 10/12 sau thử vai vòng 10: Kế toán C1, C2; Lắp đặt "565 chặn sai").
--   Trước: 8 nơi tự tính, cùng kiểu "tổng đã thu của deal trừ dần cho các đợt CÓ HẠN theo thứ tự hạn". Đợt không hạn (đợt nhập từ Excel
--   mặc định không hạn — dotCoc.js) bị bỏ khỏi phép trừ nhưng tiền thu cho nó vẫn được trừ → đợt có hạn đang nợ bị che:
--   deal như #413 (3 đợt không hạn đã thu 110 tr, đợt 6 tr quá hạn chưa thu): Phải thu xếp vào "Chưa có hạn", Tổng quan 0 đợt quá hạn,
--   không nhắc (482), Công nợ quá hạn 0, cọc lúc bàn giao không hỏi (490). coc_the_sx lấy đợt "sớm nhất theo hạn" làm cọc (đợt không
--   hạn xếp cuối) → báo "Đã thu cọc" sai.
--   Sửa (người dùng chọn 10/12 "Trừ dần theo thứ tự", KHÔNG đổi cách ghi sổ G6 đang TRÌNH anh Hùng): giữ "tổng đã thu của deal trừ dần",
--   chỉ đổi thứ tự trừ từ HẠN sang THỨ TỰ ĐỢT (thu_tu) và tính MỌI đợt kể cả không hạn. Đợt không hạn vẫn không bao giờ "quá hạn" / "tới
--   hạn" (K1 tính theo ngày giao: TRÌNH). Khoản thu gắn đợt (khoan_thu.dot_id) chưa dùng để phân bổ (đó là G6).
--   · dot_con_thieu(deal): mỗi đợt + phần còn thiếu. Hàm nội bộ, không ai gọi thẳng.
--   · Dùng ở: thieu_thanh_toan (cổng giao hàng, thay thân 565), coc_chua_thu (490), dot_qua_han_chua_thu + tien_cac_du_an + ds_han_sap_toi
--     (482), ds_chung_tu (533), coc_the_sx (536), ke_toan_phai_thu (561). Phía web: lib/dotCoc.js dotQuaHan cùng cách.
--   Thay 565 cho cổng: 565 tính đợt không hạn đứng trước đợt tới hạn cuối — ra cùng kết quả cho #413, nhưng câu báo nay luôn chỉ đợt có
--   hạn đang thiếu. Chỉ SIẾT, không nới quyền ai, không đổi ai thấy gì. Không đụng 5 hàm chung, gop_doi_tac, ghi sổ khoản thu.
--   Hoàn tác: 566_dot_con_thieu_chung_rollback.sql.
begin;

-- Phần còn thiếu của từng đợt: tổng đã thu trên chứng từ chưa huỷ của deal trừ dần theo thứ tự đợt (thu_tu), mọi đợt kể cả không hạn.
create function public.dot_con_thieu(p_deal uuid)
returns table (dot_id uuid, thu_tu int, ten text, han date, so_tien numeric, thieu numeric)
language sql stable security definer set search_path = '' as $$
  with tt as (select coalesce(sum(k.so_tien), 0) thu from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id
              where c.ban_ghi_id = p_deal and c.trang_thai <> 'huy')
  select d.id, d.thu_tu, d.ten, d.han, d.so_tien,
         least(d.so_tien, greatest(sum(d.so_tien) over (order by d.thu_tu, d.id) - tt.thu, 0))
  from public.ban_ghi_dot_tt d cross join tt where d.ban_ghi_id = p_deal
$$;
revoke execute on function public.dot_con_thieu(uuid) from public, anon, authenticated;

-- Cổng giao hàng (thân 565): đợt có hạn ≤ max(hôm nay, ngày giao) còn thiếu → chặn, nêu đợt hạn sớm nhất.
create or replace function public.thieu_thanh_toan(p_id uuid) returns text
language plpgsql stable security definer set search_path to '' as $function$
declare v_deal uuid; r record;
        v_hom date := greatest((now() at time zone 'Asia/Ho_Chi_Minh')::date, (select ngay_giao from public.ban_ghi where id = p_id));
begin
  v_deal := public.the_deal_goc(p_id);
  if v_deal is null then return 'không tìm thấy deal gốc để kiểm thanh toán'; end if;
  if not exists (select 1 from public.ban_ghi_dot_tt where ban_ghi_id = v_deal) then return 'deal chưa có lịch thanh toán (đợt cọc)'; end if;
  select f.ten, f.han into r from public.dot_con_thieu(v_deal) f where f.han <= v_hom and f.thieu > 0 order by f.han, f.thu_tu limit 1;
  if found then return format('đợt "%s" (hạn %s) chưa thu đủ', r.ten, to_char(r.han, 'DD/MM/YYYY')); end if;
  return null;
end $function$;
revoke execute on function public.thieu_thanh_toan(uuid) from public, anon, authenticated;

-- Cọc khi bàn giao Sản xuất (thân 490): như cổng, so với hôm nay.
create or replace function public.coc_chua_thu(p_deal uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare r record;
begin
  select f.ten, f.han into r from public.dot_con_thieu(p_deal) f
  where f.han <= (now() at time zone 'Asia/Ho_Chi_Minh')::date and f.thieu > 0 order by f.han, f.thu_tu limit 1;
  if found then return format('đợt "%s" (hạn %s) chưa thu đủ', r.ten, to_char(r.han, 'DD/MM/YYYY')); end if;
  return null;
end $$;

-- Thợ nhắc đợt quá hạn (thân 482).
create or replace function public.dot_qua_han_chua_thu() returns table (dot_id uuid, deal_id uuid, ten text, han date, da_nhac date, da_bao_ql date)
language sql stable security definer set search_path = '' as $$
  with dl as (
    select b.id
    from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
    where b.da_xoa_luc is null and not exists (select 1 from public.module_buoc g where g.id = b.buoc_id and g.loai = 'huy')
      and exists (select 1 from public.ban_ghi_dot_tt d where d.ban_ghi_id = b.id and d.han < (now() at time zone 'Asia/Ho_Chi_Minh')::date)
  )
  select d.id, d.ban_ghi_id, d.ten, d.han, d.da_nhac, d.da_bao_ql
  from dl cross join lateral public.dot_con_thieu(dl.id) f join public.ban_ghi_dot_tt d on d.id = f.dot_id
  where f.han < (now() at time zone 'Asia/Ho_Chi_Minh')::date and f.thieu > 0
$$;

-- Tiền các dự án (thân 482): chỉ thay CTE dot.
create or replace function public.tien_cac_du_an(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  -- shortcut: hai ngưỡng ghi trong hàm; chuyển sang bảng cấu hình du_an_cau_hinh khi có (docs/23 mục 4)
  v_sap_han constant int := 7; v_cho_thu constant int := 3;
begin
  if not coalesce(public.co_quyen(p_cong_ty, 'crm.xem_nhay_cam'), false) then return null; end if;
  return (
    with da as (
      select b.id, b.tieu_de, b.phu_trach_id, t.dt, t.thu, k.lap_xong_luc
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
      left join public.module_buoc g on g.id = b.buoc_id
      cross join lateral (
        with recursive c(id, sau) as (
          select b.id, 0
          union all
          select x.id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
          join public.ban_ghi x on x.id = lk.dich_id and x.da_xoa_luc is null and x.he_sinh_thai_id = b.he_sinh_thai_id
          join public.module mx on mx.id = x.module_id and mx.ma in ('san_xuat', 'ldvc')
          where c.sau < 4)
        select count(*) so_the, coalesce(bool_or(x.ket_thuc_luc is null), false) con_mo,
               case when bool_or(mx.ma = 'ldvc') and not bool_or(mx.ma = 'ldvc' and x.ket_thuc_luc is null)
                    then max(x.ket_thuc_luc) filter (where mx.ma = 'ldvc' and gx.loai = 'thang') end lap_xong_luc
        from c join public.ban_ghi x on x.id = c.id join public.module mx on mx.id = x.module_id
        left join public.module_buoc gx on gx.id = x.buoc_id where c.sau > 0) k
      cross join lateral (
        select sum(c.tong_tien) dt, coalesce(sum((select sum(kt.so_tien) from public.khoan_thu kt where kt.chung_tu_id = c.id)), 0) thu
        from public.chung_tu c where c.ban_ghi_id = b.id and c.loai = 'hoa_don' and c.trang_thai <> 'huy') t
      where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and coalesce(g.loai, '') <> 'huy'
        and public.co_quyen_ban_ghi(b.id, 'xem_nhay_cam')
        and (k.so_the > 0 or t.dt is not null)   -- 482: deal chưa bàn giao xưởng mà đã có hoá đơn cũng là dự án cần theo dõi tiền
        and (b.ket_thuc_luc is null or k.con_mo or t.dt > t.thu)
    ), dot as (   -- 566: phần còn thiếu theo thứ tự đợt (dot_con_thieu), chỉ đợt có hạn
      select da.id deal_id, da.tieu_de, da.phu_trach_id, f.ten, f.han, f.so_tien, f.thieu con_thieu
      from da cross join lateral public.dot_con_thieu(da.id) f where f.han is not null
    ), lx as (
      select id deal_id, tieu_de, phu_trach_id, (v_nay - (lap_xong_luc at time zone 'Asia/Ho_Chi_Minh')::date) so_ngay
      from da where lap_xong_luc is not null and dt > thu
    ), viec as (   -- so_ngay: số ngày quá hạn của đợt / số ngày từ lúc lắp xong
      select 'dot_qua_han' loai, deal_id, tieu_de, phu_trach_id, v_nay - han so_ngay, ten ghi_chu from dot where han < v_nay and con_thieu > 0
      union all
      select 'lap_xong_chua_thu', deal_id, tieu_de, phu_trach_id, so_ngay, null from lx where so_ngay > v_cho_thu
    )
    select jsonb_build_object(
      'so_du_an', (select count(*) from da), 'so_chua_hoa_don', (select count(*) from da where dt is null),
      'doanh_thu', (select sum(dt) from da), 'da_thu', (select coalesce(sum(thu), 0) from da), 'con_phai_thu', (select sum(dt - thu) from da),
      'dot_qua_han', (select count(*) from dot where han < v_nay and con_thieu > 0),
      'tien_qua_han', (select coalesce(sum(con_thieu), 0) from dot where han < v_nay and con_thieu > 0),
      'lap_xong_chua_thu', (select count(*) from lx),
      'ds_dot_sap_han', coalesce((select jsonb_agg(jsonb_build_object('deal_id', x.deal_id, 'tieu_de', x.tieu_de, 'dot', x.ten, 'han', x.han,
          'so_tien', x.so_tien, 'con_thieu', x.con_thieu) order by x.han, x.deal_id)
          from (select * from dot where han between v_nay and v_nay + v_sap_han and con_thieu > 0 order by han, deal_id limit 20) x), '[]'),
      'can_xu_ly', coalesce((select jsonb_agg(jsonb_build_object('loai', x.loai, 'deal_id', x.deal_id, 'tieu_de', x.tieu_de, 'phan', 'tien',
          'the_id', x.deal_id, 'mo_duoc', public.co_quyen_ban_ghi(x.deal_id, 'xem'),
          'nguoi', (select ho_ten from public.nhan_vien where id = x.phu_trach_id), 'so_ngay', x.so_ngay, 'ghi_chu', x.ghi_chu)
          order by x.so_ngay desc, x.deal_id)
          from (select * from viec order by so_ngay desc, deal_id limit 50) x), '[]')));
end $$;

-- Trang Hạn (thân 482): chỉ thay CTE dot và điều kiện mốc đợt.
create or replace function public.ds_han_sap_toi(p_cong_ty uuid, p_sap int default 7)
returns table (loai text, phan text, ban_ghi_id uuid, so int, ten text, noi_dung text, ngay date, gio text, phu_trach text, cua_toi boolean)
language plpgsql stable security definer set search_path to '' as $function$
declare v_toi uuid := public.toi(); v_den date := (now() at time zone 'Asia/Ho_Chi_Minh')::date + p_sap;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if p_sap is null or p_sap not between 0 and 60 then raise exception 'Số ngày sắp tới từ 0 đến 60'; end if;
  return query
  with the as (
    select b.*, m.ma, nv.ho_ten as pt,
           (b.phu_trach_id = v_toi or exists (select 1 from public.ban_ghi_nguoi g where g.ban_ghi_id = b.id and g.nhan_vien_id = v_toi)) as cua_toi
    from public.ban_ghi b join public.module m on m.id = b.module_id left join public.nhan_vien nv on nv.id = b.phu_trach_id
    where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and m.ma in ('crm', 'san_xuat', 'ldvc')
      and ((b.ket_thuc_luc is null and (b.han_chot <= v_den or (m.ma = 'ldvc' and (b.ngay_giao <= v_den or b.ngay_lap <= v_den))))
           or (m.ma = 'crm' and exists (select 1 from public.han_chot_khach k where k.ban_ghi_id = b.id and k.xong_luc is null and k.han <= v_den))
           or (m.ma = 'crm' and exists (select 1 from public.ban_ghi_dot_tt d where d.ban_ghi_id = b.id and d.han <= v_den)))
      and public.co_quyen_ban_ghi(b.id, 'xem')),
  dot as (   -- 566: đợt có hạn còn thiếu theo thứ tự đợt (dot_con_thieu); deal ở cột huỷ không nhắc
    select t.id, f.ten, f.han, f.thieu
    from the t cross join lateral public.dot_con_thieu(t.id) f
    where t.ma = 'crm' and f.han is not null and public.co_quyen_ban_ghi(t.id, 'xem_nhay_cam')
      and not exists (select 1 from public.module_buoc g where g.id = t.buoc_id and g.loai = 'huy'))
  select x.* from (
    select 'han_the'::text, t.ma, t.id, t.so, t.tieu_de, null::text, t.han_chot, to_char(t.han_gio, 'HH24:MI'), t.pt, t.cua_toi
    from the t where t.ket_thuc_luc is null and t.han_chot <= v_den
    union all
    select 'lay_hang', t.ma, t.id, t.so, t.tieu_de, null, t.ngay_giao, null, t.pt, t.cua_toi from the t where t.ma = 'ldvc' and t.ket_thuc_luc is null and t.ngay_giao <= v_den
    union all
    select 'ngay_lap', t.ma, t.id, t.so, t.tieu_de, null, t.ngay_lap, null, t.pt, t.cua_toi from the t where t.ma = 'ldvc' and t.ket_thuc_luc is null and t.ngay_lap <= v_den
    union all
    select 'han_khach', t.ma, t.id, t.so, t.tieu_de, k.noi_dung, k.han, null, t.pt, t.cua_toi
    from the t join public.han_chot_khach k on k.ban_ghi_id = t.id where t.ma = 'crm' and k.xong_luc is null and k.han <= v_den
    union all
    select 'dot_tt', t.ma, t.id, t.so, t.tieu_de, d.ten, d.han, null, t.pt, t.cua_toi
    from dot d join the t on t.id = d.id where d.han <= v_den and d.thieu > 0
  ) x(loai, phan, ban_ghi_id, so, ten, noi_dung, ngay, gio, phu_trach, cua_toi)
  order by x.ngay, x.so
  limit 500;
end $function$;

-- Công nợ (thân 533): chỉ thay lateral dt (hạn đợt chưa thu đủ sớm nhất, phần đợt đã quá hạn chưa thu).
CREATE OR REPLACE FUNCTION public.ds_chung_tu(p_cong_ty uuid, p_loai text, p_loc jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_tim text := lower(nullif(trim(p_loc ->> 'tim'), ''));
begin
  if p_loai not in ('bao_gia', 'don_hang', 'hoa_don') then raise exception 'Loại chứng từ không hợp lệ'; end if;
  select coalesce(jsonb_agg(x order by x ->> 'ngay' desc, x ->> 'ma' desc), '[]') into v from (
    select jsonb_build_object('id', c.id, 'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'trang_thai', c.trang_thai, 'ngay', c.ngay, 'han', c.han, 'het_han', public.bao_gia_het_han(c.loai, c.trang_thai, c.han),
        'tong_tien', c.tong_tien, 'da_thu', t.thu, 'con_no', case when c.loai = 'hoa_don' and c.trang_thai <> 'huy' then c.tong_tien - t.thu end,
        'ban_ghi_id', b.id, 'the_so', b.so, 'tieu_de', b.tieu_de, 'module', m.ma, 'khach', d.ten, 'phu_trach', nv.ho_ten,
        -- 533: nhãn đảo (493) + hạn / số quá hạn theo đợt của deal (566: trừ dần theo thứ tự đợt, dot_con_thieu)
        'dao', case when exists (select 1 from public.ban_ghi_phat_sinh p where p.hoa_don_id = c.id and p.dao_id is not null) then 'dao'
                    when exists (select 1 from public.ban_ghi_phat_sinh p join public.ban_ghi_phat_sinh g on g.dao_id = p.id where p.hoa_don_id = c.id) then 'bi_dao' end,
        'dot_han', case when c.loai = 'hoa_don' then dt.han end, 'dot_qua_han', case when c.loai = 'hoa_don' then dt.qua end) x
    from public.chung_tu c
    join public.ban_ghi b on b.id = c.ban_ghi_id
    join public.module m on m.id = b.module_id
    left join public.doi_tac d on d.id = b.doi_tac_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    cross join lateral (select coalesce(sum(k.so_tien), 0) thu from public.khoan_thu k where k.chung_tu_id = c.id) t
    -- 566: đợt của deal — hạn đợt có hạn còn thiếu sớm nhất; tổng phần thiếu của các đợt đã quá hạn
    cross join lateral (
      select min(f.han) filter (where f.thieu > 0) han,
             coalesce(sum(f.thieu) filter (where f.han < (now() at time zone 'Asia/Ho_Chi_Minh')::date), 0) qua
      from public.dot_con_thieu(b.id) f) dt
    where c.cong_ty_id = p_cong_ty and c.loai = p_loai
      and (nullif(p_loc ->> 'trang_thai', '') is null or c.trang_thai = p_loc ->> 'trang_thai')
      and (nullif(p_loc ->> 'tu', '') is null or c.ngay >= (p_loc ->> 'tu')::date)
      and (nullif(p_loc ->> 'den', '') is null or c.ngay <= (p_loc ->> 'den')::date)
      and (coalesce((p_loc ->> 'het_han')::boolean, false) = false or public.bao_gia_het_han(c.loai, c.trang_thai, c.han))
      and (coalesce((p_loc ->> 'con_no')::boolean, false) = false or (c.trang_thai <> 'huy' and c.tong_tien <> t.thu))
      and (v_tim is null or lower(public.ma_chung_tu(c.loai, c.so, c.phien_ban)) like '%' || v_tim || '%'
           or lower(b.tieu_de) like '%' || v_tim || '%' or lower(coalesce(d.ten, '')) like '%' || v_tim || '%')
      and public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
    order by c.ngay desc limit 1000) s;
  if jsonb_array_length(v) > 0 then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'chung_tu', 'ds:' || p_loai, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return v;
end $function$;

-- Cọc trên thẻ Sản xuất (thân 536): cọc = đợt đầu theo thứ tự đợt (trước: đợt có hạn sớm nhất, đợt không hạn bị xếp cuối).
create or replace function public.coc_the_sx(p_sx uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare s public.ban_ghi; d public.ban_ghi; v_thieu numeric;
begin
  select * into s from public.ban_ghi where id = p_sx;
  if not found or not public.co_quyen_ban_ghi(p_sx, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  if (select ma from public.module where id = s.module_id) <> 'san_xuat' then return null; end if;
  select * into d from public.ban_ghi where id = public.the_deal_goc(p_sx);
  if not found or d.cong_ty_id is distinct from s.cong_ty_id then return null; end if;
  select f.thieu into v_thieu from public.dot_con_thieu(d.id) f order by f.thu_tu, f.dot_id limit 1;
  if v_thieu is null then return null; end if;
  return case when v_thieu = 0 then 'da_thu' else 'chua_thu' end;
end $$;

-- Phải thu theo tuổi nợ (thân 561): chỉ thay CTE dot.
create or replace function public.ke_toan_phai_thu(p_cong_ty uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  with d as (
    select b.id, b.so, b.tieu_de, b.doi_tac_id, b.phu_trach_id, t.dt, t.thu, t.dt - t.thu con_no
    from public.ban_ghi b
    join public.module m on m.id = b.module_id and m.ma = 'crm'
    cross join lateral (
      select sum(c.tong_tien) dt, coalesce(sum((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id)), 0) thu
      from public.chung_tu c where c.ban_ghi_id = b.id and c.loai = 'hoa_don' and c.trang_thai <> 'huy') t
    where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and t.dt is not null and t.dt <> t.thu
      and public.co_quyen_ban_ghi(b.id, 'xem_nhay_cam')
  ), dot as (   -- 566: phần còn thiếu của đợt có hạn, trừ dần theo thứ tự đợt (dot_con_thieu)
    select d.id deal_id, f.han, f.thu_tu, f.thieu
    from d cross join lateral public.dot_con_thieu(d.id) f where f.han is not null
  ), lay as (   -- chỉ tới số còn nợ thật, đợt cũ trước
    select dot.deal_id, dot.han,
           greatest(least(dot.thieu, d.con_no - (sum(dot.thieu) over (partition by dot.deal_id order by dot.han, dot.thu_tu) - dot.thieu)), 0) so
    from dot join d on d.id = dot.deal_id where d.con_no > 0
  ), tuoi as (
    select deal_id,
      coalesce(sum(so) filter (where han >= v_nay), 0) chua_toi_han,
      coalesce(sum(so) filter (where v_nay - han between 1 and 30), 0) d1_30,
      coalesce(sum(so) filter (where v_nay - han between 31 and 60), 0) d31_60,
      coalesce(sum(so) filter (where v_nay - han between 61 and 90), 0) d61_90,
      coalesce(sum(so) filter (where v_nay - han > 90), 0) tren_90,
      coalesce(sum(so), 0) co_han,
      min(han) filter (where han < v_nay and so > 0) han_qua_cu
    from lay group by deal_id
  )
  select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'so', d.so, 'tieu_de', d.tieu_de, 'khach_id', d.doi_tac_id, 'khach', dt.ten,
           'phu_trach', nv.ho_ten, 'tong_hoa_don', d.dt, 'da_thu', d.thu, 'con_no', d.con_no,
           'chua_toi_han', coalesce(t.chua_toi_han, 0), 'd1_30', coalesce(t.d1_30, 0), 'd31_60', coalesce(t.d31_60, 0),
           'd61_90', coalesce(t.d61_90, 0), 'tren_90', coalesce(t.tren_90, 0),
           'chua_co_han', greatest(d.con_no - coalesce(t.co_han, 0), 0),
           'han_qua_cu', t.han_qua_cu, 'so_ngay_qua', v_nay - t.han_qua_cu)
         order by d.con_no desc, d.so), '[]')
    into v
  from (select * from d order by con_no desc limit 1000) d
  left join tuoi t on t.deal_id = d.id
  left join public.doi_tac dt on dt.id = d.doi_tac_id
  left join public.nhan_vien nv on nv.id = d.phu_trach_id;
  if jsonb_array_length(v) > 0 then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'chung_tu', 'ke_toan:phai_thu', 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return v;
end $$;

insert into public.schema_migrations (ten) values ('566_dot_con_thieu_chung');
commit;
