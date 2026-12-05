-- 533: CÔNG NỢ NÓI CÙNG MỘT CÂU VỚI TRANG HẠN, HOÁ ĐƠN ĐÃ ĐẢO CÓ NHÃN, DEAL ĐÃ CHỐT CHƯA CÓ HOÁ ĐƠN (thử vai vòng 6: G5, G7, việc 3).
--   1. ds_chung_tu (thân 461) thêm, KHÔNG đổi điều kiện lọc hay quyền:
--      · 'dao': 'bi_dao' = hoá đơn của phát sinh tăng đã bị đảo; 'dao' = hoá đơn của phát sinh giảm đảo (493). Trước: hoá đơn gốc vẫn ghi
--        "Chưa thu, còn nợ", hoá đơn âm ghi "Đã thu đủ", không chỗ nào nói "đã đảo".
--      · 'dot_han', 'dot_qua_han' (chỉ hoá đơn): hạn đợt thanh toán chưa thu đủ sớm nhất của deal và số đã quá hạn theo đợt. Cùng cách tính
--        với cổng giao hàng / Tổng quan / trang Hạn / nhắc 482: tổng đã thu của deal trừ dần theo thứ tự hạn. Trước: Công nợ chỉ đọc hạn
--        HOÁ ĐƠN (thường trống) → "Quá hạn: 0 đ" trong khi trang Hạn báo đợt quá 10 ngày.
--   2. ds_deal_chua_hoa_don(công ty): deal đã chốt (cột thắng của Deal hoặc đã sang Khách), chưa xoá, chưa huỷ, không có hoá đơn chưa huỷ.
--      Chỉ deal người gọi có "crm.xem_nhay_cam" (cùng điều kiện ds_chung_tu) — không thêm ai thấy gì. Không trả số tiền.
--   Không đổi cách phân bổ khoản thu vào đợt (G6 "Cọc đã thu đủ" ở tab Tiền và "Cọc quá hạn" ở trang Hạn: TRÌNH anh Hùng — cách ghi sổ).
--   Không sửa 5 hàm chung, gop_doi_tac. Hoàn tác: 533_cong_no_dot_dao_rollback.sql.
begin;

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
        -- 533: nhãn đảo (493) + hạn / số quá hạn theo đợt của deal (trừ dần theo hạn, như 482)
        'dao', case when exists (select 1 from public.ban_ghi_phat_sinh p where p.hoa_don_id = c.id and p.dao_id is not null) then 'dao'
                    when exists (select 1 from public.ban_ghi_phat_sinh p join public.ban_ghi_phat_sinh g on g.dao_id = p.id where p.hoa_don_id = c.id) then 'bi_dao' end,
        'dot_han', case when c.loai = 'hoa_don' then dt.han end, 'dot_qua_han', case when c.loai = 'hoa_don' then dt.qua end) x
    from public.chung_tu c
    join public.ban_ghi b on b.id = c.ban_ghi_id
    join public.module m on m.id = b.module_id
    left join public.doi_tac d on d.id = b.doi_tac_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    cross join lateral (select coalesce(sum(k.so_tien), 0) thu from public.khoan_thu k where k.chung_tu_id = c.id) t
    -- 533: đợt của deal — thu = mọi khoản thu trên hoá đơn chưa huỷ của deal; đợt chưa thu đủ sớm nhất; phần đợt đã quá hạn chưa thu
    cross join lateral (
      with tt as (select coalesce(sum(k.so_tien), 0) thu from public.khoan_thu k join public.chung_tu h on h.id = k.chung_tu_id
                  where h.ban_ghi_id = b.id and h.trang_thai <> 'huy'),
           lk as (select x.han, x.so_tien, sum(x.so_tien) over (order by x.han, x.thu_tu) luy from public.ban_ghi_dot_tt x where x.ban_ghi_id = b.id and x.han is not null)
      select (select min(lk.han) from lk where lk.luy > tt.thu) han,
             greatest(coalesce((select sum(lk.so_tien) from lk where lk.han < (now() at time zone 'Asia/Ho_Chi_Minh')::date), 0) - tt.thu, 0) qua
      from tt) dt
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

create function public.ds_deal_chua_hoa_don(p_cong_ty uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'khach', d.ten, 'phu_trach', nv.ho_ten,
           'cot', g.ten, 'chot_luc', coalesce(b.ket_thuc_luc, b.cap_nhat_luc)) order by coalesce(b.ket_thuc_luc, b.cap_nhat_luc)), '[]')
  from (select * from public.ban_ghi x where x.cong_ty_id = p_cong_ty and x.da_xoa_luc is null) b
  join public.module m on m.id = b.module_id and m.ma = 'crm'
  join public.module_buoc g on g.id = b.buoc_id and g.loai is distinct from 'huy' and (g.nhom = 'khach' or (g.nhom = 'deal' and g.loai = 'thang'))
  left join public.doi_tac d on d.id = b.doi_tac_id
  left join public.nhan_vien nv on nv.id = b.phu_trach_id
  where not exists (select 1 from public.chung_tu c where c.ban_ghi_id = b.id and c.loai = 'hoa_don' and c.trang_thai <> 'huy')
    and public.pham_vi_ban_ghi(b.cong_ty_id, 'crm.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
$$;
revoke execute on function public.ds_deal_chua_hoa_don(uuid) from public, anon;
grant execute on function public.ds_deal_chua_hoa_don(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('533_cong_no_dot_dao');
commit;
