-- DOI-AI
-- 608 (T-500, soát bù PR #29: SB29-d5; .team/kiem-duyet/T-soat-bu-29-tong.md mục 2.3): sao_chep_pipeline chép ĐỦ cờ giai đoạn.
--   Lỗi: 292 (thân 260) chỉ chép tới tao_san_xuat / so_ngay_truoc_lap; không chép tao_ldvc (bàn giao Lắp đặt), cong_giao_hang (cổng thu đủ tiền trước giao hàng, 460),
--     dong_het_viec, dong_bo_crm (262) và giai_doan_tt (403). Pipeline chép sang công ty / khu vực mới mất cổng thu đủ tiền trước khi giao hàng và các cờ tự động.
--   Sửa: chép thêm 5 cột ở cả hai đường (cập nhật giai đoạn đã có theo ma_chuan, thêm giai đoạn mới). Cờ nào nguồn không đặt thì đích cũng tắt / trống như các cờ khác.
--   Thân = bản 292 của pkmax-bit + CHỈ CHÈN ba mảnh đánh dấu /* 608 */. Không đổi chữ ký / quyền (quản trị HST như cũ).
--   SIẾT (thêm cổng giao hàng cho pipeline chép; không ai thấy thêm gì). Lui: 608_chep_pipeline_du_co_rollback.sql. Test: database/tests/608_chep_pipeline_du_co.test.sql.
begin;

-- sao_chep_pipeline (thân 292 + 608 chỉ chèn khối, đánh dấu /* 608 */)
create or replace function public.sao_chep_pipeline(p_nguon uuid, p_cong_ty uuid, p_khu_vuc uuid, p_ten text) returns uuid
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
  select id into v_id from public.module_pipeline where module_id = n.module_id and cong_ty_id = p_cong_ty and khu_vuc_id is not distinct from p_khu_vuc
    and phan_loai is null;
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
    update public.module_buoc set ten = s.ten, loai = s.loai, thu_tu = s.thu_tu, han_ngay = s.han_ngay, nhom = s.nhom, chuyen_sang = s.chuyen_sang,
      bat_han = s.bat_han, tao_lich_hen = s.tao_lich_hen, cho_tra_ve = s.cho_tra_ve, doanh_thu = s.doanh_thu, mau = s.mau,
      tao_san_xuat = s.tao_san_xuat, so_ngay_truoc_lap = s.so_ngay_truoc_lap /* 608 */ , tao_ldvc = s.tao_ldvc, cong_giao_hang = s.cong_giao_hang, dong_het_viec = s.dong_het_viec, dong_bo_crm = s.dong_bo_crm, giai_doan_tt = s.giai_doan_tt /* 608 */
    where pipeline_id = v_id and dang_hoat_dong and ma_chuan = s.ma_chuan;
    if not found then
      insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, han_ngay, nhom, chuyen_sang, ma_chuan,
                                      bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau, tao_san_xuat, so_ngay_truoc_lap /* 608 */ , tao_ldvc, cong_giao_hang, dong_het_viec, dong_bo_crm, giai_doan_tt /* 608 */)
      values (s.module_id, s.he_sinh_thai_id, v_id, s.ten, s.loai, s.thu_tu, s.han_ngay, s.nhom, s.chuyen_sang, s.ma_chuan,
              s.bat_han, s.tao_lich_hen, s.cho_tra_ve, s.doanh_thu, s.mau, s.tao_san_xuat, s.so_ngay_truoc_lap /* 608 */ , s.tao_ldvc, s.cong_giao_hang, s.dong_het_viec, s.dong_bo_crm, s.giai_doan_tt /* 608 */);
    end if;
  end loop;
  perform public.dua_the_ve_pipeline(n.module_id, p_cong_ty, 'Áp pipeline chép từ "' || n.ten || '"');
  return v_id;
end $$;
revoke all on function public.sao_chep_pipeline(uuid, uuid, uuid, text) from public, anon;
grant execute on function public.sao_chep_pipeline(uuid, uuid, uuid, text) to authenticated;


insert into public.schema_migrations (ten) values ('608_chep_pipeline_du_co');

commit;
