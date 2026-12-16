-- 284: DỰ BÁO DỰ ÁN (docs/22 P1) — ds_du_an trả thêm cho mỗi dự án, GIỮ nguyên chữ ký và mọi khoá cũ (266):
--   · tien_do {xong, tong} (L6): việc đã xong / tổng việc của deal + các thẻ trong chuỗi MÀ NGƯỜI XEM ĐƯỢC XEM (co_quyen_ban_ghi 'xem');
--       thẻ chỉ có tóm tắt không tính. Cùng bộ việc mà tab Công việc của thẻ đang hiện (viec_dung_bo, 253) — một công thức, không theo vị trí cột.
--   · chang: chặng đang chạy — 'ldvc' (còn thẻ Lắp đặt mở, hoặc Sản xuất xong mà chưa có thẻ Lắp đặt) · 'san_xuat' (còn thẻ Sản xuất mở)
--       · 'xong' (mọi thẻ Lắp đặt đã xong, hoặc dự án không còn gì mở) · 'crm' (còn mở nhưng chưa có thẻ Sản xuất / Lắp đặt nào).
--   · han_dang_chay (L4): đang sản xuất → ngay_xong_kh của thẻ SX còn mở (trống thì ngày lắp − 2; nhiều thẻ lấy ngày sớm nhất);
--       đang giao, lắp → ngày lắp (thẻ Lắp đặt còn mở, trống thì ngày lắp của deal).
--   · du_bao (L5): 'tre' (đã qua hạn đang chạy) · 'nguy_co' (còn ≤ 3 ngày) · 'dung' · 'chua_han' (nhóm riêng, KHÔNG tính là đúng tiến độ);
--       chặng 'xong' thì null. so_ngay: số ngày trễ ('tre') hoặc số ngày còn lại ('nguy_co', 'dung').
--   Không cấp thêm quyền xem: chặng / hạn chỉ dùng thứ tóm tắt đã lộ (giai đoạn, ngày lắp) và ngày hoàn thiện SX — deal đã thấy qua lịch hẹn (280).
--   Không có tiền. Không đụng 5 hàm chung, pham_vi_ban_ghi. Hoàn tác: 284_du_an_du_bao_rollback.sql (trả thân 266).
begin;

create or replace function public.ds_du_an(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  v_nguy_co constant int := 3;   -- shortcut: ngưỡng "nguy cơ" ghi trong hàm; chuyển sang bảng cấu hình khi anh chốt nơi đặt (docs/22 mục 4.2)
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(x.j order by x.dang_chay desc, x.tre desc, x.ngay_lap nulls last, x.so desc), '[]') from (
    select d.so, d.ngay_lap, (t.dang_chay or d.ket_thuc_luc is null) as dang_chay, (t.tre or d.qua_han) as tre,
      public.tom_tat_the(d.id) || jsonb_build_object('khach', dt.ten, 'ngay_lap', d.ngay_lap, 'dang_chay', t.dang_chay or d.ket_thuc_luc is null,
        'tre', t.tre or d.qua_han, 'the', t.the, 'phat_sinh_mo', t.ps + (select count(*) from public.ban_ghi_viec v where v.ban_ghi_id = d.id and v.ps_nguon is not null and v.xong_luc is null),
        'tien_do', jsonb_build_object('xong', t.v_xong + dv.xong, 'tong', t.v_tong + dv.tong), 'chang', k.chang, 'han_dang_chay', k.han,
        'du_bao', case when k.chang = 'xong' then null when k.han is null then 'chua_han' when k.han < v_nay then 'tre'
                       when k.han - v_nay <= v_nguy_co then 'nguy_co' else 'dung' end,
        'so_ngay', case when k.chang <> 'xong' then abs(k.han - v_nay) end) as j
    from (select b.*, b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date as qua_han
          from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
          left join public.module_buoc g on g.id = b.buoc_id
          where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and coalesce(g.loai, '') <> 'huy'
            and exists (select 1 from public.ban_ghi_lien_ket lk where lk.nguon_id = b.id)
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
             min(coalesce(b.ngay_lap, d.ngay_lap)) filter (where mm.ma = 'ldvc' and b.ket_thuc_luc is null) as han_ld
      from the join public.ban_ghi b on b.id = the.id and b.da_xoa_luc is null
      join public.module mm on mm.id = b.module_id
      left join lateral (select count(*) filter (where v.xong_luc is not null) as xong, count(*) as tong from public.ban_ghi_viec v
                         where v.ban_ghi_id = b.id and public.viec_dung_bo(v.ban_ghi_id, v.ma_chuan, v.ps_nguon)) vc on public.co_quyen_ban_ghi(b.id, 'xem')) t
    cross join lateral (select count(*) filter (where v.xong_luc is not null) as xong, count(*) as tong from public.ban_ghi_viec v
                        where v.ban_ghi_id = d.id and public.viec_dung_bo(v.ban_ghi_id, v.ma_chuan, v.ps_nguon)) dv
    cross join lateral (select case when t.ld_mo then 'ldvc' when t.sx_mo then 'san_xuat' when t.co_ld then 'xong'
                                    when not (t.dang_chay or d.ket_thuc_luc is null) then 'xong' when t.co_sx then 'ldvc' else 'crm' end as chang) c0
    cross join lateral (select c0.chang, case c0.chang when 'san_xuat' then t.han_sx when 'ldvc' then coalesce(t.han_ld, d.ngay_lap) end as han) k) x);
end $$;

commit;
