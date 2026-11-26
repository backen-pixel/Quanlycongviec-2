-- 238: XOÁ PIPELINE RIÊNG, SAO CHÉP PIPELINE GIỮA CÔNG TY / KHU VỰC (QLCV1: CompanyCrmRegionsPage, clone pipeline Phúc Đạt → VPT / Metalla bằng migration)
--   1. dua_the_ve_pipeline (nội bộ): thẻ của module ở một công ty đang đứng ở giai đoạn KHÔNG thuộc pipeline đang áp cho nó
--      (pipeline_cua 110) hoặc giai đoạn đã ngừng → sang giai đoạn của pipeline đúng: cùng mã chuẩn > cùng nhóm + cùng loại
--      (giữ trạng thái đóng / mở) > cùng nhóm, không huỷ > cột bắt đầu. Ghi lý do vào nhật ký (app.ly_do).
--   2. sao_chep_pipeline(nguồn, công ty, khu vực, tên): chỗ đích chưa có pipeline riêng → tạo; đã có → thay bộ giai đoạn bằng bản chép
--      (dòng cùng mã được sửa lại, giữ id; mã không còn → ngừng dùng). Chép cả hạn xử lý. Rồi dời thẻ (1).
--      Dùng cho "Sao chép pipeline" và "Đặt làm pipeline của công ty" (đích = công ty, không khu vực).
--   3. xoa_pipeline: chỉ pipeline của công ty / khu vực (không xoá mặc định). Ngừng pipeline, dời thẻ về pipeline đang áp (1),
--      xoá người mặc định theo giai đoạn của nó, rồi xoá hẳn giai đoạn + pipeline (để chỗ đó tạo lại được). Chặn nếu quy tắc KPI
--      hoặc mục báo cáo ngày còn trỏ tới giai đoạn của nó.
--   Hoàn tác: 238_xoa_sao_chep_pipeline_rollback.sql.
begin;

create function public.dua_the_ve_pipeline(p_module uuid, p_cong_ty uuid, p_ly_do text) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_n int;
begin
  perform set_config('app.ly_do', left(p_ly_do, 200), true);
  with can as (
    select b.id, o.ma_chuan, o.nhom, o.loai, public.pipeline_cua(b.module_id, b.cong_ty_id, b.khu_vuc_id) as pl
    from public.ban_ghi b join public.module_buoc o on o.id = b.buoc_id
    where b.module_id = p_module and b.cong_ty_id = p_cong_ty
  ), doi as (
    select c.id, coalesce(
      (select n.id from public.module_buoc n where n.pipeline_id = c.pl and n.dang_hoat_dong and n.ma_chuan = c.ma_chuan limit 1),
      (select n.id from public.module_buoc n where n.pipeline_id = c.pl and n.dang_hoat_dong and n.nhom is not distinct from c.nhom and n.loai = c.loai order by n.thu_tu limit 1),
      (select n.id from public.module_buoc n where n.pipeline_id = c.pl and n.dang_hoat_dong and n.nhom is not distinct from c.nhom and n.loai <> 'huy' order by n.thu_tu limit 1),
      (select n.id from public.module_buoc n where n.pipeline_id = c.pl and n.dang_hoat_dong and n.loai = 'bat_dau' limit 1)) as moi
    from can c
    where not exists (select 1 from public.module_buoc s where s.id = (select buoc_id from public.ban_ghi where id = c.id) and s.pipeline_id = c.pl and s.dang_hoat_dong)
  )
  update public.ban_ghi b set buoc_id = d.moi, cap_nhat_luc = now() from doi d where b.id = d.id and d.moi is not null and b.buoc_id is distinct from d.moi;
  get diagnostics v_n = row_count;
  return v_n;
end $$;
revoke all on function public.dua_the_ve_pipeline(uuid, uuid, text) from public, anon, authenticated;

create function public.sao_chep_pipeline(p_nguon uuid, p_cong_ty uuid, p_khu_vuc uuid, p_ten text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare n public.module_pipeline; v_id uuid; v_ten text; s record; v_dung text[];
begin
  select * into n from public.module_pipeline where id = p_nguon and dang_hoat_dong;
  if not found then raise exception 'Không có pipeline nguồn này'; end if;
  perform public.kiem_quan_tri_hst(n.he_sinh_thai_id);
  if not exists (select 1 from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = n.he_sinh_thai_id) then
    raise exception 'Công ty không thuộc hệ sinh thái của module';
  end if;
  if not exists (select 1 from public.cong_ty_module where cong_ty_id = p_cong_ty and module_id = n.module_id) then
    raise exception 'Công ty đích chưa dùng module này';
  end if;
  if p_khu_vuc is not null and not exists (select 1 from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong) then
    raise exception 'Khu vực không thuộc công ty này';
  end if;
  select id into v_id from public.module_pipeline where module_id = n.module_id and cong_ty_id = p_cong_ty and khu_vuc_id is not distinct from p_khu_vuc;
  if v_id = p_nguon then raise exception 'Nguồn và đích là cùng một pipeline'; end if;
  v_ten := left(coalesce(nullif(trim(p_ten), ''), (select ten from public.khu_vuc where id = p_khu_vuc), (select ten from public.cong_ty where id = p_cong_ty)), 120);
  if v_id is null then
    insert into public.module_pipeline (module_id, he_sinh_thai_id, cong_ty_id, khu_vuc_id, ten)
    values (n.module_id, n.he_sinh_thai_id, p_cong_ty, p_khu_vuc, v_ten) returning id into v_id;
  else
    update public.module_pipeline set dang_hoat_dong = true, ten = case when nullif(trim(p_ten), '') is not null then v_ten else ten end where id = v_id;
  end if;

  v_dung := array(select ma_chuan from public.module_buoc where pipeline_id = p_nguon and dang_hoat_dong);
  -- mã không còn trong nguồn → ngừng (thẻ đang ở đó được dời ở bước cuối)
  update public.module_buoc set dang_hoat_dong = false where pipeline_id = v_id and dang_hoat_dong and not (ma_chuan = any (v_dung));
  for s in select * from public.module_buoc where pipeline_id = p_nguon and dang_hoat_dong order by thu_tu loop
    update public.module_buoc set ten = s.ten, loai = s.loai, thu_tu = s.thu_tu, han_ngay = s.han_ngay, nhom = s.nhom, chuyen_sang = s.chuyen_sang
    where pipeline_id = v_id and dang_hoat_dong and ma_chuan = s.ma_chuan;
    if not found then
      insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, han_ngay, nhom, chuyen_sang, ma_chuan)
      values (s.module_id, s.he_sinh_thai_id, v_id, s.ten, s.loai, s.thu_tu, s.han_ngay, s.nhom, s.chuyen_sang, s.ma_chuan);
    end if;
  end loop;
  perform public.dua_the_ve_pipeline(n.module_id, p_cong_ty, 'Áp pipeline chép từ "' || n.ten || '"');
  return v_id;
end $$;
revoke all on function public.sao_chep_pipeline(uuid, uuid, uuid, text) from public, anon;
grant execute on function public.sao_chep_pipeline(uuid, uuid, uuid, text) to authenticated;

create function public.xoa_pipeline(p_pipeline uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare pl public.module_pipeline;
begin
  select * into pl from public.module_pipeline where id = p_pipeline;
  if not found then raise exception 'Không có pipeline này'; end if;
  perform public.kiem_quan_tri_hst(pl.he_sinh_thai_id);
  if pl.cong_ty_id is null then raise exception 'Không xoá được pipeline mặc định của hệ sinh thái'; end if;
  if exists (select 1 from public.kpi_quy_tac q join public.module_buoc s on s.id = q.buoc_id where s.pipeline_id = p_pipeline) then
    raise exception 'Còn quy tắc KPI gắn giai đoạn của pipeline này — sửa ở tab KPI trước';
  end if;
  if exists (select 1 from public.bcn_muc x join public.module_buoc s on s.id = x.buoc_id where s.pipeline_id = p_pipeline) then
    raise exception 'Còn mục báo cáo ngày gắn giai đoạn của pipeline này — sửa mẫu báo cáo ngày trước';
  end if;
  update public.module_pipeline set dang_hoat_dong = false where id = p_pipeline;
  perform public.dua_the_ve_pipeline(pl.module_id, pl.cong_ty_id, 'Xoá pipeline "' || pl.ten || '"');
  if exists (select 1 from public.ban_ghi b join public.module_buoc s on s.id = b.buoc_id where s.pipeline_id = p_pipeline) then
    raise exception 'Còn thẻ chưa dời được khỏi pipeline này';
  end if;
  delete from public.module_buoc_nguoi where buoc_id in (select id from public.module_buoc where pipeline_id = p_pipeline);
  delete from public.module_buoc where pipeline_id = p_pipeline;
  delete from public.module_pipeline where id = p_pipeline;
end $$;
revoke all on function public.xoa_pipeline(uuid) from public, anon;
grant execute on function public.xoa_pipeline(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('238_xoa_sao_chep_pipeline');
commit;
