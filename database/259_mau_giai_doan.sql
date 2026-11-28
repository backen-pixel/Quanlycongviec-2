-- 259: MÀU GIAI ĐOẠN PIPELINE (đặt ở Cài đặt → Pipeline): module_buoc.mau ∈ ('xam', 'lam', 'cham', 'tim', 'hong', 'do', 'cam', 'vang', 'xanh', 'luc') — null = theo loại giai đoạn
--   (thắng xanh lục, huỷ đỏ, còn lại màu chủ đạo). luu_buoc_pipeline nhận khoá mau (không gửi = giữ); sao_chep_pipeline / tao_pipeline chép màu.
--   Giao diện tô chấm + viền trên cột Kanban, tiến trình thẻ. Hoàn tác: 259_mau_giai_doan_rollback.sql.
begin;

alter table public.module_buoc add column mau text constraint module_buoc_mau_check check (mau is null or mau in ('xam', 'lam', 'cham', 'tim', 'hong', 'do', 'cam', 'vang', 'xanh', 'luc'));

CREATE OR REPLACE FUNCTION public.luu_buoc_pipeline(p_pipeline uuid, p_buoc jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_b jsonb; v_i int := 0; v_ds jsonb := '[]'; v_nhom text; v_cs text; v_truoc text; v_hang int := 0; v_h int; v_ma text; v_dung text[];
        pl public.module_pipeline;
begin
  select * into pl from public.module_pipeline where id = p_pipeline;
  if not found then raise exception 'Không có pipeline này'; end if;
  if jsonb_typeof(p_buoc) <> 'array' or jsonb_array_length(p_buoc) = 0 then raise exception 'Module cần ít nhất một giai đoạn'; end if;
  if jsonb_array_length(p_buoc) > 30 then raise exception 'Tối đa 30 giai đoạn'; end if;
  if (select count(*) from jsonb_array_elements(p_buoc) b where b ->> 'loai' = 'bat_dau') <> 1 then
    raise exception 'Cần đúng một giai đoạn bắt đầu';
  end if;
  if exists (select 1 from jsonb_array_elements(p_buoc) b where nullif(b ->> 'ma_chuan', '') !~ '^[a-z0-9_]{1,40}$') then
    raise exception 'Mã chuẩn chỉ gồm chữ thường a–z, số và _ (tối đa 40 ký tự)';
  end if;
  -- 241: cờ giai đoạn
  if exists (select 1 from jsonb_array_elements(p_buoc) b where nullif(b ->> 'doanh_thu', '') not in ('du_kien', 'da_ky', 'hoan_thanh')) then
    raise exception 'Loại doanh thu không hợp lệ';
  end if;
  if exists (select 1 from jsonb_array_elements(p_buoc) b cross join unnest(array['bat_han', 'tao_lich_hen', 'cho_tra_ve']) k
             where b ? k and jsonb_typeof(b -> k) not in ('boolean', 'null')) then
    raise exception 'Cờ giai đoạn không hợp lệ';
  end if;
  -- 259: màu giai đoạn (để trống = theo loại giai đoạn)
  if exists (select 1 from jsonb_array_elements(p_buoc) b where nullif(b ->> 'mau', '') not in ('xam', 'lam', 'cham', 'tim', 'hong', 'do', 'cam', 'vang', 'xanh', 'luc')) then
    raise exception 'Màu giai đoạn không hợp lệ';
  end if;
  v_dung := array(select b ->> 'ma_chuan' from jsonb_array_elements(p_buoc) b where nullif(b ->> 'ma_chuan', '') is not null)
         || array(select ma_chuan from public.module_buoc where pipeline_id = p_pipeline and dang_hoat_dong);
  -- điền nhom / chuyen_sang / ma_chuan còn thiếu (thiếu khoá = giữ giá trị đang lưu)
  for v_b in select * from jsonb_array_elements(p_buoc) loop
    v_i := v_i + 1;
    v_nhom := case when v_b ? 'nhom' then nullif(v_b ->> 'nhom', '')
                   else coalesce((select nhom from public.module_buoc where id::text = v_b ->> 'id' and pipeline_id = p_pipeline), v_truoc) end;
    v_cs := case when v_b ? 'chuyen_sang' then nullif(v_b ->> 'chuyen_sang', '')
                 else (select chuyen_sang from public.module_buoc where id::text = v_b ->> 'id' and pipeline_id = p_pipeline) end;
    v_ma := coalesce(nullif(v_b ->> 'ma_chuan', ''), (select ma_chuan from public.module_buoc where id::text = v_b ->> 'id' and pipeline_id = p_pipeline));
    if v_ma is null then
      v_ma := 'b' || v_i;
      if v_ma = any(v_dung) then v_ma := v_ma || '_' || substr(md5(random()::text), 1, 4); end if;
      v_dung := v_dung || v_ma;
    end if;
    v_truoc := v_nhom;
    v_ds := v_ds || jsonb_build_array(v_b || jsonb_build_object('nhom', v_nhom, 'chuyen_sang', v_cs, 'ma_chuan', v_ma));
  end loop;
  if exists (select 1 from jsonb_array_elements(v_ds) b group by b ->> 'ma_chuan' having count(*) > 1) then
    raise exception 'Hai giai đoạn trùng mã chuẩn "%"',
      (select b ->> 'ma_chuan' from jsonb_array_elements(v_ds) b group by b ->> 'ma_chuan' having count(*) > 1 limit 1);
  end if;
  if exists (select 1 from jsonb_array_elements(v_ds) b where b ->> 'nhom' is not null) then
    if exists (select 1 from jsonb_array_elements(v_ds) b where b ->> 'nhom' is null or b ->> 'nhom' not in ('lead', 'deal', 'khach')) then
      raise exception 'Mỗi giai đoạn phải thuộc pipeline Lead, Deal hoặc Khách hàng';
    end if;
    for v_b in select * from jsonb_array_elements(v_ds) loop
      v_h := case v_b ->> 'nhom' when 'lead' then 1 when 'deal' then 2 else 3 end;
      if v_h < v_hang then raise exception 'Sắp giai đoạn theo thứ tự Lead → Deal → Khách hàng'; end if;
      v_hang := v_h;
      if v_b ->> 'loai' = 'bat_dau' and v_b ->> 'nhom' <> 'lead' then raise exception 'Giai đoạn bắt đầu phải nằm trong pipeline Lead'; end if;
      if v_b ->> 'nhom' = 'khach' and v_b ->> 'loai' not in ('thang', 'huy') then
        raise exception 'Pipeline Khách hàng chỉ gồm giai đoạn Hoàn thành hoặc Huỷ (giai đoạn "%")', v_b ->> 'ten';
      end if;
      if v_b ->> 'chuyen_sang' is not null then
        if v_b ->> 'loai' = 'huy' then raise exception 'Cột huỷ không gắn cờ chuyển đổi (giai đoạn "%")', v_b ->> 'ten'; end if;
        if v_b ->> 'chuyen_sang' not in ('deal', 'khach') or v_b ->> 'nhom' = 'khach' or (v_b ->> 'nhom' = 'deal' and v_b ->> 'chuyen_sang' <> 'khach') then
          raise exception 'Cờ chuyển đổi chỉ đi tiếp: Lead → Deal / Khách, Deal → Khách (giai đoạn "%")', v_b ->> 'ten';
        end if;
        if not exists (select 1 from jsonb_array_elements(v_ds) x where x ->> 'nhom' = v_b ->> 'chuyen_sang' and x ->> 'loai' <> 'huy') then
          raise exception 'Pipeline % chưa có giai đoạn để chuyển tới', case v_b ->> 'chuyen_sang' when 'deal' then 'Deal' else 'Khách hàng' end;
        end if;
      end if;
    end loop;
  elsif exists (select 1 from jsonb_array_elements(v_ds) b where b ->> 'chuyen_sang' is not null) then
    raise exception 'Cờ chuyển đổi chỉ dùng khi module chia pipeline';
  end if;

  update public.module_buoc set dang_hoat_dong = false
  where pipeline_id = p_pipeline and id::text not in (select coalesce(b ->> 'id', '') from jsonb_array_elements(v_ds) b);
  -- đổi mã chéo nhau trong một lần lưu: đặt mã tạm trước để không vướng unique
  update public.module_buoc m set ma_chuan = 'tmp_' || replace(m.id::text, '-', '')
  from jsonb_array_elements(v_ds) b where m.id::text = b ->> 'id' and m.pipeline_id = p_pipeline and m.ma_chuan <> b ->> 'ma_chuan';
  v_i := 0;
  for v_b in select * from jsonb_array_elements(v_ds) loop
    v_i := v_i + 1;
    if v_b ? 'id' then
      update public.module_buoc set ten = v_b ->> 'ten', loai = v_b ->> 'loai', thu_tu = v_i, dang_hoat_dong = true,
        nhom = v_b ->> 'nhom', chuyen_sang = v_b ->> 'chuyen_sang', ma_chuan = v_b ->> 'ma_chuan',
        bat_han = coalesce((v_b ->> 'bat_han')::boolean, bat_han), tao_lich_hen = coalesce((v_b ->> 'tao_lich_hen')::boolean, tao_lich_hen),
        cho_tra_ve = coalesce((v_b ->> 'cho_tra_ve')::boolean, cho_tra_ve),
        doanh_thu = case when v_b ? 'doanh_thu' then nullif(v_b ->> 'doanh_thu', '') else doanh_thu end,
        mau = case when v_b ? 'mau' then nullif(v_b ->> 'mau', '') else mau end
      where id = (v_b ->> 'id')::uuid and pipeline_id = p_pipeline;
      if not found then raise exception 'Giai đoạn không thuộc pipeline này'; end if;
    else
      insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, nhom, chuyen_sang, ma_chuan,
                                      bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau)
      values (pl.module_id, pl.he_sinh_thai_id, p_pipeline, v_b ->> 'ten', coalesce(v_b ->> 'loai', 'thuong'), v_i,
              v_b ->> 'nhom', v_b ->> 'chuyen_sang', v_b ->> 'ma_chuan',
              coalesce((v_b ->> 'bat_han')::boolean, false), coalesce((v_b ->> 'tao_lich_hen')::boolean, false),
              coalesce((v_b ->> 'cho_tra_ve')::boolean, v_b ->> 'nhom' in ('deal', 'khach'), false), nullif(v_b ->> 'doanh_thu', ''),
              nullif(v_b ->> 'mau', ''));
    end if;
  end loop;
end $function$;

CREATE OR REPLACE FUNCTION public.sao_chep_pipeline(p_nguon uuid, p_cong_ty uuid, p_khu_vuc uuid, p_ten text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
    update public.module_buoc set ten = s.ten, loai = s.loai, thu_tu = s.thu_tu, han_ngay = s.han_ngay, nhom = s.nhom, chuyen_sang = s.chuyen_sang,
      bat_han = s.bat_han, tao_lich_hen = s.tao_lich_hen, cho_tra_ve = s.cho_tra_ve, doanh_thu = s.doanh_thu, mau = s.mau
    where pipeline_id = v_id and dang_hoat_dong and ma_chuan = s.ma_chuan;
    if not found then
      insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, han_ngay, nhom, chuyen_sang, ma_chuan,
                                      bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau)
      values (s.module_id, s.he_sinh_thai_id, v_id, s.ten, s.loai, s.thu_tu, s.han_ngay, s.nhom, s.chuyen_sang, s.ma_chuan,
              s.bat_han, s.tao_lich_hen, s.cho_tra_ve, s.doanh_thu, s.mau);
    end if;
  end loop;
  perform public.dua_the_ve_pipeline(n.module_id, p_cong_ty, 'Áp pipeline chép từ "' || n.ten || '"');
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.tao_pipeline(p_module uuid, p_cong_ty uuid, p_khu_vuc uuid, p_ten text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.module; v_nguon uuid; v_id uuid; v_ten text;
begin
  select * into m from public.module where id = p_module;
  if not found then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(m.he_sinh_thai_id);
  if not exists (select 1 from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = m.he_sinh_thai_id) then
    raise exception 'Công ty không thuộc hệ sinh thái của module';
  end if;
  if not exists (select 1 from public.cong_ty_module where cong_ty_id = p_cong_ty and module_id = p_module) then
    raise exception 'Công ty chưa dùng module "%"', m.ten;
  end if;
  if p_khu_vuc is not null and not exists (select 1 from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong) then
    raise exception 'Khu vực không thuộc công ty này';
  end if;
  if exists (select 1 from public.module_pipeline where module_id = p_module and cong_ty_id = p_cong_ty and khu_vuc_id is not distinct from p_khu_vuc) then
    raise exception 'Chỗ này đã có pipeline riêng — sửa pipeline đó';
  end if;
  v_nguon := public.pipeline_cua(p_module, p_cong_ty, p_khu_vuc);
  v_ten := left(coalesce(nullif(trim(p_ten), ''), (select ten from public.khu_vuc where id = p_khu_vuc), (select ten from public.cong_ty where id = p_cong_ty)), 120);
  insert into public.module_pipeline (module_id, he_sinh_thai_id, cong_ty_id, khu_vuc_id, ten)
  values (p_module, m.he_sinh_thai_id, p_cong_ty, p_khu_vuc, v_ten) returning id into v_id;
  -- chép pipeline đang áp cho chỗ này, giữ ma_chuan (luồng, KPI, ánh xạ thẻ vẫn khớp)
  insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, han_ngay, nhom, chuyen_sang, ma_chuan,
                                  bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau)
  select module_id, he_sinh_thai_id, v_id, ten, loai, row_number() over (order by thu_tu), han_ngay, nhom, chuyen_sang, ma_chuan,
         bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau
  from public.module_buoc where pipeline_id = v_nguon and dang_hoat_dong;
  -- thẻ đang ở chỗ này sang bước cùng mã của pipeline mới (cùng mã → luồng không chạy lại, KPI không tính lại)
  perform set_config('app.ly_do', 'Sang pipeline riêng "' || v_ten || '"', true);
  update public.ban_ghi b set buoc_id = n.id, cap_nhat_luc = now()
  from public.module_buoc o, public.module_buoc n
  where o.id = b.buoc_id and o.pipeline_id = v_nguon and n.pipeline_id = v_id and n.ma_chuan = o.ma_chuan
    and b.module_id = p_module and b.cong_ty_id = p_cong_ty and (p_khu_vuc is null or b.khu_vuc_id = p_khu_vuc)
    and public.pipeline_cua(b.module_id, b.cong_ty_id, b.khu_vuc_id) = v_id;
  return v_id;
end $function$;

commit;
