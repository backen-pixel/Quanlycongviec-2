-- 053: BÁO CÁO MODULE theo kỳ (trang "Báo cáo" của module — CRM dùng trước): theo người phụ trách / khu vực / nguồn / ngày.
--   Chỉ tính thẻ người xem thấy (pham_vi_ban_ghi … '.xem'). Tiền chỉ cộng thẻ được xem tiền ('.xem_nhay_cam');
--   thấy tiền thì ghi nhật ký XEM như 047. CRM một thẻ đi suốt: mới = tạo trong kỳ, chốt = kết thúc ở giai đoạn 'thang'
--   trong kỳ, thua = 'huy' trong kỳ, đang mở / quá hạn = hiện tại. Kỳ [p_tu, p_den] theo giờ Việt Nam, tối đa 366 ngày.
--   Hoàn tác: 053_bao_cao_module_rollback.sql.
begin;

create function public.bao_cao_module(p_cong_ty uuid, p_module uuid, p_tu date, p_den date) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_ma text; kq jsonb;
        v_tu timestamptz := p_tu::timestamp at time zone 'Asia/Ho_Chi_Minh';
        v_den timestamptz := (p_den + 1)::timestamp at time zone 'Asia/Ho_Chi_Minh';   -- hết ngày p_den (mốc loại trừ)
        v_homnay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if p_tu is null or p_den is null or p_tu > p_den then raise exception 'Kỳ báo cáo không hợp lệ'; end if;
  if p_den - p_tu >= 366 then raise exception 'Kỳ báo cáo tối đa 366 ngày'; end if;
  select ma into v_ma from public.module where id = p_module
    and he_sinh_thai_id = (select he_sinh_thai_id from public.cong_ty where id = p_cong_ty);
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;

  with the as materialized (
    -- mỗi thẻ một dòng kèm cờ: vào kỳ khi tạo trong kỳ, kết thúc trong kỳ, hoặc đang mở — lọc trước khi kiểm phạm vi
    select x.*, case when x.duoc_tien then nc.gia_tri end gia_tri,
           x.tao_luc >= v_tu and x.tao_luc < v_den as la_moi,
           x.ket_thuc_luc is null as la_mo,
           x.ket_thuc_luc is null and x.han_chot < v_homnay as la_qua_han,
           x.loai = 'thang' and x.ket_thuc_luc >= v_tu and x.ket_thuc_luc < v_den as la_chot,
           x.loai = 'huy' and x.ket_thuc_luc >= v_tu and x.ket_thuc_luc < v_den as la_thua
    from (
      select b.id, mb.loai, b.phu_trach_id, nv.ho_ten, b.khu_vuc_id, kv.ten khu_vuc, b.han_chot, b.tao_luc, b.ket_thuc_luc,
             coalesce(nullif(d.nguon, ''), 'khac') nguon,
             public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) duoc_tien
      from public.ban_ghi b
      join public.module_buoc mb on mb.id = b.buoc_id
      left join public.nhan_vien nv on nv.id = b.phu_trach_id
      left join public.khu_vuc kv on kv.id = b.khu_vuc_id
      left join public.doi_tac d on d.id = b.doi_tac_id
      where b.cong_ty_id = p_cong_ty and b.module_id = p_module
        and (b.ket_thuc_luc is null or (b.ket_thuc_luc >= v_tu and b.ket_thuc_luc < v_den) or (b.tao_luc >= v_tu and b.tao_luc < v_den))
        and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)) x
    left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = x.id),
  -- cùng một bộ cột cho ba cách nhóm: mỗi thẻ góp vào đúng một dòng của mỗi nhóm
  nhom as (
    select n.nhom, n.id, n.ten,
           count(*) filter (where la_moi) moi, count(*) filter (where la_mo) dang_mo,
           count(*) filter (where la_chot) chot, sum(gia_tri) filter (where la_chot) gia_tri,
           count(*) filter (where la_thua) thua, count(*) filter (where la_qua_han) qua_han,
           round(100.0 * count(*) filter (where la_chot) / nullif(count(*) filter (where la_chot or la_thua), 0)) ti_le_chot
    from the t
    cross join lateral (values ('nguoi', t.phu_trach_id::text, coalesce(t.ho_ten, 'Chưa giao')),
                               ('khu_vuc', t.khu_vuc_id::text, coalesce(t.khu_vuc, 'Chưa gán khu vực')),
                               ('nguon', t.nguon, t.nguon)) n(nhom, id, ten)
    group by 1, 2, 3)
  select jsonb_build_object(
    'tu', p_tu, 'den', p_den,
    'xem_tien', (select coalesce(bool_or(duoc_tien), false) from the),
    'tien_mot_phan', (select coalesce(bool_or(duoc_tien) and bool_or(not duoc_tien), false) from the),
    'tong', (select jsonb_build_object('moi', count(*) filter (where la_moi), 'dang_mo', count(*) filter (where la_mo),
               'chot', count(*) filter (where la_chot), 'gia_tri', sum(gia_tri) filter (where la_chot),
               'thua', count(*) filter (where la_thua), 'qua_han', count(*) filter (where la_qua_han),
               'ti_le_chot', round(100.0 * count(*) filter (where la_chot) / nullif(count(*) filter (where la_chot or la_thua), 0)))
             from the),
    'theo_nguoi', (select coalesce(jsonb_agg(to_jsonb(x) - 'nhom' order by chot desc, moi desc, ten), '[]') from nhom x where x.nhom = 'nguoi'),
    'theo_khu_vuc', (select coalesce(jsonb_agg(to_jsonb(x) - 'nhom' order by chot desc, moi desc, ten), '[]') from nhom x where x.nhom = 'khu_vuc'),
    'theo_nguon', (select coalesce(jsonb_agg(to_jsonb(x) - 'nhom' order by chot desc, moi desc, ten), '[]') from nhom x where x.nhom = 'nguon'),
    -- mỗi ngày trong kỳ một dòng (kể cả ngày 0) cho biểu đồ; quét lại CTE theo ngày — kỳ ≤ 366 ngày nên đủ nhanh
    'theo_ngay', (select jsonb_agg(jsonb_build_object('ngay', g.ngay::date, 'moi', s.moi, 'chot', s.chot) order by g.ngay)
                  from generate_series(p_tu, p_den, interval '1 day') g(ngay)
                  cross join lateral (select count(*) filter (where la_moi and (tao_luc at time zone 'Asia/Ho_Chi_Minh')::date = g.ngay::date) moi,
                                             count(*) filter (where la_chot and (ket_thuc_luc at time zone 'Asia/Ho_Chi_Minh')::date = g.ngay::date) chot
                                      from the) s)
  ) into kq;

  if (kq ->> 'xem_tien')::boolean then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma || ':bao_cao', 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return kq;
end $$;

revoke execute on function public.bao_cao_module(uuid, uuid, date, date) from public, anon;
grant execute on function public.bao_cao_module(uuid, uuid, date, date) to authenticated;

insert into public.schema_migrations (ten) values ('053_bao_cao_module');
commit;
