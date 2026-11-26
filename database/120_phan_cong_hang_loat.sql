-- 120: PHÂN CÔNG HÀNG LOẠT + NGƯỜI MẶC ĐỊNH THEO GIAI ĐOẠN (kế hoạch docs/14 mục #10; QLCV1: BulkStaffAssignPanel, 618)
--   1. thao_tac_hang_loat(ids, viec, du_lieu): một lệnh cho nhiều thẻ — giao phụ trách, thêm người tham gia, chuyển giai đoạn, đặt hạn.
--      SECURITY INVOKER: mỗi thẻ gọi lại đúng hàm một-thẻ đang có (sua_ban_ghi, dat_nguoi_ban_ghi, chuyen_buoc) nên quyền kiểm
--      từng thẻ như khi sửa tay. Thẻ lỗi không làm hỏng thẻ khác (khối exception riêng). Trả { thanh_cong, tu_choi, loi[] }.
--   2. module_buoc_nguoi: người mặc định của giai đoạn, theo CÔNG TY (người thuộc công ty, giai đoạn thuộc HST). Ghi: quản trị HST.
--      Trigger AFTER UPDATE OF buoc_id trên ban_ghi (không đụng chuyen_buoc): thẻ vào giai đoạn có người mặc định →
--      chưa có phụ trách thì giao người đầu; mọi người mặc định vào "tham gia" (như QLCV1 618). Người đã nghỉ ở công ty thì bỏ qua.
--      Thẻ mới tạo KHÔNG tự giao (chia lead / tao_the_khach vẫn quyết người nhận).
--   Hoàn tác: 120_phan_cong_hang_loat_rollback.sql.
begin;

-- ═════════════ 1. Thao tác hàng loạt ═════════════
create function public.thao_tac_hang_loat(p_ids uuid[], p_viec text, p_du_lieu jsonb default '{}') returns jsonb
language plpgsql security invoker set search_path = '' as $$
declare v_id uuid; v_ok int := 0; v_loi jsonb := '[]'; v_nguoi uuid[]; v_cu uuid[];
begin
  if p_viec not in ('phu_trach', 'tham_gia', 'buoc', 'han') then raise exception 'Thao tác không hợp lệ'; end if;
  if coalesce(cardinality(p_ids), 0) = 0 then raise exception 'Chưa chọn thẻ nào'; end if;
  if cardinality(p_ids) > 200 then raise exception 'Tối đa 200 thẻ một lần'; end if;
  if p_viec = 'tham_gia' then
    select array_agg(distinct x::uuid) into v_nguoi from jsonb_array_elements_text(coalesce(p_du_lieu -> 'nguoi', '[]')) x;
    if v_nguoi is null then raise exception 'Chọn người tham gia'; end if;
  elsif p_viec = 'buoc' and (p_du_lieu ->> 'buoc_id') is null then raise exception 'Chọn giai đoạn';
  end if;
  foreach v_id in array (select array_agg(distinct x) from unnest(p_ids) x) loop
    begin
      case p_viec
        when 'phu_trach' then perform public.sua_ban_ghi(v_id, jsonb_build_object('phu_trach_id', p_du_lieu -> 'phu_trach_id'));
        when 'han' then perform public.sua_ban_ghi(v_id, jsonb_build_object('han_chot', p_du_lieu -> 'han_chot'));
        when 'buoc' then perform public.chuyen_buoc(v_id, (p_du_lieu ->> 'buoc_id')::uuid, p_du_lieu ->> 'ly_do');
        when 'tham_gia' then
          select coalesce(array_agg(nhan_vien_id), '{}') into v_cu from public.ban_ghi_nguoi where ban_ghi_id = v_id and vai = 'tham_gia';
          perform public.dat_nguoi_ban_ghi(v_id, array(select distinct x from unnest(v_cu || v_nguoi) x));
      end case;
      v_ok := v_ok + 1;
    exception when others then
      v_loi := v_loi || jsonb_build_array(jsonb_build_object('id', v_id, 'loi', sqlerrm));
    end;
  end loop;
  return jsonb_build_object('thanh_cong', v_ok, 'tu_choi', jsonb_array_length(v_loi), 'loi', v_loi);
end $$;
revoke execute on function public.thao_tac_hang_loat(uuid[], text, jsonb) from public, anon;
grant execute on function public.thao_tac_hang_loat(uuid[], text, jsonb) to authenticated;

-- ═════════════ 2. Người mặc định theo giai đoạn ═════════════
create table public.module_buoc_nguoi (
  buoc_id uuid not null references public.module_buoc(id) on delete cascade,
  cong_ty_id uuid not null references public.cong_ty(id) on delete cascade,
  nhan_vien_id uuid not null references public.nhan_vien(id) on delete cascade,
  thu_tu int not null default 0,
  primary key (buoc_id, cong_ty_id, nhan_vien_id)
);
create index module_buoc_nguoi_ct_idx on public.module_buoc_nguoi (cong_ty_id, buoc_id);
alter table public.module_buoc_nguoi enable row level security;
create policy doc on public.module_buoc_nguoi for select to authenticated using (cong_ty_id in (select public.cong_ty_cua_toi()));
grant select on public.module_buoc_nguoi to authenticated;

-- Thay cả cấu hình của (module, công ty): p_ds = [{ buoc_id, nguoi: [nhan_vien_id theo thứ tự] }]. Giai đoạn không có trong mảng → xoá.
create function public.luu_nguoi_mac_dinh(p_module uuid, p_cong_ty uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_b jsonb; v_nv text; v_i int;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if not exists (select 1 from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = v_hst) then
    raise exception 'Công ty không thuộc hệ sinh thái này' using errcode = '42501';
  end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách không hợp lệ'; end if;
  delete from public.module_buoc_nguoi n using public.module_buoc b
  where b.id = n.buoc_id and b.module_id = p_module and n.cong_ty_id = p_cong_ty;
  for v_b in select * from jsonb_array_elements(p_ds) loop
    if not exists (select 1 from public.module_buoc where id = (v_b ->> 'buoc_id')::uuid and module_id = p_module) then
      raise exception 'Giai đoạn không thuộc module này';
    end if;
    if jsonb_array_length(coalesce(v_b -> 'nguoi', '[]')) > 10 then raise exception 'Tối đa 10 người mỗi giai đoạn'; end if;
    v_i := 0;
    for v_nv in select x from jsonb_array_elements_text(coalesce(v_b -> 'nguoi', '[]')) x loop
      v_i := v_i + 1;
      if not exists (select 1 from public.thanh_vien where nhan_vien_id = v_nv::uuid and cong_ty_id = p_cong_ty
          and tu_ngay <= (now() at time zone 'Asia/Ho_Chi_Minh')::date
          and (den_ngay is null or den_ngay >= (now() at time zone 'Asia/Ho_Chi_Minh')::date)) then
        raise exception 'Có người không thuộc công ty này';
      end if;
      insert into public.module_buoc_nguoi values ((v_b ->> 'buoc_id')::uuid, p_cong_ty, v_nv::uuid, v_i) on conflict do nothing;
    end loop;
  end loop;
end $$;
revoke execute on function public.luu_nguoi_mac_dinh(uuid, uuid, jsonb) from public, anon;
grant execute on function public.luu_nguoi_mac_dinh(uuid, uuid, jsonb) to authenticated;

create function public.giao_nguoi_mac_dinh() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_ds uuid[]; v_ly_do text := current_setting('app.ly_do', true);
begin
  select array_agg(n.nhan_vien_id order by n.thu_tu) into v_ds from public.module_buoc_nguoi n
  where n.buoc_id = new.buoc_id and n.cong_ty_id = new.cong_ty_id
    and exists (select 1 from public.thanh_vien tv where tv.nhan_vien_id = n.nhan_vien_id and tv.cong_ty_id = new.cong_ty_id
      and tv.tu_ngay <= (now() at time zone 'Asia/Ho_Chi_Minh')::date
      and (tv.den_ngay is null or tv.den_ngay >= (now() at time zone 'Asia/Ho_Chi_Minh')::date));
  if v_ds is null then return null; end if;
  if new.phu_trach_id is null then
    perform set_config('app.ly_do', 'Tự giao người mặc định của giai đoạn', true);
    update public.ban_ghi set phu_trach_id = v_ds[1] where id = new.id and phu_trach_id is null;
    perform set_config('app.ly_do', coalesce(v_ly_do, ''), true);  -- trả lý do của lần chuyển giai đoạn cho nhật ký chạy sau
  end if;
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
  select new.id, x, 'tham_gia' from unnest(v_ds) x where x is distinct from coalesce(new.phu_trach_id, v_ds[1])
  on conflict (ban_ghi_id, nhan_vien_id) do nothing;
  return null;
end $$;
revoke execute on function public.giao_nguoi_mac_dinh() from public, anon, authenticated;
create trigger giao_nguoi_mac_dinh after update of buoc_id on public.ban_ghi
  for each row when (new.buoc_id is distinct from old.buoc_id) execute function public.giao_nguoi_mac_dinh();

insert into public.schema_migrations (ten) values ('120_phan_cong_hang_loat');
commit;
