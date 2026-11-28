-- 273: TÀI LIỆU TỪ CRM (theo QLCV1 "Chia sẻ sang xưởng / VC" + khối "Tài liệu từ CRM" ở chi tiết dự án Sản xuất).
--   · ban_ghi_tep.chia_se_xuong: Sale (quyền sửa deal) chọn tệp của thẻ CRM chia sẻ cho xưởng / lắp đặt. Chưa chia sẻ thì không ai ngoài deal thấy.
--   · Ai xem được một thẻ Sản xuất / Lắp đặt nối từ deal (đi xuống tối đa 3 tầng, chỉ qua thẻ Sản xuất / Lắp đặt) thì đọc được tệp đã chia sẻ
--     của deal đó — kể cả xưởng ở công ty khác: tep_tu_crm (danh sách) + chính sách kho qlcv_ban_ghi_tep_chia_se (tải / xem).
--   · ds_tep_ban_ghi trả thêm chia_se_xuong (thân 240 + khoá mới).
--   NỚI quyền dữ liệu khách có kiểm soát (CLAUDE.md 2.5): test chéo công ty ở tests/273_tep_chia_se_xuong.test.sql.
--   Hoàn tác: 273_tep_chia_se_xuong_rollback.sql.
begin;

alter table public.ban_ghi_tep add column chia_se_xuong boolean not null default false;

-- Người hỏi xem được ít nhất một thẻ Sản xuất / Lắp đặt nối từ deal (chuỗi chỉ đi qua thẻ Sản xuất / Lắp đặt, ≤ 3 tầng)
create function public.xem_duoc_qua_lenh(p_deal uuid) returns boolean
language sql stable security definer set search_path to '' as $function$
  with recursive c(id, sau) as (
    select b.id, 1 from public.ban_ghi_lien_ket lk join public.ban_ghi b on b.id = lk.dich_id join public.module m on m.id = b.module_id
    where lk.nguon_id = p_deal and m.ma in ('san_xuat', 'ldvc')
    union all
    select b.id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id join public.ban_ghi b on b.id = lk.dich_id
    join public.module m on m.id = b.module_id where c.sau < 3 and m.ma in ('san_xuat', 'ldvc'))
  select exists (select 1 from c join public.ban_ghi b on b.id = c.id where b.da_xoa_luc is null and public.co_quyen_ban_ghi(b.id, 'xem'))
$function$;

create function public.tep_chia_se_xem_duoc(p_duong text) returns boolean
language sql stable security definer set search_path to '' as $function$
  select exists (select 1 from public.ban_ghi_tep t where t.duong = p_duong and t.chia_se_xuong and public.xem_duoc_qua_lenh(t.ban_ghi_id))
$function$;

create policy qlcv_ban_ghi_tep_chia_se on storage.objects for select to authenticated
  using (bucket_id = 'ban_ghi' and public.tep_chia_se_xem_duoc(name));

create function public.chia_se_tep(p_id uuid, p_chia_se boolean) returns void
language plpgsql security definer set search_path to '' as $function$
declare t public.ban_ghi_tep;
begin
  select * into t from public.ban_ghi_tep where id = p_id;
  if not found or not public.co_quyen_ban_ghi(t.ban_ghi_id, 'sua') then raise exception 'Cần quyền sửa thẻ để chia sẻ tệp' using errcode = '42501'; end if;
  if (select m.ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = t.ban_ghi_id) <> 'crm' then
    raise exception 'Chỉ chia sẻ tệp của thẻ CRM sang xưởng / lắp đặt';
  end if;
  update public.ban_ghi_tep set chia_se_xuong = coalesce(p_chia_se, false) where id = p_id;
end $function$;

-- Tệp đã chia sẻ của deal gốc, đọc từ thẻ Sản xuất / Lắp đặt
create function public.tep_tu_crm(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare v_deal uuid;
begin
  if not public.co_quyen_ban_ghi(p_the, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  if (select m.ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_the) not in ('san_xuat', 'ldvc') then
    raise exception 'Tài liệu từ CRM xem ở thẻ Sản xuất / Lắp đặt';
  end if;
  v_deal := public.the_deal_goc(p_the);
  return (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'duong', t.duong, 'ten', t.ten, 'loai', t.loai, 'co', t.co, 'nhom', t.nhom,
      'ghi_chu', t.ghi_chu, 'nguoi_tao', nv.ho_ten, 'tao_luc', t.tao_luc) order by t.nhom, t.tao_luc desc), '[]')
    from public.ban_ghi_tep t left join public.nhan_vien nv on nv.id = t.tao_boi
    where v_deal is not null and t.ban_ghi_id = v_deal and t.chia_se_xuong);
end $function$;

create or replace function public.ds_tep_ban_ghi(p_ban_ghi uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'duong', t.duong, 'ten', t.ten, 'loai', t.loai, 'co', t.co, 'nhom', t.nhom,
      'ghi_chu', t.ghi_chu, 'tao_boi', t.tao_boi, 'nguoi_tao', nv.ho_ten, 'tao_luc', t.tao_luc, 'viec_id', t.viec_id, 'viec', v.tieu_de,
      'chia_se_xuong', t.chia_se_xuong) order by t.tao_luc desc), '[]')
    from public.ban_ghi_tep t left join public.nhan_vien nv on nv.id = t.tao_boi left join public.ban_ghi_viec v on v.id = t.viec_id
    where t.ban_ghi_id = p_ban_ghi);
end $$;

revoke execute on function public.xem_duoc_qua_lenh(uuid) from public, anon, authenticated;
revoke execute on function public.chia_se_tep(uuid, boolean), public.tep_tu_crm(uuid) from public, anon;
grant execute on function public.chia_se_tep(uuid, boolean), public.tep_tu_crm(uuid) to authenticated;
-- chính sách kho gọi hàm này dưới quyền người dùng
revoke execute on function public.tep_chia_se_xem_duoc(text) from public, anon;
grant execute on function public.tep_chia_se_xem_duoc(text) to authenticated;

commit;
