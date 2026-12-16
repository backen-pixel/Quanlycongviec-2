-- 288: TỔNG QUAN DỰ ÁN — SỐ CỦA TỪNG PHẦN ERP (docs/23 đợt T2: B1 Sản xuất · B2 Giao, lắp · B5 Phát sinh · A5 Lịch tổng).
--   tong_quan_erp(p_cong_ty): hàm MỚI, chỉ đọc. Gom theo DEAL của công ty (cùng bộ deal + chuỗi thẻ như ds_du_an 266 / 284: deal người xem
--   xem được, có thẻ liên kết; thẻ trong chuỗi đi qua cạnh tom_tat hoặc mình xem được; tối đa 4 cấp, 300 deal).
--   Trả { san_xuat, giao_lap, phat_sinh, lich[], can_xu_ly[] }:
--   · san_xuat: cho_nhan · dang_lam · tre (quá hạn đang chạy, cùng luật 284: ngay_xong_kh, trống thì ngày lắp − 2) · xong_tuan · phat_sinh_mo /
--       xuong_khac_mo (đơn con 274 còn mở) · xuong[] (từng xưởng: số thẻ theo cột, suc_lam, tai[] 14 ngày) · ds[] (thẻ còn mở + xong tuần này).
--   · giao_lap: lay_hom_nay · lay_ngay_mai · lap_tuan · cong_chan · cho_xuong ("Lắp đặt tạm", 279) · cho_nghiem_thu · doi[] (từng đội lắp) · ds[].
--   · phat_sinh: mo · qua_han · co_phi · loai[] — đếm trên đúng bộ việc của ds_phat_sinh(p_cong_ty) (trang /du-an/phat-sinh) nên hai nơi khớp số.
--   · lich[]: 35 ngày tới, mỗi ngày { ngay, xong_sx, lay_hang, lap, du_an[] } — số DỰ ÁN (deal), du_an = id các deal của ngày đó.
--   · can_xu_ly[]: dòng loại cong_giao_chan (so_ngay = số ngày tới ngày lấy hàng, âm = đã qua) và chua_du_7_ngay (so_ngay = số ngày thiếu),
--       hình dạng { loai, deal_id, tieu_de, phan, the_id, mo_duoc, nguoi, so_ngay } như du_an_can_xu_ly (287).
--   QUYỀN (không báo lỗi, phần thiếu quyền = null):
--   · Không có quyền xem CRM ở p_cong_ty (quản đốc xưởng, công ty khác, HST khác) → mọi phần null.
--   · Công ty TỰ dùng Sản xuất / Lắp đặt mà người xem không có quyền xem phần đó ở công ty → san_xuat / giao_lap null (số tương ứng trong lich null).
--   · Thẻ xưởng / đội lắp ở công ty khác: chỉ dùng thứ tom_tat_the đã lộ (cột, công ty, ngày giao / lắp, tiếp nhận, phụ trách) + ngày hoàn thiện SX
--     (284 đã lộ qua han_dang_chay). Không việc, không tệp, không tiền, không khách.
--   NỚI so với trước (ghi trong thân PR):
--   · Tải xưởng: người xem được deal đang đặt ở xưởng X biết SỐ ĐẾM theo ngày của mọi đơn xưởng X xếp xong trong 14 ngày tới và sức làm / ngày
--     của X — chỉ số, không tên đơn, không biết đơn của công ty nào.
--   · Cổng giao: người xem được deal biết thẻ Lắp đặt của deal đó có đang bị cổng giao hàng chặn hay không (có / không) — không lý do,
--     không tên đợt, không số tiền (trang_thai_cong trả lý do chỉ cho người xem được thẻ Lắp đặt — không đổi).
--   Không sửa hàm nào đang có. Không đụng 5 hàm chung, pham_vi_ban_ghi, ds_du_an, chi_tiet_du_an, tien_du_an. Hoàn tác: 288_tong_quan_erp_rollback.sql.
begin;

create function public.tong_quan_erp(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  v_t2 date := date_trunc('week', (now() at time zone 'Asia/Ho_Chi_Minh'))::date;   -- thứ Hai tuần này
  v_sx boolean; v_ld boolean;
  v_lay_gan constant int := 2;   -- shortcut: ngưỡng "cổng chặn, lấy hàng ≤ 2 ngày tới" ghi trong hàm; chuyển sang du_an_cau_hinh khi có bảng (docs/23 mục 4)
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if not public.co_quyen(p_cong_ty, 'crm.xem') then
    return jsonb_build_object('san_xuat', null, 'giao_lap', null, 'phat_sinh', null, 'lich', null, 'can_xu_ly', null);
  end if;
  select not exists (select 1 from public.cong_ty_module cm join public.module m on m.id = cm.module_id and m.ma = 'san_xuat' where cm.cong_ty_id = p_cong_ty)
           or public.co_quyen(p_cong_ty, 'san_xuat.xem'),
         not exists (select 1 from public.cong_ty_module cm join public.module m on m.id = cm.module_id and m.ma = 'ldvc' where cm.cong_ty_id = p_cong_ty)
           or public.co_quyen(p_cong_ty, 'ldvc.xem')
    into v_sx, v_ld;

  return (
    with recursive deal as materialized (
      select b.id, b.tieu_de, b.ngay_lap, coalesce(b.so_ngay_lap, 1) as so_ngay_lap
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
      left join public.module_buoc g on g.id = b.buoc_id
      where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and coalesce(g.loai, '') <> 'huy'
        and exists (select 1 from public.ban_ghi_lien_ket lk where lk.nguon_id = b.id)
        and public.co_quyen_ban_ghi(b.id, 'xem')
      order by b.cap_nhat_luc desc limit 300
    ), c(id, cha, deal_id, sau, duong, canh) as (
      select lk.dich_id, lk.nguon_id, d.id, 1, array[d.id, lk.dich_id], lk.canh_id from deal d join public.ban_ghi_lien_ket lk on lk.nguon_id = d.id
      where lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem')
      union all
      select lk.dich_id, lk.nguon_id, c.deal_id, c.sau + 1, c.duong || lk.dich_id, lk.canh_id from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
      where c.sau < 4 and lk.dich_id <> all (c.duong) and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
    ), t as materialized (
      -- mỗi thẻ Sản xuất / Lắp đặt của chuỗi một dòng (thẻ huỷ, đã xoá bỏ ra)
      select x.id, x.deal_id, d.tieu_de as deal, m.ma, b.cong_ty_id, ct.ten as cong_ty, g.ten as buoc, g.thu_tu, g.loai,
             b.ket_thuc_luc is null as mo, b.ket_thuc_luc, b.tiep_nhan_luc, b.ngay_giao, b.gio_giao, b.ngay_xong_kh,
             coalesce(b.ngay_lap, d.ngay_lap) as ngay_lap, coalesce(b.so_ngay_lap, d.so_ngay_lap) as so_ngay_lap,
             coalesce(b.ngay_xong_kh, coalesce(b.ngay_lap, d.ngay_lap) - 2) as han_sx,
             case when x.canh like 'tay:phat_sinh:%' then 'phat_sinh' when x.canh like 'tay:xuong_khac:%' then 'xuong_khac' end as kieu,
             nv.ho_ten as nguoi, public.co_quyen_ban_ghi(b.id, 'xem') as mo_duoc,
             -- cổng giao hàng (262) còn ở phía trước và deal chưa thu đủ đợt tới hạn — chỉ lấy có / không
             m.ma = 'ldvc' and b.ket_thuc_luc is null
               and exists (select 1 from public.module_buoc f where f.pipeline_id = g.pipeline_id and f.cong_giao_hang and f.dang_hoat_dong and f.thu_tu > g.thu_tu)
               and public.thieu_thanh_toan(b.id) is not null as cong_chan,
             -- Lắp đặt tạm (279): thẻ Lắp đặt lập sẵn, xưởng chưa bàn giao
             m.ma = 'ldvc' and b.ket_thuc_luc is null
               and exists (select 1 from public.ban_ghi s join public.module ms on ms.id = s.module_id and ms.ma = 'san_xuat' where s.id = x.cha)
               and not public.xuong_da_ban_giao(x.cha) as cho_xuong
      from (select distinct on (id) * from c order by id, sau) x
      join deal d on d.id = x.deal_id
      join public.ban_ghi b on b.id = x.id and b.da_xoa_luc is null
      join public.module m on m.id = b.module_id and m.ma in ('san_xuat', 'ldvc')
      join public.cong_ty ct on ct.id = b.cong_ty_id
      join public.module_buoc g on g.id = b.buoc_id and g.loai <> 'huy'
      left join public.nhan_vien nv on nv.id = b.phu_trach_id
    ), sx as (
      select t.*, t.mo and t.han_sx < v_nay as tre,
             t.loai = 'thang' and (t.ket_thuc_luc at time zone 'Asia/Ho_Chi_Minh')::date between v_t2 and v_t2 + 6 as xong_tuan
      from t where t.ma = 'san_xuat'
    ), ld as (
      -- shortcut: chưa có cờ "lắp xong" — coi là chờ nghiệm thu khi đã qua ngày lắp cuối mà thẻ Lắp đặt chưa kết thúc; đổi khi có cờ cột
      select t.*, t.mo and t.ngay_lap <= v_t2 + 6 and t.ngay_lap + t.so_ngay_lap - 1 >= v_t2 as lap_tuan,
             t.mo and not t.cho_xuong and t.ngay_lap + t.so_ngay_lap - 1 < v_nay as cho_nt
      from t where t.ma = 'ldvc'
    ), ps as materialized (
      select v from jsonb_array_elements(public.ds_phat_sinh(p_cong_ty)) v where not (v ->> 'xong')::boolean
    )
    select jsonb_build_object(
      'san_xuat', case when v_sx then
        (select jsonb_build_object('cho_nhan', count(*) filter (where mo and tiep_nhan_luc is null), 'dang_lam', count(*) filter (where mo and tiep_nhan_luc is not null),
           'tre', count(*) filter (where tre), 'xong_tuan', count(*) filter (where xong_tuan),
           'phat_sinh_mo', count(*) filter (where mo and kieu = 'phat_sinh'), 'xuong_khac_mo', count(*) filter (where mo and kieu = 'xuong_khac')) from sx)
        || jsonb_build_object(
          'xuong', (select coalesce(jsonb_agg(jsonb_build_object('cong_ty_id', k.cong_ty_id, 'cong_ty', k.cong_ty, 'cho_nhan', k.cho_nhan, 'dang_lam', k.dang_lam, 'tre', k.tre,
              'cot', (select jsonb_agg(jsonb_build_object('ten', q.buoc, 'so', q.so) order by q.thu_tu)
                      from (select buoc, min(thu_tu) as thu_tu, count(*) as so from sx where sx.cong_ty_id = k.cong_ty_id and sx.mo group by buoc) q),
              'suc_lam', (select cm.suc_lam_ngay from public.cong_ty_module cm join public.module m on m.id = cm.module_id and m.ma = 'san_xuat' where cm.cong_ty_id = k.cong_ty_id limit 1),
              -- tải 14 ngày: so = MỌI đơn của xưởng xếp xong ngày đó (như lịch Kế hoạch sản xuất 272) — chỉ số đếm; cua_minh = đơn thuộc dự án của công ty này
              'tai', (select jsonb_agg(jsonb_build_object('ngay', n.ngay,
                        'so', (select count(*) from public.ban_ghi b2 join public.module m2 on m2.id = b2.module_id and m2.ma = 'san_xuat'
                               join public.module_buoc g2 on g2.id = b2.buoc_id and g2.loai <> 'huy'
                               where b2.cong_ty_id = k.cong_ty_id and b2.da_xoa_luc is null and b2.ngay_xong_kh = n.ngay),
                        'cua_minh', (select count(*) from sx where sx.cong_ty_id = k.cong_ty_id and sx.ngay_xong_kh = n.ngay)) order by n.ngay)
                      from (select s::date as ngay from generate_series(v_nay::timestamp, (v_nay + 13)::timestamp, interval '1 day') s) n)) order by k.cong_ty), '[]')
            from (select cong_ty_id, cong_ty, count(*) filter (where tiep_nhan_luc is null) as cho_nhan, count(*) filter (where tiep_nhan_luc is not null) as dang_lam,
                         count(*) filter (where tre) as tre from sx where mo group by cong_ty_id, cong_ty) k),
          'ds', (select coalesce(jsonb_agg(q.j order by q.han_sx nulls last, q.deal), '[]') from (
              select han_sx, deal, jsonb_build_object('deal_id', deal_id, 'tieu_de', deal, 'the_id', id, 'mo_duoc', mo_duoc, 'cong_ty_id', cong_ty_id, 'cong_ty', cong_ty,
                'buoc', buoc, 'han', han_sx, 'da_tiep_nhan', tiep_nhan_luc is not null, 'tre', tre, 'xong', not mo, 'kieu', kieu, 'nguoi', nguoi) as j
              from sx where mo or xong_tuan order by han_sx nulls last limit 200) q)) end,
      'giao_lap', case when v_ld then
        (select jsonb_build_object('lay_hom_nay', count(*) filter (where mo and ngay_giao = v_nay), 'lay_ngay_mai', count(*) filter (where mo and ngay_giao = v_nay + 1),
           'lap_tuan', count(*) filter (where lap_tuan), 'cong_chan', count(*) filter (where cong_chan), 'cho_xuong', count(*) filter (where cho_xuong),
           'cho_nghiem_thu', count(*) filter (where cho_nt)) from ld)
        || jsonb_build_object(
          'doi', (select coalesce(jsonb_agg(jsonb_build_object('cong_ty_id', k.cong_ty_id, 'cong_ty', k.cong_ty, 'dang_mo', k.dang_mo, 'lay_2_ngay', k.lay_2_ngay, 'lap_tuan', k.lap_tuan,
              'cot', (select jsonb_agg(jsonb_build_object('ten', q.buoc, 'so', q.so) order by q.thu_tu)
                      from (select buoc, min(thu_tu) as thu_tu, count(*) as so from ld where ld.cong_ty_id = k.cong_ty_id and ld.mo group by buoc) q)) order by k.cong_ty), '[]')
            from (select cong_ty_id, cong_ty, count(*) as dang_mo, count(*) filter (where ngay_giao between v_nay and v_nay + 1) as lay_2_ngay,
                         count(*) filter (where lap_tuan) as lap_tuan from ld where mo group by cong_ty_id, cong_ty) k),
          'ds', (select coalesce(jsonb_agg(q.j order by q.ngay_giao nulls last, q.ngay_lap nulls last, q.deal), '[]') from (
              select ngay_giao, ngay_lap, deal, jsonb_build_object('deal_id', deal_id, 'tieu_de', deal, 'the_id', id, 'mo_duoc', mo_duoc, 'cong_ty_id', cong_ty_id, 'cong_ty', cong_ty,
                'buoc', buoc, 'ngay_giao', ngay_giao, 'gio_giao', to_char(gio_giao, 'HH24:MI'), 'ngay_lap', ngay_lap, 'so_ngay_lap', so_ngay_lap, 'lay_gan', coalesce(ngay_giao between v_nay and v_nay + 1, false), 'lap_tuan', lap_tuan,
                'cong_chan', cong_chan, 'cho_xuong', cho_xuong, 'cho_nghiem_thu', cho_nt, 'nguoi', nguoi) as j
              from ld where mo order by ngay_giao nulls last, ngay_lap nulls last limit 200) q)) end,
      -- phát sinh: đếm trên đúng bộ việc của trang Phát sinh dự án (ds_phat_sinh, 265 — chỉ việc trên thẻ người xem được xem); chỉ đếm, không tiền
      'phat_sinh', (select jsonb_build_object('mo', count(*), 'qua_han', count(*) filter (where (v ->> 'han')::date < v_nay),
                      'co_phi', count(*) filter (where (v ->> 'co_phi')::boolean),
                      'loai', coalesce((select jsonb_agg(jsonb_build_object('ten', l.ten, 'co_phi', l.co_phi, 'mo', l.mo, 'qua_han', l.qua_han) order by l.mo desc, l.ten)
                               from (select coalesce(v ->> 'ps_loai', 'Chưa phân loại') as ten, coalesce(bool_or((v ->> 'co_phi')::boolean), false) as co_phi, count(*) as mo,
                                            count(*) filter (where (v ->> 'han')::date < v_nay) as qua_han from ps group by 1) l), '[]')) from ps),
      'lich', (select jsonb_agg(jsonb_build_object('ngay', n.ngay, 'xong_sx', case when v_sx then a.xong_sx end, 'lay_hang', case when v_ld then a.lay_hang end,
                 'lap', case when v_ld then l.lap end, 'du_an', (select coalesce(jsonb_agg(distinct e), '[]') from unnest(case when v_sx then a.d_sx end || case when v_ld then a.d_lay || l.d_lap end) e)) order by n.ngay)
               from (select s::date as ngay from generate_series(v_nay::timestamp, (v_nay + 34)::timestamp, interval '1 day') s) n
               cross join lateral (select count(distinct deal_id) filter (where ma = 'san_xuat' and han_sx = n.ngay) as xong_sx,
                                          count(distinct deal_id) filter (where ma = 'ldvc' and ngay_giao = n.ngay) as lay_hang,
                                          coalesce(array_agg(deal_id) filter (where ma = 'san_xuat' and han_sx = n.ngay), '{}') as d_sx,
                                          coalesce(array_agg(deal_id) filter (where ma = 'ldvc' and ngay_giao = n.ngay), '{}') as d_lay
                                   from t where t.mo) a
               -- ngày lắp theo deal (lời hứa với khách), tính cả các ngày lắp nối tiếp; bỏ deal đã có thẻ Lắp đặt kết thúc
               cross join lateral (select count(*) as lap, coalesce(array_agg(d.id), '{}') as d_lap from deal d
                                   where n.ngay between d.ngay_lap and d.ngay_lap + d.so_ngay_lap - 1 and exists (select 1 from t where t.deal_id = d.id)
                                     and not exists (select 1 from t where t.deal_id = d.id and t.ma = 'ldvc' and not t.mo)) l),
      'can_xu_ly', (select coalesce(jsonb_agg(r.j order by r.thu, r.so_ngay, r.deal), '[]') from (
          select 1 as thu, ngay_giao - v_nay as so_ngay, deal, jsonb_build_object('loai', 'cong_giao_chan', 'deal_id', deal_id, 'tieu_de', deal, 'phan', 'ldvc', 'the_id', id,
            'mo_duoc', mo_duoc, 'nguoi', nguoi, 'so_ngay', ngay_giao - v_nay) as j
          from ld where v_ld and cong_chan and ngay_giao <= v_nay + v_lay_gan
          union all
          -- 280: từ lúc xưởng tiếp nhận (chưa nhận thì từ hôm nay) tới ngày lắp phải đủ 6 ngày; đơn con (phát sinh / xưởng khác) không xét
          select 2, -q.thieu, q.deal, jsonb_build_object('loai', 'chua_du_7_ngay', 'deal_id', q.deal_id, 'tieu_de', q.deal, 'phan', 'san_xuat', 'the_id', q.id,
            'mo_duoc', q.mo_duoc, 'nguoi', q.nguoi, 'so_ngay', q.thieu)
          from (select sx.*, 6 - (ngay_lap - coalesce((tiep_nhan_luc at time zone 'Asia/Ho_Chi_Minh')::date, v_nay)) as thieu from sx where v_sx and mo and kieu is null) q
          where q.thieu > 0) r)));
end $$;

revoke execute on function public.tong_quan_erp(uuid) from public, anon;
grant execute on function public.tong_quan_erp(uuid) to authenticated;

commit;
