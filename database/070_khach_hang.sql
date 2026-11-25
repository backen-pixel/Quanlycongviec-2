-- 070: TRANG KHÁCH HÀNG (docs/14 #4) — danh sách khách (doi_tac) của một công ty và chi tiết một khách kèm thẻ + hội thoại.
--   · Chỉ trả khách người hỏi xem được (xem_duoc_doi_tac, 029); thẻ / hội thoại trong chi tiết cũng lọc theo quyền từng cái.
--   · sdt9(): 9 số cuối của SĐT (0903…, +84903…, 84903… là một số) — dùng để so trùng (gộp, 071) và so số bị chặn (072).
--   · Hội thoại của khách = hội thoại của chính khách đó HOẶC gắn vào một thẻ của khách (lead tự chuyển công ty 037:
--     hội thoại ở lại khách bên Marketing chung nhưng gắn thẻ CRM).
--   Sửa / tạo khách dùng luu_doi_tac (029). Hoàn tác: 070_khach_hang_rollback.sql.
begin;

create function public.sdt9(p text) returns text
language sql immutable set search_path = '' as $$
  select case when length(x) >= 9 then right(x, 9) end from (select regexp_replace(coalesce(p, ''), '\D', '', 'g') x) s
$$;
create index doi_tac_sdt9_idx on public.doi_tac (cong_ty_id, public.sdt9(sdt)) where sdt is not null;

-- Danh sách khách: tìm theo tên / SĐT / email; p_loc: {nguon, loai, the: 'co'|'chua', trung: true}. Trả {tong, ds, cac_nguon}.
-- so_the / so_trung chỉ đếm thẻ / khách người hỏi xem được.
create function public.ds_doi_tac(p_cong_ty uuid, p_tim text, p_loc jsonb, p_tu int, p_so int) returns jsonb
language sql stable security definer set search_path = '' as $$
  with x as (
    select d.id, d.ten, d.sdt, d.email, d.loai, d.nguon, d.tao_luc, d.cap_nhat_luc, public.sdt9(d.sdt) s9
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
    'tong', (select count(*) from z),
    'cac_nguon', coalesce((select jsonb_agg(distinct nguon) from x where nguon is not null), '[]'),
    'ds', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'ten', p.ten, 'sdt', p.sdt, 'email', p.email, 'loai', p.loai,
                     'nguon', p.nguon, 'tao_luc', p.tao_luc, 'cap_nhat_luc', p.cap_nhat_luc, 'so_the', p.so_the, 'so_trung', p.so_trung) order by p.rn)
                   from (select z.*, row_number() over (order by case when (p_loc ->> 'trung')::boolean then z.s9 end, z.cap_nhat_luc desc, z.id) rn
                         from z order by rn offset greatest(coalesce(p_tu, 0), 0) limit least(greatest(coalesce(p_so, 50), 1), 100)) p), '[]'))
$$;

-- Chi tiết khách: hồ sơ + kênh, thẻ xem được (an_the = số thẻ không xem được), hội thoại xem được, khách trùng SĐT xem được.
-- Không xem được khách → null (backend trả 404).
create function public.chi_tiet_doi_tac(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare d public.doi_tac;
begin
  select * into d from public.doi_tac where id = p_id;
  if not found or not public.xem_duoc_doi_tac(p_id) then return null; end if;
  return jsonb_build_object(
    'khach', jsonb_build_object('id', d.id, 'cong_ty_id', d.cong_ty_id, 'loai', d.loai, 'ten', d.ten, 'sdt', d.sdt, 'email', d.email,
      'dia_chi', d.dia_chi, 'ghi_chu', d.ghi_chu, 'nguon', d.nguon, 'tao_luc', d.tao_luc, 'cap_nhat_luc', d.cap_nhat_luc,
      'kenh', coalesce((select jsonb_agg(jsonb_build_object('kenh', k.kenh, 'ten_hien_thi', k.ten_hien_thi)) from public.doi_tac_kenh k where k.doi_tac_id = d.id), '[]')),
    'duoc_sua', public.sua_duoc_doi_tac(d.id),
    'the', coalesce((select jsonb_agg(jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'module_ma', m.ma, 'module_ten', m.ten,
              'buoc', bu.ten, 'loai', bu.loai, 'nhom', bu.nhom, 'phu_trach', nv.ho_ten, 'tao_luc', b.tao_luc, 'ket_thuc_luc', b.ket_thuc_luc)
              order by b.tao_luc desc)
            from public.ban_ghi b join public.module m on m.id = b.module_id
            left join public.module_buoc bu on bu.id = b.buoc_id left join public.nhan_vien nv on nv.id = b.phu_trach_id
            where b.doi_tac_id = d.id and public.co_quyen_ban_ghi(b.id, 'xem')), '[]'),
    'an_the', (select count(*) from public.ban_ghi b where b.doi_tac_id = d.id and not public.co_quyen_ban_ghi(b.id, 'xem')),
    'hoi_thoai', coalesce((select jsonb_agg(jsonb_build_object('id', h.id, 'kenh', k.kenh, 'trang', k.ten, 'ban_ghi_id', h.ban_ghi_id,
              'module_ma', (select m.ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = h.ban_ghi_id),
              'tin_cuoi_luc', h.tin_cuoi_luc, 'tin_cuoi_khach', h.tin_cuoi_khach,
              'so_tin', (select count(*) from public.kh_tin_nhan t where t.hoi_thoai_id = h.id)) order by h.tin_cuoi_luc desc nulls last)
            from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
            where (h.doi_tac_id = d.id or h.ban_ghi_id in (select b.id from public.ban_ghi b where b.doi_tac_id = d.id))
              and public.quyen_hoi_thoai(h.id, 'xem')), '[]'),
    'trung', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'ten', x.ten, 'sdt', x.sdt, 'nguon', x.nguon, 'tao_luc', x.tao_luc,
              'so_the', (select count(*) from public.ban_ghi b where b.doi_tac_id = x.id and public.co_quyen_ban_ghi(b.id, 'xem'))) order by x.tao_luc)
            from public.doi_tac x
            where x.cong_ty_id = d.cong_ty_id and x.id <> d.id and public.sdt9(x.sdt) = public.sdt9(d.sdt) and public.xem_duoc_doi_tac(x.id)), '[]'));
end $$;

revoke execute on function public.ds_doi_tac(uuid, text, jsonb, int, int), public.chi_tiet_doi_tac(uuid) from public, anon;
grant execute on function public.ds_doi_tac(uuid, text, jsonb, int, int), public.chi_tiet_doi_tac(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('070_khach_hang');
commit;
