-- 256: TRANG LỊCH HẸN / LỊCH LẮP ĐẶT (QLCV1 /crm/events/schedule "Lịch lắp đặt" + danh sách sự kiện).
--   lich_su_kien(p_cong_ty, p_tu, p_den): thẻ module Sự kiện (230: lịch hẹn tạo từ thẻ deal) của công ty có ngày (han_chot) trong khoảng,
--   người xem thấy được thẻ sự kiện. Trả loại / giờ / địa điểm (trường của module Sự kiện, tìm theo kiểu + tên: trường chọn-một đầu tiên,
--   trường tên "Giờ…", trường tên "Địa điểm…"), trạng thái (giai đoạn), phụ trách; thẻ gốc (ban_ghi_lien_ket): #số, tiêu đề, module, sale
--   (phụ trách thẻ gốc), khách (tên, SĐT, địa chỉ) — khách / SĐT / địa chỉ chỉ khi xem được thẻ gốc (sự kiện chỉ thấy tóm tắt nguồn).
--   Khoảng tối đa 400 ngày, tối đa 2000 dòng. Hoàn tác: 256_lich_su_kien_rollback.sql.
begin;

create function public.lich_su_kien(p_cong_ty uuid, p_tu date, p_den date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_m uuid; v_loai uuid; v_gio uuid; v_dd uuid;
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if p_tu is null or p_den is null or p_den < p_tu then raise exception 'Khoảng ngày không hợp lệ'; end if;
  if p_den - p_tu > 400 then raise exception 'Khoảng ngày tối đa 400 ngày'; end if;
  select m.id into v_m from public.module m join public.cong_ty c on c.he_sinh_thai_id = m.he_sinh_thai_id and c.id = p_cong_ty where m.ma = 'su_kien';
  if v_m is null then return '[]'; end if;
  select id into v_loai from public.module_truong where module_id = v_m and kieu = 'chon_mot' order by thu_tu limit 1;
  select id into v_gio from public.module_truong where module_id = v_m and ten ilike 'giờ%' order by thu_tu limit 1;
  select id into v_dd from public.module_truong where module_id = v_m and ten ilike 'địa điểm%' order by thu_tu limit 1;
  return (select coalesce(jsonb_agg(jsonb_build_object(
      'id', s.id, 'so', s.so, 'tieu_de', s.tieu_de, 'ngay', s.han_chot,
      'gio', coalesce(nullif(s.truong ->> v_gio::text, ''), to_char(s.han_gio, 'HH24:MI')),
      'loai', s.truong ->> v_loai::text, 'dia_diem', s.truong ->> v_dd::text,
      'buoc', mb.ten, 'buoc_loai', mb.loai, 'phu_trach_id', s.phu_trach_id, 'phu_trach', pt.ho_ten,
      'goc', case when g.id is not null then jsonb_build_object('id', g.id, 'so', g.so, 'tieu_de', g.tieu_de, 'module', gm.ma,
        'sale', (select n.ho_ten from public.nhan_vien n where n.id = g.phu_trach_id)) end,
      'khach', case when kh.id is not null then jsonb_build_object('ten', kh.ten, 'sdt', kh.sdt, 'dia_chi', kh.dia_chi) end)
      order by s.han_chot, coalesce(nullif(s.truong ->> v_gio::text, ''), to_char(s.han_gio, 'HH24:MI')) nulls last, s.so), '[]')
    from (select * from public.ban_ghi x where x.module_id = v_m and x.cong_ty_id = p_cong_ty and x.da_xoa_luc is null
            and x.han_chot between p_tu and p_den and public.co_quyen_ban_ghi(x.id, 'xem')
          order by x.han_chot limit 2000) s
    left join public.module_buoc mb on mb.id = s.buoc_id
    left join public.nhan_vien pt on pt.id = s.phu_trach_id
    left join lateral (select b.* from public.ban_ghi_lien_ket lk join public.ban_ghi b on b.id = lk.nguon_id
                       where lk.dich_id = s.id and b.da_xoa_luc is null order by lk.tao_luc limit 1) g on true
    left join public.module gm on gm.id = g.module_id
    -- khách: của chính sự kiện, không thì của thẻ gốc nếu người xem thấy thẻ gốc
    left join lateral (select d.* from public.doi_tac d
                       where d.id = coalesce(s.doi_tac_id, case when g.id is not null and public.co_quyen_ban_ghi(g.id, 'xem') then g.doi_tac_id end)) kh on true);
end $$;
revoke all on function public.lich_su_kien(uuid, date, date) from public, anon;
grant execute on function public.lich_su_kien(uuid, date, date) to authenticated;

commit;
