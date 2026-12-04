-- 482: TIỀN KHÔNG CÒN VÔ HÌNH — NHẮC ĐỢT THANH TOÁN QUÁ HẠN, TỔNG QUAN VÀ TRANG HẠN TÍNH MỌI DEAL CÓ HOÁ ĐƠN (bai-hoc.md 5.1 #4; ca 10, H10).
--   1. nhac_dot_qua_han() — thợ chạy nền (service_role, gọi cùng lượt nhac_han_crm). Đợt có hạn < hôm nay chưa thu đủ (cách tính như cổng
--      giao hàng / Tổng quan 290: tổng đã thu của deal trừ dần theo thứ tự hạn) của deal chưa xoá, không ở cột huỷ:
--        · báo Sale phụ trách deal một lần cho mỗi hạn (ban_ghi_dot_tt.da_nhac; dời hạn thì nhắc lại);
--        · quá hạn > 7 ngày (hoặc deal không có phụ trách) → báo người chốt tiền của công ty (bao_nguoi_chot_tien 481), một lần mỗi hạn
--          (da_bao_ql). Tin chỉ tên deal + tên đợt + ngày hạn, KHÔNG số tiền. Chữ "quá hạn" → tin gấp (440).
--   2. tien_cac_du_an (thân 290): dự án = deal đã có thẻ Sản xuất / Lắp đặt HOẶC đã có hoá đơn chưa huỷ. Trước đây deal cọc rồi im lặng
--      (chưa bàn giao xưởng) không có trong khối Tiền / "Cần xử lý" dù đợt quá hạn. Quyền như cũ (xem_nhay_cam từng deal).
--   3. ds_han_sap_toi (thân 445): thêm mốc loai = 'dot_tt' — đợt chưa thu đủ có hạn ≤ hôm nay + p_sap; CHỈ deal người gọi có
--      "xem_nhay_cam" (người chỉ xem thẻ không thấy lịch thanh toán). noi_dung = tên đợt, không số tiền.
--   Công nợ (ds_chung_tu) đã lấy mọi hoá đơn còn nợ — không sửa. Không nới quyền. Không sửa nhac_han_crm, 5 hàm chung.
--   shortcut: ngưỡng 7 ngày ghi trong hàm, chuyển sang cấu hình công ty khi anh Hùng chốt ngưỡng nhắc nợ (bai-hoc 5.2 J).
--   Hoàn tác: 482_nhac_dot_qua_han_rollback.sql.
begin;

alter table public.ban_ghi_dot_tt add column da_nhac date, add column da_bao_ql date;

-- Đợt quá hạn chưa thu đủ của các deal còn chạy (nội bộ, dùng chung cho thợ nhắc).
create function public.dot_qua_han_chua_thu() returns table (dot_id uuid, deal_id uuid, ten text, han date, da_nhac date, da_bao_ql date)
language sql stable security definer set search_path = '' as $$
  with dl as (
    select b.id, coalesce((select sum(k.so_tien) from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id
                           where c.ban_ghi_id = b.id and c.trang_thai <> 'huy'), 0) thu
    from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
    where b.da_xoa_luc is null and not exists (select 1 from public.module_buoc g where g.id = b.buoc_id and g.loai = 'huy')
      and exists (select 1 from public.ban_ghi_dot_tt d where d.ban_ghi_id = b.id and d.han < (now() at time zone 'Asia/Ho_Chi_Minh')::date)
  ), x as (
    select d.*, dl.thu, sum(d.so_tien) over (partition by d.ban_ghi_id order by d.han, d.thu_tu) luy_ke
    from dl join public.ban_ghi_dot_tt d on d.ban_ghi_id = dl.id where d.han is not null
  )
  select x.id, x.ban_ghi_id, x.ten, x.han, x.da_nhac, x.da_bao_ql from x
  where x.han < (now() at time zone 'Asia/Ho_Chi_Minh')::date and x.luy_ke > x.thu
$$;

create function public.nhac_dot_qua_han() returns int
language plpgsql security definer set search_path = '' as $$
declare v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_so int := 0; r record; d public.ban_ghi; v_tin text;
  -- shortcut: ngưỡng báo người chốt tiền cố định 7 ngày, chuyển sang cấu hình khi có luật nhắc nợ
  v_ql constant int := 7;
begin
  for r in select * from public.dot_qua_han_chua_thu() order by han loop
    select * into d from public.ban_ghi where id = r.deal_id;
    v_tin := 'Đợt thanh toán "' || r.ten || '" của ' || public.nhan_ban_ghi(d) || ' quá hạn ' || to_char(r.han, 'DD/MM/YYYY');
    if d.phu_trach_id is not null and r.da_nhac is distinct from r.han then
      perform public.gui_thong_bao(d.he_sinh_thai_id, d.phu_trach_id, v_tin || ', chưa thu đủ. Nhắc khách hoặc ghi khoản thu nếu khách đã trả.', d.id);
      update public.ban_ghi_dot_tt set da_nhac = r.han where id = r.dot_id;
      v_so := v_so + 1;
    end if;
    if (d.phu_trach_id is null or r.han < v_hom - v_ql) and r.da_bao_ql is distinct from r.han then
      perform public.bao_nguoi_chot_tien(d, v_tin || case when d.phu_trach_id is null then ', chưa thu đủ — deal chưa có người phụ trách.'
        else ' hơn ' || v_ql || ' ngày, chưa thu đủ.' end, false);
      update public.ban_ghi_dot_tt set da_bao_ql = r.han where id = r.dot_id;
      v_so := v_so + 1;
    end if;
  end loop;
  return v_so;
end $$;
revoke execute on function public.dot_qua_han_chua_thu(), public.nhac_dot_qua_han() from public, anon, authenticated;
grant execute on function public.nhac_dot_qua_han() to service_role;

-- ── 2. Khối Tiền Tổng quan (thân 290; 482: dự án gồm deal đã có hoá đơn) ──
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
    ), dot as (
      select da.id deal_id, da.tieu_de, da.phu_trach_id, d.ten, d.han, d.so_tien,
             least(d.so_tien, greatest(sum(d.so_tien) over (partition by d.ban_ghi_id order by d.han, d.thu_tu) - da.thu, 0)) con_thieu
      from da join public.ban_ghi_dot_tt d on d.ban_ghi_id = da.id where d.han is not null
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
revoke execute on function public.tien_cac_du_an(uuid) from public, anon;
grant execute on function public.tien_cac_du_an(uuid) to authenticated;

-- ── 3. Trang Hạn (thân 445; 482: mốc đợt thanh toán chưa thu đủ, chỉ deal người gọi xem được tiền) ──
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
  dot as (   -- 482: đợt chưa thu đủ (trừ dần đã thu theo thứ tự hạn, như cổng giao hàng); deal ở cột huỷ không nhắc
    select t.id, d.ten, d.han, sum(d.so_tien) over (partition by d.ban_ghi_id order by d.han, d.thu_tu) luy_ke,
           coalesce((select sum(k.so_tien) from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id
                     where c.ban_ghi_id = t.id and c.trang_thai <> 'huy'), 0) thu
    from the t join public.ban_ghi_dot_tt d on d.ban_ghi_id = t.id
    where t.ma = 'crm' and d.han is not null and public.co_quyen_ban_ghi(t.id, 'xem_nhay_cam')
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
    from dot d join the t on t.id = d.id where d.han <= v_den and d.luy_ke > d.thu
  ) x(loai, phan, ban_ghi_id, so, ten, noi_dung, ngay, gio, phu_trach, cua_toi)
  order by x.ngay, x.so
  limit 500;
end $function$;
revoke execute on function public.ds_han_sap_toi(uuid, int) from public, anon;
grant execute on function public.ds_han_sap_toi(uuid, int) to authenticated;

insert into public.schema_migrations (ten) values ('482_nhac_dot_qua_han');

commit;
