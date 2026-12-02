-- 299: TAB THU MUA Ở DEAL CRM — up báo giá là thấy ngay danh sách cần mua (người dùng chọn 01/12: "dự kiến, gửi khi bàn giao";
--   loại: phụ kiện, đá, kính, thiết bị). Số migration CUỐI của dải pkmax-bit (≤ 299, docs/15).
--   · loai_mua_ngoai (thân 268): thêm 'kinh' (kính, gương — không bắt "kính chào") và 'thiet_bi' (nhóm "thiết bị"; tên bếp từ / bếp ga /
--     bếp điện / máy hút mùi / chậu rửa / vòi / lò nướng / lò vi sóng / máy rửa bát). Nhóm "PHỤ KIỆN - THIẾT BỊ" vẫn là phụ kiện như 268.
--     Một chỗ giữ quy tắc: tạo yêu cầu khi bàn giao xưởng (yc_mua_tu_hang_muc) dùng cùng hàm nên cũng nhận hai loại mới.
--   · du_kien_mua(deal): ĐỌC — các dòng hàng của deal (báo giá Excel / dòng hàng) được phân loại cần mua, kèm trạng thái: chưa gửi /
--     đã gửi mua sớm / đã có yêu cầu ở thẻ Sản xuất của chuỗi (khớp theo tên). Thêm danh sách yêu cầu mua của deal + thẻ Sản xuất
--     (tên, loại, số lượng, trạng thái; không đơn giá). Quyền: xem deal.
--   · gui_mua_som(deal, dòng, lý do): ngoại lệ TT3 luật 3 (chưa bàn giao xưởng mà cần mua trước — "có người chốt và lý do"):
--     người có quyền Bàn giao của deal (không phải thành viên chéo) tạo yêu cầu vật tư ở CÔNG TY CỦA DEAL cho các dòng đã chọn,
--     ghi chú "Gửi mua sớm: <lý do>"; báo người có thu_mua.tao của công ty đó (không có ai → chặn, để yêu cầu không rơi).
--   · yc_mua_tu_hang_muc (thân 282): bỏ dòng đã gửi mua sớm ở deal gốc (cùng tên, cùng loại, chưa huỷ) → không mua hai lần.
--   · tien_du_an (thân 298): chi phí mua hàng cộng cả đơn mua của yêu cầu nằm trên deal (gửi mua sớm).
--   Hoàn tác: 299_thu_mua_tu_bao_gia_rollback.sql.
begin;

alter table public.yeu_cau_vat_tu drop constraint yeu_cau_vat_tu_loai_mua_check;
alter table public.yeu_cau_vat_tu add constraint yeu_cau_vat_tu_loai_mua_check check (loai_mua in ('phu_kien', 'da', 'kinh', 'thiet_bi'));

create or replace function public.loai_mua_ngoai(p_nhom text, p_ten text, p_nhom_hang text) returns text
language sql immutable set search_path to '' as $function$
  select case
    when lower(trim(coalesce(p_ten, ''))) ~ '^(phí|chiết khấu|giảm giá|khuyến mãi|lắp đặt|vận chuyển|công lắp|nhân công)' then null
    when lower(concat_ws(' ', p_nhom, p_nhom_hang)) ~ '(phụ kiện|phu kien)' then 'phu_kien'
    when lower(concat_ws(' ', p_nhom, p_nhom_hang)) ~ '(thiết bị|thiet bi)' then 'thiet_bi'   -- 299
    when lower(concat_ws(' ', p_nhom, p_nhom_hang, p_ten)) ~ '(^|[^a-zà-ỹđ])đá([^a-zà-ỹđ]|$)' then 'da'
    when lower(concat_ws(' ', p_nhom, p_nhom_hang, p_ten)) ~ '(^|[^a-zà-ỹđ])(kính|gương)([^a-zà-ỹđ]|$)'
         and lower(coalesce(p_ten, '')) !~ 'kính (chào|gửi|mời)' then 'kinh'   -- 299
    when lower(coalesce(p_ten, '')) ~ '(phụ kiện|phu kien)' then 'phu_kien'
    when lower(coalesce(p_ten, '')) ~ '(bếp từ|bếp ga|bếp gas|bếp điện|hút mùi|chậu rửa|vòi rửa|lò nướng|lò vi sóng|máy rửa bát|máy rửa chén)' then 'thiet_bi'   -- 299
  end
$function$;

create function public.du_kien_mua(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare b public.ban_ghi; v_the uuid[];
begin
  select * into b from public.ban_ghi where id = p_deal;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Danh sách cần mua xem từ deal CRM'; end if;
  -- deal + thẻ Sản xuất của chuỗi (như tien_du_an)
  with recursive c(id, sau) as (
    select p_deal, 0
    union all
    select t.id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
    join public.ban_ghi t on t.id = lk.dich_id and t.da_xoa_luc is null and t.he_sinh_thai_id = b.he_sinh_thai_id
    join public.module m on m.id = t.module_id and m.ma = 'san_xuat'
    where c.sau < 4)
  select array_agg(distinct id) into v_the from c;
  return jsonb_build_object(
    'dong', (select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'ten', d.ten, 'nhom', d.nhom, 'quy_cach', d.quy_cach, 'don_vi', d.don_vi,
        'so_luong', d.so_luong, 'loai', x.loai,
        'yeu_cau', (select jsonb_build_object('trang_thai', y.trang_thai, 'som', y.ban_ghi_id = p_deal)
                    from public.yeu_cau_vat_tu y where y.ban_ghi_id = any (v_the) and y.trang_thai <> 'huy'
                      and (y.nguon_dong_id = d.id or lower(trim(y.ten)) = lower(left(regexp_replace(trim(d.ten), '\s+', ' ', 'g'), 300)))
                    order by y.ban_ghi_id = p_deal desc, y.tao_luc limit 1)) order by d.thu_tu), '[]')
      from public.ban_ghi_dong d
      left join public.hang_hoa h on h.id = d.hang_hoa_id left join public.hang_hoa_nhom hn on hn.id = h.nhom_id
      cross join lateral (select public.loai_mua_ngoai(d.nhom, d.ten, hn.ten) loai) x
      where d.ban_ghi_id = p_deal and x.loai is not null and d.so_luong > 0 and length(trim(d.ten)) > 0),
    'yeu_cau', (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'ten', y.ten, 'loai', y.loai_mua, 'so_luong', y.so_luong, 'don_vi', y.don_vi,
        'trang_thai', y.trang_thai, 'som', y.ban_ghi_id = p_deal, 'the_so', t.so, 'cong_ty', ct.ten, 'tao_luc', y.tao_luc) order by y.tao_luc), '[]')
      from public.yeu_cau_vat_tu y join public.ban_ghi t on t.id = y.ban_ghi_id join public.cong_ty ct on ct.id = y.cong_ty_id
      where y.ban_ghi_id = any (v_the) and y.trang_thai <> 'huy'),
    'da_ban_giao', exists (select 1 from unnest(v_the) z(id) where z.id <> p_deal),
    'gui_som', public.co_quyen_ban_ghi(p_deal, 'ban_giao') and not public.toi_la_thanh_vien_cheo(p_deal));
end $function$;
revoke execute on function public.du_kien_mua(uuid) from public, anon;
grant execute on function public.du_kien_mua(uuid) to authenticated;

create function public.gui_mua_som(p_deal uuid, p_dong uuid[], p_ly_do text) returns integer
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; v_ly text := trim(coalesce(p_ly_do, '')); n int; nv uuid; v_co boolean := false;
begin
  select * into b from public.ban_ghi where id = p_deal;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'ban_giao') or public.toi_la_thanh_vien_cheo(p_deal) then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal để gửi mua sớm' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Gửi mua sớm từ deal CRM'; end if;
  if exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy') then raise exception 'Deal đã Thua / huỷ'; end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do gửi mua sớm'; end if;
  if coalesce(cardinality(p_dong), 0) = 0 then raise exception 'Chưa chọn dòng nào'; end if;
  for nv in select public.nguoi_co_quyen(b.cong_ty_id, 'thu_mua.tao') loop v_co := true; exit; end loop;
  if not v_co then raise exception 'Công ty của deal chưa có người mua hàng (quyền "Thu mua – tạo")'; end if;
  insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, hang_hoa_id, ten, don_vi, so_luong, ghi_chu, nguoi_tao, loai_mua, nguon_dong_id)
  select b.he_sinh_thai_id, b.cong_ty_id, b.id,
         case when d.hang_hoa_id is not null and public.hang_cua_ct(d.hang_hoa_id, b.cong_ty_id) then d.hang_hoa_id end,
         left(regexp_replace(trim(d.ten), '\s+', ' ', 'g'), 300), left(d.don_vi, 30), d.so_luong,
         left(concat_ws(' · ', 'Gửi mua sớm: ' || left(v_ly, 300), nullif(d.quy_cach, ''), case when d.tang then 'hàng tặng' end), 1000),
         public.toi(), x.loai, d.id
  from public.ban_ghi_dong d
  left join public.hang_hoa h on h.id = d.hang_hoa_id left join public.hang_hoa_nhom hn on hn.id = h.nhom_id
  cross join lateral (select public.loai_mua_ngoai(d.nhom, d.ten, hn.ten) loai) x
  where d.ban_ghi_id = b.id and d.id = any (p_dong) and x.loai is not null and d.so_luong > 0 and length(trim(d.ten)) > 0
    and not exists (select 1 from public.yeu_cau_vat_tu y where y.ban_ghi_id = b.id and y.nguon_dong_id = d.id and y.trang_thai <> 'huy')
  order by d.thu_tu;
  get diagnostics n = row_count;
  if n > 0 then
    for nv in select public.nguoi_co_quyen(b.cong_ty_id, 'thu_mua.tao') loop
      continue when nv = public.toi();
      perform public.gui_thong_bao(b.he_sinh_thai_id, nv, n || ' món cần mua sớm (từ báo giá, chưa bàn giao xưởng) cho ' || public.nhan_ban_ghi(b)
        || ' — lý do: ' || left(v_ly, 200), p_deal);
    end loop;
  end if;
  return n;
end $function$;
revoke execute on function public.gui_mua_som(uuid, uuid[], text) from public, anon;
grant execute on function public.gui_mua_som(uuid, uuid[], text) to authenticated;

-- ── yc_mua_tu_hang_muc: thân 282 + bỏ dòng đã gửi mua sớm ──
CREATE OR REPLACE FUNCTION public.yc_mua_tu_hang_muc(p_ban_ghi uuid, p_kiem_quyen boolean DEFAULT true)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; n int; nv uuid;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if not found then raise exception 'Không có thẻ này'; end if;
  if p_kiem_quyen and (not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') or public.toi_la_thanh_vien_cheo(p_ban_ghi)) then raise exception 'Cần quyền sửa thẻ để tạo yêu cầu mua' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'san_xuat' then raise exception 'Yêu cầu mua từ thẻ Sản xuất'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
  insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, hang_hoa_id, ten, don_vi, so_luong, ghi_chu, nguoi_tao, loai_mua, nguon_dong_id)
  select b.he_sinh_thai_id, b.cong_ty_id, b.id,
         -- hàng hoá của công ty bán (khác công ty xưởng) không dùng được ở kho xưởng → chỉ giữ tên
         case when d.hang_hoa_id is not null and public.hang_cua_ct(d.hang_hoa_id, b.cong_ty_id) then d.hang_hoa_id end,
         left(regexp_replace(trim(d.ten), '\s+', ' ', 'g'), 300), left(d.don_vi, 30), d.so_luong,
         left(concat_ws(' · ', 'Từ báo giá', case x.loai when 'da' then 'Đá' else 'Phụ kiện' end, nullif(d.quy_cach, ''), case when d.tang then 'hàng tặng' end), 1000),
         coalesce(b.phu_trach_id, public.toi()), x.loai, d.id
  from public.ban_ghi_dong d
  left join public.hang_hoa h on h.id = d.hang_hoa_id
  left join public.hang_hoa_nhom hn on hn.id = h.nhom_id
  cross join lateral (select public.loai_mua_ngoai(d.nhom, d.ten, hn.ten) loai) x
  where d.ban_ghi_id = b.id and x.loai is not null and d.so_luong > 0 and length(trim(d.ten)) > 0
    and not exists (select 1 from public.yeu_cau_vat_tu y where y.ban_ghi_id = b.id and y.nguon_dong_id = d.id)
    -- 299: dòng đã gửi mua sớm ở deal gốc (cùng tên, cùng loại, chưa huỷ) thì không tạo lại
    and not exists (select 1 from public.yeu_cau_vat_tu y where y.ban_ghi_id = public.the_deal_goc(b.id) and y.trang_thai <> 'huy'
                      and y.loai_mua = x.loai and lower(y.ten) = lower(left(regexp_replace(trim(d.ten), '\s+', ' ', 'g'), 300)))
  order by d.thu_tu;
  get diagnostics n = row_count;
  if n > 0 then
    for nv in select public.nguoi_co_quyen(b.cong_ty_id, 'thu_mua.tao') loop
      continue when nv = public.toi();
      perform public.gui_thong_bao(b.he_sinh_thai_id, nv, n || ' phụ kiện / đá cần mua (từ báo giá) cho ' || public.nhan_ban_ghi(b), p_ban_ghi);
    end loop;
  end if;
  return n;
end $function$;


-- ── tien_du_an: thân 298 + đơn mua của deal ──
create or replace function public.tien_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi; v_the uuid[]; v_dt numeric; v_thue numeric; v_thu numeric; v_cp jsonb; v_tong numeric; v_thieu jsonb;
begin
  b := public.kiem_quyen_tien(p_deal, null);
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Tiền dự án chỉ xem từ deal (thẻ CRM)'; end if;

  -- thẻ Sản xuất / Lắp đặt của chuỗi (chỉ đi qua thẻ hai phần này, cùng hệ sinh thái)
  with recursive c(id, sau) as (
    select p_deal, 0
    union all
    select t.id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
    join public.ban_ghi t on t.id = lk.dich_id and t.da_xoa_luc is null and t.he_sinh_thai_id = b.he_sinh_thai_id
    join public.module m on m.id = t.module_id and m.ma in ('san_xuat', 'ldvc')
    where c.sau < 4)
  select coalesce(array_agg(distinct id) filter (where sau > 0), '{}') into v_the from c;

  select sum(c.tong_tien), sum(c.tien_thue), coalesce(sum((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id)), 0)
    into v_dt, v_thue, v_thu
  from public.chung_tu c where c.ban_ghi_id = p_deal and c.loai = 'hoa_don' and c.trang_thai <> 'huy';

  with dong as (
    select 'mua_hang' nguon, round(l.so_luong * l.don_gia) so_tien, public.co_quyen(d.cong_ty_id, 'thu_mua.xem') duoc
    from public.yeu_cau_vat_tu y join public.don_mua_dong l on l.yeu_cau_id = y.id join public.don_mua d on d.id = l.don_mua_id
    where (y.ban_ghi_id = any (v_the) or y.ban_ghi_id = p_deal) and d.trang_thai not in ('nhap', 'huy')   -- 299: gồm yêu cầu gửi mua sớm trên deal
    union all
    select 'phat_sinh', ps.so_tien, public.co_quyen_ban_ghi(ps.ban_ghi_id, 'xem_nhay_cam')
    from public.ban_ghi_phat_sinh ps where ps.ban_ghi_id = any (v_the) and ps.co_phi
    union all   -- 298: phí vận chuyển – lắp đặt = giá trị thẻ Lắp đặt (263)
    select 'phi_vc_ld', nc.gia_tri, public.co_quyen_ban_ghi(t.id, 'xem_nhay_cam')
    from public.ban_ghi t join public.module m on m.id = t.module_id and m.ma = 'ldvc'
    join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = t.id
    where t.id = any (v_the) and nc.gia_tri is not null
  ), nguon as (
    select n.nguon, n.thu_tu, sum(d.so_tien) filter (where d.duoc) so_tien, count(*) filter (where d.duoc) so_dong,
           coalesce(bool_or(not d.duoc), false) bi_an
    from (values ('dat_xuong', 1), ('mua_hang', 2), ('phi_vc_ld', 3), ('phat_sinh', 4)) n(nguon, thu_tu)
    left join dong d on d.nguon = n.nguon group by n.nguon, n.thu_tu)
  select jsonb_agg(jsonb_build_object('nguon', nguon, 'so_tien', so_tien, 'so_dong', so_dong, 'co_du_lieu', so_dong > 0, 'bi_an', bi_an) order by thu_tu),
         sum(so_tien),
         coalesce(jsonb_agg(nguon order by thu_tu) filter (where so_dong = 0 or bi_an), '[]')
    into v_cp, v_tong, v_thieu from nguon;
  if v_dt is null then v_thieu := '["hoa_don"]'::jsonb || v_thieu; end if;

  return jsonb_build_object(
    'doanh_thu', v_dt, 'tien_thue', v_thue, 'doanh_thu_truoc_thue', v_dt - v_thue, 'da_thu', v_thu, 'con_phai_thu', v_dt - v_thu,
    'dot', coalesce((select jsonb_agg(jsonb_build_object('ten', d.ten, 'so_tien', d.so_tien, 'han', d.han,
        'da_thu', coalesce((select sum(k.so_tien) from public.khoan_thu k where k.dot_id = d.id), 0)) order by d.thu_tu)
        from public.ban_ghi_dot_tt d where d.ban_ghi_id = p_deal), '[]'),
    'thu', coalesce((select jsonb_agg(jsonb_build_object('ngay', k.ngay, 'so_tien', k.so_tien, 'hinh_thuc', k.hinh_thuc,
        'hoa_don', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'dot', d.ten) order by k.ngay, k.tao_luc)
        from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id left join public.ban_ghi_dot_tt d on d.id = k.dot_id
        where c.ban_ghi_id = p_deal and c.loai = 'hoa_don' and c.trang_thai <> 'huy'), '[]'),
    'chi_phi', v_cp, 'tong_chi_phi', v_tong, 'lai_gop', v_dt - v_thue - v_tong, 'thieu_nguon', v_thieu);
end $$;


commit;
