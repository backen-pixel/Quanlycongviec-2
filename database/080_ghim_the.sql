-- 080: GHIM THẺ theo từng người (docs/14 #6, phiên E)
--   · ban_ghi_ghim (nhan_vien_id, ban_ghi_id): mỗi người tự ghim thẻ mình thấy; người khác không thấy ghim của nhau.
--   · ghim_ban_ghi(p_id, p_ghim): ghim / bỏ ghim — cần quyền xem thẻ. Không ghi nhật ký (sở thích cá nhân, không đổi thẻ).
--   · ds_ban_ghi (thân hiện tại trên DB: 077 trường + nhãn) trả thêm 'ghim' và xếp thẻ ghim lên đầu (ghim mới nhất trước) → đầu cột Kanban và đầu Danh sách.
--   Hoàn tác: 080_ghim_the_rollback.sql.
begin;

create table public.ban_ghi_ghim (
  nhan_vien_id uuid not null references public.nhan_vien(id) on delete cascade,
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  luc timestamptz not null default now(),
  primary key (nhan_vien_id, ban_ghi_id)
);
create index ban_ghi_ghim_bg_idx on public.ban_ghi_ghim (ban_ghi_id);
alter table public.ban_ghi_ghim enable row level security;
create policy doc on public.ban_ghi_ghim for select to authenticated using (nhan_vien_id = public.toi());
revoke all on public.ban_ghi_ghim from anon, authenticated;
grant select on public.ban_ghi_ghim to authenticated;

create function public.ghim_ban_ghi(p_id uuid, p_ghim boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if public.toi() is null or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền với bản ghi này' using errcode = '42501'; end if;
  if p_ghim then
    insert into public.ban_ghi_ghim (nhan_vien_id, ban_ghi_id) values (public.toi(), p_id) on conflict do nothing;
  else
    delete from public.ban_ghi_ghim where nhan_vien_id = public.toi() and ban_ghi_id = p_id;
  end if;
end $$;
revoke execute on function public.ghim_ban_ghi(uuid, boolean) from public, anon;
grant execute on function public.ghim_ban_ghi(uuid, boolean) to authenticated;

-- như thân trên DB (077), thêm: 'ghim' + thẻ ghim lên đầu
CREATE OR REPLACE FUNCTION public.ds_ban_ghi(p_cong_ty uuid, p_module uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_ma text; v_co_tien boolean;
begin
  select ma into v_ma from public.module where id = p_module;
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'buoc_id', b.buoc_id, 'phu_trach_id', b.phu_trach_id,
      'phu_trach', nv.ho_ten, 'han_chot', b.han_chot, 'uu_tien', b.uu_tien, 'phong_ban_id', b.phong_ban_id, 'khu_vuc_id', b.khu_vuc_id,
      'tao_luc', b.tao_luc, 'cap_nhat_luc', b.cap_nhat_luc, 'ket_thuc_luc', b.ket_thuc_luc,
      'so_binh_luan', (select count(*) from public.ban_ghi_binh_luan x where x.ban_ghi_id = b.id),
      'kenh', kh.kenh, 'tin_chua_doc', kh.chua_doc, 'trang', kh.trang, 'tin_cuoi_khach', kh.tin_cuoi, 'nguon', d.nguon, 'khach_ten', d.ten, 'khach_sdt', d.sdt, 'dia_chi', d.dia_chi,
      'truong', b.truong, 'nhan', (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'ten', n.ten, 'mau', n.mau) order by n.thu_tu), '[]')
        from public.ban_ghi_nhan bn join public.module_nhan n on n.id = bn.nhan_id where bn.ban_ghi_id = b.id),
      'gia_tri', case when t.duoc then nc.gia_tri end, 'xem_tien', t.duoc,
      'ghim', g.ban_ghi_id is not null) order by g.ban_ghi_id is not null desc, g.luc desc, b.cap_nhat_luc desc), '[]'),
    coalesce(bool_or(t.duoc and nc.gia_tri is not null), false)
  into v, v_co_tien
  from public.ban_ghi b
  left join public.nhan_vien nv on nv.id = b.phu_trach_id
  left join public.doi_tac d on d.id = b.doi_tac_id
  left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = b.id
  left join public.ban_ghi_ghim g on g.ban_ghi_id = b.id and g.nhan_vien_id = public.toi()
  cross join lateral (select public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) as duoc) t
  cross join lateral (
    select coalesce(jsonb_agg(distinct k.kenh), '[]') as kenh,
           coalesce(jsonb_agg(distinct k.ten), '[]') as trang,
           max(h.tin_cuoi_khach) as tin_cuoi,
           least(coalesce(sum(case when h.tin_cuoi_khach > coalesce(h.doc_luc, '-infinity') then
             (select count(*) from (select 1 from public.kh_tin_nhan m
                where m.hoi_thoai_id = h.id and m.chieu = 'vao' and m.luc > coalesce(h.doc_luc, '-infinity') limit 99) z)
           else 0 end), 0), 99) as chua_doc
    from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
    where h.ban_ghi_id = b.id) kh
  where b.cong_ty_id = p_cong_ty and b.module_id = p_module
    and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
  if v_co_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return v;
end $function$;

insert into public.schema_migrations (ten) values ('080_ghim_the');
commit;
