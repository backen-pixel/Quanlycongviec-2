-- 192: HỒ SƠ KHÁCH CÓ CHỨNG TỪ + CÔNG NỢ (docs/16 nhánh III).
--   · chung_tu_doi_tac(khách): báo giá / đơn / hoá đơn + tổng hoá đơn, đã thu, còn nợ — chỉ thẻ mình được "xem_nhay_cam" (như 086).
--   · ds_doi_tac: thêm xem_tien + cột con_no mỗi khách (cùng điều kiện quyền), MST. Chuyển sang plpgsql để ghi nhật ký XEM.
--   Cần 070, 086, 190, 191. Hoàn tác: 192_khach_cong_no_rollback.sql.
begin;

-- Danh sách khách (070) + cột "Còn nợ": chỉ khi người hỏi có quyền xem tiền CRM (xem_tien), và chỉ cộng hoá đơn của thẻ mình được
--   "xem_nhay_cam" (null = không có hoá đơn xem được). Có số tiền trả về → ghi MỘT dòng nhật ký XEM. Chuyển sang plpgsql để ghi nhật ký.
create or replace function public.ds_doi_tac(p_cong_ty uuid, p_tim text, p_loc jsonb, p_tu int, p_so int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; v_tien boolean := public.co_quyen(p_cong_ty, 'crm.xem_nhay_cam');
begin
    with x as (
      select d.id, d.ten, d.sdt, d.email, d.ma_so_thue, d.loai, d.nguon, d.tao_luc, d.cap_nhat_luc, public.sdt9(d.sdt) s9
      from public.doi_tac d
      where d.cong_ty_id = p_cong_ty and public.xem_duoc_doi_tac(d.id)
    ), y as (
      select x.*,
        (select count(*) from public.ban_ghi b where b.doi_tac_id = x.id and public.co_quyen_ban_ghi(b.id, 'xem')) so_the,
        (select count(*) from x x2 where x2.s9 = x.s9 and x2.id <> x.id) so_trung
      from x
      where (coalesce(trim(p_tim), '') = '' or x.ten ilike '%' || trim(p_tim) || '%' or x.email ilike '%' || trim(p_tim) || '%'
             or x.sdt like '%' || public.chuan_sdt(p_tim) || '%')
        and (p_loc ->> 'nguon' is null or x.nguon = p_loc ->> 'nguon')
        and (p_loc ->> 'loai' is null or x.loai = p_loc ->> 'loai')
    ), z as (
      select * from y
      where (p_loc ->> 'the' is null or (p_loc ->> 'the' = 'co') = (so_the > 0))
        and (not coalesce((p_loc ->> 'trung')::boolean, false) or so_trung > 0)
    )
    select jsonb_build_object(
      'xem_tien', v_tien,
      'tong', (select count(*) from z),
      'cac_nguon', coalesce((select jsonb_agg(distinct nguon) from x where nguon is not null), '[]'),
      'ds', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'ten', p.ten, 'sdt', p.sdt, 'email', p.email, 'loai', p.loai,
                       'nguon', p.nguon, 'tao_luc', p.tao_luc, 'cap_nhat_luc', p.cap_nhat_luc, 'so_the', p.so_the, 'so_trung', p.so_trung,
                       'ma_so_thue', p.ma_so_thue,
                       'con_no', case when v_tien then (select sum(c.tong_tien - coalesce((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id), 0))
                          from public.chung_tu c join public.ban_ghi b on b.id = c.ban_ghi_id
                          where b.doi_tac_id = p.id and c.loai = 'hoa_don' and c.trang_thai <> 'huy' and public.co_quyen_ban_ghi(b.id, 'xem_nhay_cam')) end) order by p.rn)
                     from (select z.*, row_number() over (order by case when (p_loc ->> 'trung')::boolean then z.s9 end, z.cap_nhat_luc desc, z.id) rn
                           from z order by rn offset greatest(coalesce(p_tu, 0), 0) limit least(greatest(coalesce(p_so, 50), 1), 100)) p), '[]')) into v;
  if v_tien and exists (select 1 from jsonb_array_elements(v -> 'ds') e where e ->> 'con_no' is not null) then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'chung_tu', 'ds:khach', 'XEM', c.id, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return v;
end $$;

-- Chứng từ + công nợ của một khách (hồ sơ khách): báo giá / đơn / hoá đơn của mọi thẻ gắn khách mà mình được "xem_nhay_cam".
--   Không xem được khách → null (backend 404). Không có quyền xem tiền CRM → {xem_tien: false}, không số nào.
--   an_the = số thẻ có chứng từ nhưng mình không xem được tiền. Có dữ liệu → ghi nhật ký XEM.
create function public.chung_tu_doi_tac(p_doi_tac uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare d public.doi_tac; v jsonb;
begin
  select * into d from public.doi_tac where id = p_doi_tac;
  if not found or not public.xem_duoc_doi_tac(p_doi_tac) then return null; end if;
  if not public.co_quyen(d.cong_ty_id, 'crm.xem_nhay_cam') then return jsonb_build_object('xem_tien', false); end if;
  with the as (
    select b.id, b.so, m.ma module, public.co_quyen_ban_ghi(b.id, 'xem_nhay_cam') duoc
    from public.ban_ghi b join public.module m on m.id = b.module_id
    where b.doi_tac_id = p_doi_tac and exists (select 1 from public.chung_tu c where c.ban_ghi_id = b.id)
  ), ct as (
    select c.*, the.so the_so, the.module, public.ma_chung_tu(c.loai, c.so, c.phien_ban) ma,
      coalesce((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id), 0) da_thu
    from public.chung_tu c join the on the.id = c.ban_ghi_id where the.duoc
  )
  select jsonb_build_object('xem_tien', true,
    'chung_tu', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'loai', loai, 'ma', ma, 'trang_thai', trang_thai, 'ngay', ngay, 'han', han,
        'het_han', public.bao_gia_het_han(loai, trang_thai, han), 'tong_tien', tong_tien, 'da_thu', da_thu,
        'con_no', case when loai = 'hoa_don' and trang_thai <> 'huy' then tong_tien - da_thu end,
        'ban_ghi_id', ban_ghi_id, 'the_so', the_so, 'module', module) order by ngay desc, loai, so desc, phien_ban desc) from ct), '[]'),
    'tong_hoa_don', coalesce((select sum(tong_tien) from ct where loai = 'hoa_don' and trang_thai <> 'huy'), 0),
    'da_thu', coalesce((select sum(da_thu) from ct where loai = 'hoa_don' and trang_thai <> 'huy'), 0),
    'an_the', (select count(*) from the where not duoc)) into v;
  v := v || jsonb_build_object('con_no', (v ->> 'tong_hoa_don')::numeric - (v ->> 'da_thu')::numeric);
  if jsonb_array_length(v -> 'chung_tu') > 0 then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'chung_tu', 'khach:' || p_doi_tac, 'XEM', d.cong_ty_id, d.he_sinh_thai_id);
  end if;
  return v;
end $$;

revoke execute on function public.chung_tu_doi_tac(uuid) from public, anon;
grant execute on function public.chung_tu_doi_tac(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('192_khach_cong_no');
commit;
