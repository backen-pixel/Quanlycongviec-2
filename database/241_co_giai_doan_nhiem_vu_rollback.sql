-- Hoàn tác 241: trả các hàm về thân trước 241 (bản đang chạy sau 240), bỏ hàm loại tệp, bỏ cột cờ / loai_tep / han_gio.
--   Mất dữ liệu cờ giai đoạn, loại tệp của mẫu / việc và giờ hạn của thẻ đã nhập sau 241.
begin;

CREATE OR REPLACE FUNCTION public.chuyen_buoc(p_id uuid, p_buoc uuid, p_ly_do text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.module_buoc; t public.module_buoc; v_loai_cu text; cu public.module_buoc; v_chan text;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'chuyen_buoc') then
    raise exception 'Không có quyền chuyển giai đoạn bản ghi này' using errcode = '42501';
  end if;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id and dang_hoat_dong
    and (b.buoc_id is null or pipeline_id = (select x.pipeline_id from public.module_buoc x where x.id = b.buoc_id));   -- 110: cùng pipeline
  if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  if d.id = b.buoc_id then return; end if;
  if d.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để đưa vào giai đoạn %', d.ten using errcode = '42501';
  end if;
  if d.loai = 'huy' then
    if not public.co_quyen_ban_ghi(p_id, 'huy') then raise exception 'Cần quyền "Huỷ / thua"' using errcode = '42501'; end if;
    if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ / thua'; end if;
  end if;
  -- 180: tiến lên / chốt mà còn việc chặn chưa xong của giai đoạn đang đứng → không cho đi
  select * into cu from public.module_buoc where id = b.buoc_id;
  if d.loai <> 'huy' and (d.loai = 'thang' or d.thu_tu > cu.thu_tu) then
    select string_agg('"' || v.tieu_de || '"', ', ' order by v.tao_luc) into v_chan from public.ban_ghi_viec v
    where v.ban_ghi_id = p_id and v.chan_chuyen and v.xong_luc is null and coalesce(v.ma_chuan, cu.ma_chuan) = cu.ma_chuan;
    if v_chan is not null then
      raise exception 'Chưa chuyển được sang "%": cần làm xong việc %', d.ten, v_chan;
    end if;
  end if;
  if d.chuyen_sang is not null then
    select * into t from public.module_buoc where pipeline_id = d.pipeline_id and dang_hoat_dong and nhom = d.chuyen_sang and loai <> 'huy'
    order by thu_tu limit 1;
    if t.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
      raise exception 'Cần quyền "Chốt / thắng" để chuyển sang %', t.ten using errcode = '42501';
    end if;
  end if;
  select loai into v_loai_cu from public.module_buoc where id = b.buoc_id;
  perform set_config('app.ly_do', coalesce(p_ly_do, ''), true);
  update public.ban_ghi set buoc_id = d.id, cap_nhat_luc = now(),
    ly_do_ket_thuc = case when d.loai = 'huy' then left(trim(p_ly_do), 500) end,   -- 181: mở lại / sang cột khác thì xoá
    ket_thuc_luc = case when d.loai in ('thang', 'huy') then
      case when d.loai = 'thang' and v_loai_cu = 'thang' and b.ket_thuc_luc is not null then b.ket_thuc_luc else now() end end,
    han_chot = case when b.han_chot is null and d.han_ngay is not null
                    then (now() at time zone 'Asia/Ho_Chi_Minh')::date + d.han_ngay else b.han_chot end,
    chuyen_deal_luc = case when d.nhom in ('deal', 'khach') then coalesce(b.chuyen_deal_luc, now()) else b.chuyen_deal_luc end,
    chuyen_khach_luc = case when d.nhom = 'khach' then coalesce(b.chuyen_khach_luc, now()) else b.chuyen_khach_luc end
  where id = p_id;
  if t.id is not null then
    perform set_config('app.ly_do', 'Tự chuyển sang ' || case d.chuyen_sang when 'deal' then 'Deal' else 'Khách hàng' end
      || ' khi tới cột "' || d.ten || '"', true);
    update public.ban_ghi set buoc_id = t.id, cap_nhat_luc = now(), ly_do_ket_thuc = null,
      ket_thuc_luc = case when t.loai in ('thang', 'huy') then
        case when t.loai = 'thang' and d.loai = 'thang' and ket_thuc_luc is not null then ket_thuc_luc else now() end end,
      han_chot = case when han_chot is null and t.han_ngay is not null
                      then (now() at time zone 'Asia/Ho_Chi_Minh')::date + t.han_ngay else han_chot end,
      chuyen_deal_luc = coalesce(chuyen_deal_luc, now()),
      chuyen_khach_luc = case when t.nhom = 'khach' then coalesce(chuyen_khach_luc, now()) else chuyen_khach_luc end
    where id = p_id;
  end if;
end $function$;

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
        nhom = v_b ->> 'nhom', chuyen_sang = v_b ->> 'chuyen_sang', ma_chuan = v_b ->> 'ma_chuan'
      where id = (v_b ->> 'id')::uuid and pipeline_id = p_pipeline;
      if not found then raise exception 'Giai đoạn không thuộc pipeline này'; end if;
    else
      insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, nhom, chuyen_sang, ma_chuan)
      values (pl.module_id, pl.he_sinh_thai_id, p_pipeline, v_b ->> 'ten', coalesce(v_b ->> 'loai', 'thuong'), v_i,
              v_b ->> 'nhom', v_b ->> 'chuyen_sang', v_b ->> 'ma_chuan');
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
    update public.module_buoc set ten = s.ten, loai = s.loai, thu_tu = s.thu_tu, han_ngay = s.han_ngay, nhom = s.nhom, chuyen_sang = s.chuyen_sang
    where pipeline_id = v_id and dang_hoat_dong and ma_chuan = s.ma_chuan;
    if not found then
      insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, han_ngay, nhom, chuyen_sang, ma_chuan)
      values (s.module_id, s.he_sinh_thai_id, v_id, s.ten, s.loai, s.thu_tu, s.han_ngay, s.nhom, s.chuyen_sang, s.ma_chuan);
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
  insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, han_ngay, nhom, chuyen_sang, ma_chuan)
  select module_id, he_sinh_thai_id, v_id, ten, loai, row_number() over (order by thu_tu), han_ngay, nhom, chuyen_sang, ma_chuan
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

CREATE OR REPLACE FUNCTION public.chep_module_mau(p_hst uuid)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  insert into public.module (he_sinh_thai_id, ma, ten, mo_ta, mau, co_san, thu_tu, chuc_nang)
    select p_hst, ma, ten, mo_ta, mau, true, thu_tu, chuc_nang from public.module_mau on conflict do nothing;
  insert into public.module_buoc (module_id, he_sinh_thai_id, ten, loai, thu_tu, nhom, chuyen_sang)
    select m.id, p_hst, b.ten, b.loai, b.thu_tu, b.nhom, b.chuyen_sang
    from public.module_buoc_mau b join public.module m on m.he_sinh_thai_id = p_hst and m.ma = b.module_ma
    where not exists (select 1 from public.module_buoc x where x.module_id = m.id);
  insert into public.module_nguon (module_id, he_sinh_thai_id, ma, ten, thu_tu)
    select m.id, p_hst, n.ma, n.ten, n.thu_tu
    from public.module m cross join (values ('facebook', 'Facebook', 1), ('zalo', 'Zalo', 2), ('nhap_tay', 'Nhập tay', 3), ('khac', 'Khác', 4)) n(ma, ten, thu_tu)
    where m.he_sinh_thai_id = p_hst and m.ma in ('crm', 'marketing') on conflict do nothing;
  insert into public.module_truong (module_id, he_sinh_thai_id, ten, kieu, lua_chon, thu_tu)
    select m.id, p_hst, f.x ->> 'ten', f.x ->> 'kieu', coalesce(f.x -> 'lua_chon', '[]'), f.i::int
    from public.module_mau mm join public.module m on m.he_sinh_thai_id = p_hst and m.ma = mm.ma
    cross join lateral jsonb_array_elements(mm.truong) with ordinality f(x, i)
    where not exists (select 1 from public.module_truong t where t.module_id = m.id);
$function$;

CREATE OR REPLACE FUNCTION public.luu_viec_mau(p_module uuid, p_id uuid, p_du_lieu jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_hst uuid; d jsonb := coalesce(p_du_lieu, '{}'); v_ma text := d ->> 'ma_chuan'; v_ten text := trim(d ->> 'tieu_de');
  v_nguoi uuid := (d ->> 'nguoi_lam_id')::uuid; v_cl jsonb := coalesce(d -> 'checklist', '[]'); v_id uuid := p_id;
  v_chan boolean := coalesce((d ->> 'chan_chuyen')::boolean, false); v_bo uuid := (d ->> 'bo_id')::uuid; v_loai text;
  v_cung uuid[]; v_uu text := coalesce(d ->> 'uu_tien', 'thuong'); v_mc boolean := coalesce((d ->> 'can_minh_chung')::boolean, false);
  v_gio time := case when d ->> 'han_ngay' is not null then (d ->> 'han_gio')::time end;   -- không hạn thì không giờ
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  if p_id is not null and not exists (select 1 from public.module_viec_mau where id = p_id and module_id = p_module) then
    raise exception 'Không có mẫu việc này';
  end if;
  if not exists (select 1 from public.module_buoc where module_id = p_module and ma_chuan = v_ma and dang_hoat_dong) then
    raise exception 'Giai đoạn không thuộc module này';
  end if;
  -- 236: mẫu thuộc một bộ của module; thêm không gửi bộ → bộ mặc định cùng loại (tạo nếu chưa có); sửa không gửi bộ → giữ bộ cũ
  if v_bo is null and p_id is not null then select bo_id into v_bo from public.module_viec_mau where id = p_id; end if;
  if v_bo is null then
    v_loai := public.loai_bo_cua_ma(p_module, v_ma);
    select id into v_bo from public.module_viec_bo where module_id = p_module and loai = v_loai and mac_dinh;
    if v_bo is null then
      insert into public.module_viec_bo (module_id, he_sinh_thai_id, loai, ten, mac_dinh) values (p_module, v_hst, v_loai, 'Bộ mặc định', true)
      returning id into v_bo;
    end if;
  end if;
  select loai into v_loai from public.module_viec_bo where id = v_bo and module_id = p_module;
  if v_loai is null then raise exception 'Không có bộ mẫu này'; end if;
  if v_loai <> public.loai_bo_cua_ma(p_module, v_ma) then
    raise exception 'Giai đoạn này không thuộc bộ %', case v_loai when 'lead' then 'Lead' when 'deal' then 'Deal' else 'chung' end;
  end if;
  if coalesce(v_ten, '') = '' then raise exception 'Nhập tên việc'; end if;
  if v_nguoi is not null and not exists (select 1 from public.nhan_vien where id = v_nguoi and he_sinh_thai_id = v_hst) then
    raise exception 'Người làm không thuộc hệ sinh thái này';
  end if;
  if v_uu not in ('thap', 'thuong', 'cao') then raise exception 'Ưu tiên không hợp lệ'; end if;
  if coalesce(jsonb_typeof(d -> 'nguoi_cung_lam'), 'array') <> 'array' or jsonb_array_length(coalesce(d -> 'nguoi_cung_lam', '[]')) > 20 then
    raise exception 'Tối đa 20 người cùng làm';
  end if;
  v_cung := array(select distinct x::uuid from jsonb_array_elements_text(coalesce(d -> 'nguoi_cung_lam', '[]')) x where x::uuid is distinct from v_nguoi);
  if exists (select 1 from unnest(v_cung) u where not exists (select 1 from public.nhan_vien where id = u and he_sinh_thai_id = v_hst)) then
    raise exception 'Người cùng làm không thuộc hệ sinh thái này';
  end if;
  if jsonb_typeof(v_cl) <> 'array' or jsonb_array_length(v_cl) > 50 then raise exception 'Checklist tối đa 50 mục'; end if;
  if exists (select 1 from jsonb_array_elements(v_cl) x where jsonb_typeof(x) <> 'string' or length(trim(x #>> '{}')) not between 1 and 300) then
    raise exception 'Mục checklist không hợp lệ';
  end if;
  v_cl := (select coalesce(jsonb_agg(to_jsonb(trim(x)) order by i), '[]') from jsonb_array_elements_text(v_cl) with ordinality t(x, i));
  if p_id is null then
    if (select count(*) from public.module_viec_mau where bo_id = v_bo and ma_chuan = v_ma) >= 30 then
      raise exception 'Mỗi giai đoạn của một bộ tối đa 30 mẫu việc';
    end if;
    insert into public.module_viec_mau (module_id, he_sinh_thai_id, ma_chuan, tieu_de, mo_ta, han_ngay, nguoi_lam_id, checklist, thu_tu, chan_chuyen, bo_id,
      han_gio, nguoi_cung_lam, can_minh_chung, uu_tien)
    values (p_module, v_hst, v_ma, v_ten, nullif(trim(d ->> 'mo_ta'), ''), (d ->> 'han_ngay')::int, v_nguoi, v_cl,
      (select coalesce(max(thu_tu), 0) + 1 from public.module_viec_mau where bo_id = v_bo and ma_chuan = v_ma), v_chan, v_bo,
      v_gio, v_cung, v_mc, v_uu)
    returning id into v_id;
  else
    update public.module_viec_mau set ma_chuan = v_ma, tieu_de = v_ten, mo_ta = nullif(trim(d ->> 'mo_ta'), ''),
      han_ngay = (d ->> 'han_ngay')::int, nguoi_lam_id = v_nguoi, checklist = v_cl, chan_chuyen = v_chan, bo_id = v_bo,
      han_gio = v_gio, nguoi_cung_lam = v_cung, can_minh_chung = v_mc, uu_tien = v_uu
    where id = p_id;
  end if;
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.luu_viec_ban_ghi(p_ban_ghi uuid, p_id uuid, p_du_lieu jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v public.ban_ghi_viec; b public.ban_ghi; d jsonb := coalesce(p_du_lieu, '{}'); m jsonb; v_toi uuid := public.toi();
  v_xong_cu boolean; v_cung uuid[];
begin
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  if p_id is not null then
    select * into v from public.ban_ghi_viec where id = p_id;
    if not found then raise exception 'Không có việc này'; end if;
  else
    v.ban_ghi_id := p_ban_ghi; v.checklist := '[]'; v.tao_boi := v_toi; v.chan_chuyen := false; v.uu_tien := 'thuong';
    v.can_minh_chung := false; v.cho_luot := false;
  end if;
  v_xong_cu := v.xong_luc is not null;
  select * into b from public.ban_ghi where id = v.ban_ghi_id;
  if not found or not public.co_quyen_ban_ghi(b.id, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;

  if d ? 'tieu_de' then v.tieu_de := trim(d ->> 'tieu_de'); end if;
  if coalesce(v.tieu_de, '') = '' then raise exception 'Nhập tên việc'; end if;
  if length(v.tieu_de) > 300 then raise exception 'Tên việc tối đa 300 ký tự'; end if;
  if d ? 'mo_ta' then v.mo_ta := nullif(trim(d ->> 'mo_ta'), ''); end if;
  if length(v.mo_ta) > 2000 then raise exception 'Ghi chú việc tối đa 2000 ký tự'; end if;
  if d ? 'ket_qua' then v.ket_qua := nullif(trim(d ->> 'ket_qua'), ''); end if;
  if length(v.ket_qua) > 2000 then raise exception 'Ghi chú kết quả tối đa 2000 ký tự'; end if;
  if d ? 'chan_chuyen' then v.chan_chuyen := coalesce((d ->> 'chan_chuyen')::boolean, false); end if;
  if d ? 'can_minh_chung' then v.can_minh_chung := coalesce((d ->> 'can_minh_chung')::boolean, false); end if;
  -- việc tay gắn giai đoạn thẻ đang đứng (việc cũ chưa có mã: gắn khi sửa)
  v.ma_chuan := coalesce(v.ma_chuan, (select ma_chuan from public.module_buoc where id = b.buoc_id));
  if d ? 'han' then
    v.han := (d ->> 'han')::date;
    if v.han is null then v.han_gio := null; else v.cho_luot := false; end if;   -- tự đặt hạn cho việc chờ lượt = bắt đầu luôn
  end if;
  if d ? 'han_gio' then v.han_gio := case when v.han is not null then (d ->> 'han_gio')::time end; end if;
  if d ? 'uu_tien' then v.uu_tien := d ->> 'uu_tien'; end if;
  if v.uu_tien is null or v.uu_tien not in ('thap', 'thuong', 'cao') then raise exception 'Ưu tiên không hợp lệ'; end if;
  if d ? 'xong' then
    -- 215: ghi người tích xong; việc đã xong thì giữ người và lúc cũ; bỏ tích thì xoá cả hai (và đánh giá)
    if (d ->> 'xong')::boolean then
      if v.xong_luc is null then v.xong_luc := now(); v.xong_boi := v_toi; v.cho_luot := false; end if;
    else v.xong_luc := null; v.xong_boi := null; v.danh_gia := null;
    end if;
  end if;
  if d ? 'checklist' then
    if jsonb_typeof(d -> 'checklist') <> 'array' or jsonb_array_length(d -> 'checklist') > 50 then raise exception 'Checklist tối đa 50 mục'; end if;
    for m in select * from jsonb_array_elements(d -> 'checklist') loop
      if jsonb_typeof(m) <> 'object' or coalesce(jsonb_typeof(m -> 'ten'), '') <> 'string' or length(trim(m ->> 'ten')) not between 1 and 300
         or coalesce(jsonb_typeof(m -> 'xong'), '') <> 'boolean'
         or coalesce(jsonb_typeof(m -> 'nguoi_id'), 'null') not in ('string', 'null')
         or coalesce(jsonb_typeof(m -> 'ghi_chu'), 'null') not in ('string', 'null') or coalesce(length(m ->> 'ghi_chu'), 0) > 500 then
        raise exception 'Mục checklist không hợp lệ';
      end if;
      if m ->> 'nguoi_id' is not null and not exists (select 1 from public.nhan_vien
          where id = (m ->> 'nguoi_id')::uuid and he_sinh_thai_id = b.he_sinh_thai_id) then
        raise exception 'Người làm mục checklist không thuộc hệ sinh thái này';
      end if;
    end loop;
    v.checklist := (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('ten', trim(x ->> 'ten'), 'xong', (x ->> 'xong')::boolean,
        'nguoi_id', x ->> 'nguoi_id', 'ghi_chu', nullif(trim(x ->> 'ghi_chu'), ''))) order by i), '[]')
      from jsonb_array_elements(d -> 'checklist') with ordinality t(x, i));
  end if;
  -- khôi phục checklist theo mẫu: thêm lại mục mẫu không còn trong checklist (so tên), mục đang có giữ nguyên trạng thái
  if coalesce((d ->> 'khoi_phuc_checklist')::boolean, false) then
    if v.mau_id is null then raise exception 'Việc này không sinh từ mẫu'; end if;
    v.checklist := v.checklist || coalesce((select jsonb_agg(jsonb_build_object('ten', trim(x), 'xong', false) order by i)
      from public.module_viec_mau mm cross join jsonb_array_elements_text(mm.checklist) with ordinality t(x, i)
      where mm.id = v.mau_id
        and not exists (select 1 from jsonb_array_elements(v.checklist) c where lower(trim(c ->> 'ten')) = lower(trim(x)))), '[]');
    if jsonb_array_length(v.checklist) > 50 then raise exception 'Checklist tối đa 50 mục'; end if;
  end if;
  if d ? 'nguoi_lam_id' then
    v.nguoi_lam_id := (d ->> 'nguoi_lam_id')::uuid;
    if v.nguoi_lam_id is not null then
      if not exists (select 1 from public.thanh_vien where nhan_vien_id = v.nguoi_lam_id and cong_ty_id = b.cong_ty_id
          and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date)) then
        raise exception 'Người làm không thuộc công ty này';
      end if;
      if v.nguoi_lam_id is distinct from b.phu_trach_id then
        insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (b.id, v.nguoi_lam_id, 'tham_gia')
        on conflict (ban_ghi_id, nhan_vien_id) do update set vai = 'tham_gia';
      end if;
    end if;
  end if;
  if d ? 'giam_sat_id' then
    v.giam_sat_id := (d ->> 'giam_sat_id')::uuid;
    if v.giam_sat_id is not null then
      if not exists (select 1 from public.thanh_vien where nhan_vien_id = v.giam_sat_id and cong_ty_id = b.cong_ty_id
          and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date)) then
        raise exception 'Người giám sát không thuộc công ty này';
      end if;
      if v.giam_sat_id is distinct from b.phu_trach_id then
        insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (b.id, v.giam_sat_id, 'tham_gia')
        on conflict (ban_ghi_id, nhan_vien_id) do update set vai = 'tham_gia';
      end if;
    end if;
  end if;
  if d ? 'danh_gia' then
    if v.xong_luc is null then raise exception 'Việc chưa xong — chưa đánh giá được'; end if;
    -- giám sát không tự chấm việc mình làm / cùng làm (tự đặt mình làm giám sát rồi tự chấm Đủ)
    if v_toi is null or (v_toi is distinct from b.phu_trach_id and (v_toi is distinct from v.giam_sat_id or v_toi is not distinct from v.nguoi_lam_id
        or exists (select 1 from public.ban_ghi_viec_nguoi n where n.viec_id = v.id and n.nhan_vien_id = v_toi))) then
      raise exception 'Chỉ người phụ trách thẻ hoặc người giám sát việc đánh giá được' using errcode = '42501';
    end if;
    v.danh_gia := d ->> 'danh_gia';
    if v.danh_gia is not null and v.danh_gia not in ('du', 'chua_du') then raise exception 'Đánh giá không hợp lệ'; end if;
  end if;
  -- minh chứng: vừa tích xong việc cần minh chứng mà chưa có tệp gắn việc lẫn ghi chú kết quả → không cho
  if v.can_minh_chung and v.xong_luc is not null and not v_xong_cu and v.ket_qua is null
     and not exists (select 1 from public.ban_ghi_tep t where t.viec_id = v.id) then
    raise exception 'Việc "%" cần minh chứng: tải tệp hoặc ghi kết quả rồi mới đánh dấu xong', v.tieu_de;
  end if;

  if p_id is null then
    insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han, xong_luc, checklist, tao_boi, mo_ta, chan_chuyen, ma_chuan, uu_tien, xong_boi,
      han_gio, giam_sat_id, can_minh_chung, ket_qua, danh_gia)
    values (v.ban_ghi_id, v.tieu_de, v.nguoi_lam_id, v.han, v.xong_luc, v.checklist, v.tao_boi, v.mo_ta, v.chan_chuyen, v.ma_chuan, v.uu_tien, v.xong_boi,
      v.han_gio, v.giam_sat_id, v.can_minh_chung, v.ket_qua, v.danh_gia) returning id into v.id;
    if (select count(*) from public.ban_ghi_viec where ban_ghi_id = v.ban_ghi_id) > 200 then raise exception 'Mỗi thẻ tối đa 200 việc'; end if;
  else
    update public.ban_ghi_viec set tieu_de = v.tieu_de, nguoi_lam_id = v.nguoi_lam_id, han = v.han, xong_luc = v.xong_luc, checklist = v.checklist,
      mo_ta = v.mo_ta, chan_chuyen = v.chan_chuyen, ma_chuan = v.ma_chuan, uu_tien = v.uu_tien, xong_boi = v.xong_boi,
      han_gio = v.han_gio, giam_sat_id = v.giam_sat_id, can_minh_chung = v.can_minh_chung, ket_qua = v.ket_qua, danh_gia = v.danh_gia, cho_luot = v.cho_luot
    where id = p_id;
  end if;

  -- người cùng làm: thay cả danh sách; người mới phải đang ở công ty của thẻ; vào "tham gia" của thẻ (trigger báo giao việc)
  if d ? 'nguoi_cung' then
    if jsonb_typeof(d -> 'nguoi_cung') <> 'array' or jsonb_array_length(d -> 'nguoi_cung') > 20 then raise exception 'Tối đa 20 người cùng làm'; end if;
    v_cung := array(select distinct x::uuid from jsonb_array_elements_text(d -> 'nguoi_cung') x);
    if exists (select 1 from unnest(v_cung) u
        where not exists (select 1 from public.ban_ghi_viec_nguoi n where n.viec_id = v.id and n.nhan_vien_id = u)
          and not exists (select 1 from public.thanh_vien tv where tv.nhan_vien_id = u and tv.cong_ty_id = b.cong_ty_id
                            and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date))) then
      raise exception 'Người cùng làm không thuộc công ty này';
    end if;
    delete from public.ban_ghi_viec_nguoi where viec_id = v.id and nhan_vien_id <> all (v_cung);
    insert into public.ban_ghi_viec_nguoi (viec_id, nhan_vien_id) select v.id, u from unnest(v_cung) u where u is distinct from v.nguoi_lam_id
    on conflict do nothing;
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select b.id, u, 'tham_gia' from unnest(v_cung) u where u is distinct from b.phu_trach_id
    on conflict (ban_ghi_id, nhan_vien_id) do update set vai = 'tham_gia';
  end if;
  delete from public.ban_ghi_viec_nguoi where viec_id = v.id and nhan_vien_id = v.nguoi_lam_id;   -- người làm chính không đồng thời là người cùng làm

  if v.xong_luc is not null and not v_xong_cu then
    if v.giam_sat_id is not null and v.giam_sat_id is distinct from v_toi then
      perform public.gui_thong_bao(b.he_sinh_thai_id, v.giam_sat_id, 'Việc đã xong: ' || v.tieu_de
        || coalesce(' (' || (select ho_ten from public.nhan_vien where id = v_toi) || ')', '') || ' — ' || public.nhan_ban_ghi(b)
        || case when v.can_minh_chung then '. Mở thẻ để đánh giá minh chứng.' else '' end, b.id);
    end if;
    perform public.mo_luot_viec(b.id);   -- bộ tuần tự: việc kế tiếp bắt đầu tính hạn
  end if;
  return v.id;
end $function$;

CREATE OR REPLACE FUNCTION public.sinh_viec_tu_mau(p_ban_ghi uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_ma text; v_bo text[]; v_loai text; v_n int; v_hom_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;   -- đọc lại: phụ trách có thể vừa được trigger 120 tự giao
  select s.ma_chuan into v_ma from public.module_buoc s join public.module m on m.id = s.module_id
  where s.id = b.buoc_id and s.module_id = b.module_id and m.chuc_nang @> '{"viec": true}';
  if v_ma is null then return 0; end if;
  v_bo := public.ma_bo_viec(b.id) || v_ma;

  -- thẻ chưa gắn bộ nào của loại giai đoạn này → gắn bộ tự động theo chỗ của thẻ (237: khu vực > công ty > dùng chung)
  v_loai := public.loai_bo_cua_ma(b.module_id, v_ma);
  if not exists (select 1 from public.ban_ghi_viec_bo g join public.module_viec_bo x on x.id = g.bo_id where g.ban_ghi_id = b.id and x.loai = v_loai) then
    insert into public.ban_ghi_viec_bo (ban_ghi_id, bo_id)
    select b.id, x from public.bo_tu_dong(b.id, v_loai) x where x is not null
    on conflict do nothing;
  end if;

  -- kích hoạt việc chờ của giai đoạn vừa vào (trước khi sinh, để việc mới sinh không bị đụng); bộ tuần tự → chờ lượt, mo_luot_viec mở việc đầu
  with kich as (
    update public.ban_ghi_viec v set cho_giai_doan = false,
      cho_luot = x.tuan_tu and v.han is null,
      han = case when x.tuan_tu then v.han else coalesce(v.han, v_hom_nay + m.han_ngay) end,
      nguoi_lam_id = coalesce(v.nguoi_lam_id, b.phu_trach_id)
    from public.module_viec_mau m join public.module_viec_bo x on x.id = m.bo_id
    where v.ban_ghi_id = b.id and v.cho_giai_doan and v.mau_id = m.id and m.ma_chuan = v_ma
    returning v.nguoi_lam_id
  )
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
  select distinct b.id, nguoi_lam_id, 'tham_gia' from kich where nguoi_lam_id is not null and nguoi_lam_id is distinct from b.phu_trach_id
  on conflict (ban_ghi_id, nhan_vien_id) do nothing;

  with moi as (
    insert into public.ban_ghi_viec (ban_ghi_id, mau_id, tieu_de, mo_ta, nguoi_lam_id, han, checklist, tao_luc, ma_chuan, chan_chuyen, cho_giai_doan,
                                     han_gio, uu_tien, can_minh_chung, cho_luot)
    select b.id, m.id, m.tieu_de, m.mo_ta,
      case when m.nguoi_lam_id is not null and exists (select 1 from public.thanh_vien tv
          where tv.nhan_vien_id = m.nguoi_lam_id and tv.cong_ty_id = b.cong_ty_id
            and tv.tu_ngay <= v_hom_nay and (tv.den_ngay is null or tv.den_ngay >= v_hom_nay))
        then m.nguoi_lam_id when m.ma_chuan = v_ma then b.phu_trach_id end,
      case when m.ma_chuan = v_ma and not x.tuan_tu then v_hom_nay + m.han_ngay end,
      (select coalesce(jsonb_agg(jsonb_build_object('ten', t.x, 'xong', false) order by t.i), '[]')
       from jsonb_array_elements_text(m.checklist) with ordinality t(x, i)),
      now() + m.thu_tu * interval '1 microsecond',   -- giữ thứ tự mẫu khi danh sách xếp theo tao_luc
      m.ma_chuan, m.chan_chuyen, m.ma_chuan <> v_ma,
      m.han_gio, m.uu_tien, m.can_minh_chung, x.tuan_tu and m.ma_chuan = v_ma
    from public.module_viec_mau m
    join public.ban_ghi_viec_bo g on g.ban_ghi_id = b.id and g.bo_id = m.bo_id
    join public.module_viec_bo x on x.id = m.bo_id
    where m.module_id = b.module_id and m.ma_chuan = any (v_bo)
    on conflict (ban_ghi_id, mau_id) do nothing
    returning id, mau_id, nguoi_lam_id
  ), cung as (
    insert into public.ban_ghi_viec_nguoi (viec_id, nhan_vien_id)
    select moi.id, u from moi join public.module_viec_mau m on m.id = moi.mau_id cross join unnest(m.nguoi_cung_lam) u
    where u is distinct from moi.nguoi_lam_id and exists (select 1 from public.thanh_vien tv
      where tv.nhan_vien_id = u and tv.cong_ty_id = b.cong_ty_id and tv.tu_ngay <= v_hom_nay and (tv.den_ngay is null or tv.den_ngay >= v_hom_nay))
    on conflict do nothing
    returning nhan_vien_id
  ), tham_gia as (
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select distinct b.id, s.n, 'tham_gia' from (select nguoi_lam_id from moi union select nhan_vien_id from cung) s(n)
    where s.n is not null and s.n is distinct from b.phu_trach_id
    on conflict (ban_ghi_id, nhan_vien_id) do nothing
  )
  select count(*) into v_n from moi;
  perform public.mo_luot_viec(b.id);
  return v_n;
end $function$;

CREATE OR REPLACE FUNCTION public.ds_viec_ban_ghi(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'tieu_de', v.tieu_de, 'nguoi_lam_id', v.nguoi_lam_id, 'nguoi_lam', nv.ho_ten,
      'han', v.han, 'xong', v.xong_luc is not null, 'xong_luc', v.xong_luc, 'checklist', v.checklist, 'tao_luc', v.tao_luc,
      'mo_ta', v.mo_ta, 'mau_id', v.mau_id, 'chan_chuyen', v.chan_chuyen,
      'ma_chuan', v.ma_chuan, 'uu_tien', v.uu_tien, 'nguoi_xong', nx.ho_ten, 'cho_giai_doan', v.cho_giai_doan,
      'han_gio', to_char(v.han_gio, 'HH24:MI'), 'giam_sat_id', v.giam_sat_id, 'giam_sat', gs.ho_ten, 'can_minh_chung', v.can_minh_chung,
      'ket_qua', v.ket_qua, 'danh_gia', v.danh_gia, 'thu_tu', v.thu_tu, 'cho_luot', v.cho_luot,
      'so_tep', (select count(*) from public.ban_ghi_tep t where t.viec_id = v.id),
      'nguoi_cung', (select coalesce(jsonb_agg(jsonb_build_object('id', n.nhan_vien_id, 'ho_ten', x.ho_ten) order by x.ho_ten), '[]')
                     from public.ban_ghi_viec_nguoi n join public.nhan_vien x on x.id = n.nhan_vien_id where n.viec_id = v.id))
      order by v.thu_tu nulls last, v.xong_luc is not null, v.cho_giai_doan, v.han nulls last, v.han_gio nulls last, v.tao_luc), '[]')
    from public.ban_ghi_viec v left join public.nhan_vien nv on nv.id = v.nguoi_lam_id
      left join public.nhan_vien nx on nx.id = v.xong_boi left join public.nhan_vien gs on gs.id = v.giam_sat_id
    where v.ban_ghi_id = p_ban_ghi);
end $function$;

CREATE OR REPLACE FUNCTION public.viec_chan(p_ban_ghi uuid, p_buoc uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.module_buoc; cu public.module_buoc;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  select * into b from public.ban_ghi where id = p_ban_ghi;
  select * into cu from public.module_buoc where id = b.buoc_id;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id;
  if d.id is null or d.loai = 'huy' or not coalesce(d.loai = 'thang' or d.thu_tu > cu.thu_tu, false) then return '[]'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'tieu_de', v.tieu_de, 'can_minh_chung', v.can_minh_chung,
      'co_minh_chung', v.ket_qua is not null or exists (select 1 from public.ban_ghi_tep t where t.viec_id = v.id)) order by v.tao_luc), '[]')
    from public.ban_ghi_viec v
    where v.ban_ghi_id = p_ban_ghi and v.chan_chuyen and v.xong_luc is null and coalesce(v.ma_chuan, cu.ma_chuan) = cu.ma_chuan);
end $function$;

CREATE OR REPLACE FUNCTION public.sua_ban_ghi(p_id uuid, p_du_lieu jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; r public.ban_ghi; m public.module; v_gia numeric;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  select * into m from public.module where id = b.module_id;
  r := jsonb_populate_record(b, p_du_lieu - 'id' - 'cong_ty_id' - 'module_id' - 'buoc_id' - 'so' - 'nguoi_tao' - 'he_sinh_thai_id');
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id
  from public.kiem_vi_tri_ban_ghi(b.cong_ty_id, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, false) p;
  if (r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) is distinct from (b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
     and not public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.sua', p_id, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Vị trí mới nằm ngoài phạm vi của bạn' using errcode = '42501';
  end if;
  update public.ban_ghi set tieu_de = r.tieu_de, mo_ta = r.mo_ta, phu_trach_id = r.phu_trach_id, phong_ban_id = r.phong_ban_id,
    khu_vuc_id = r.khu_vuc_id, han_chot = r.han_chot, uu_tien = r.uu_tien, cap_nhat_luc = now()
  where id = p_id;
  if p_du_lieu ? 'gia_tri' then
    if not public.co_quyen_ban_ghi(p_id, 'xem_nhay_cam') then raise exception 'Không có quyền sửa giá trị tiền' using errcode = '42501'; end if;
    v_gia := (p_du_lieu ->> 'gia_tri')::numeric;
    insert into public.ban_ghi_nhay_cam values (p_id, v_gia) on conflict (ban_ghi_id) do update set gia_tri = excluded.gia_tri;
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_nhay_cam', p_id::text, 'UPDATE', jsonb_build_object('cot_doi', jsonb_build_array('gia_tri')), b.cong_ty_id, b.he_sinh_thai_id);
  end if;
end $function$;

CREATE OR REPLACE FUNCTION public.ds_ban_ghi(p_cong_ty uuid, p_module uuid, p_chi_mo boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_ma text; v_co_tien boolean; v_an int;
  v_dau_thang timestamptz := date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh';
begin
  select ma into v_ma from public.module where id = p_module;
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'buoc_id', b.buoc_id, 'phu_trach_id', b.phu_trach_id,
      'phu_trach', nv.ho_ten, 'han_chot', b.han_chot, 'uu_tien', b.uu_tien, 'phong_ban_id', b.phong_ban_id, 'khu_vuc_id', b.khu_vuc_id,
      'tao_luc', b.tao_luc, 'cap_nhat_luc', b.cap_nhat_luc, 'ket_thuc_luc', b.ket_thuc_luc,
      'so_binh_luan', (select count(*) from public.ban_ghi_binh_luan x where x.ban_ghi_id = b.id),
      'kenh', kh.kenh, 'tin_chua_doc', kh.chua_doc, 'trang', kh.trang, 'tin_cuoi_khach', kh.tin_cuoi, 'nguon', d.nguon, 'khach_ten', d.ten, 'khach_sdt', d.sdt, 'dia_chi', d.dia_chi,
      'ly_do_ket_thuc', b.ly_do_ket_thuc, 'truong', b.truong, 'nhan', (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'ten', n.ten, 'mau', n.mau) order by n.thu_tu), '[]')
        from public.ban_ghi_nhan bn join public.module_nhan n on n.id = bn.nhan_id where bn.ban_ghi_id = b.id),
      'gia_tri', case when t.duoc then nc.gia_tri end, 'xem_tien', t.duoc,
      'ghim', g.ban_ghi_id is not null, 'vao_buoc_luc', vb.luc) order by g.ban_ghi_id is not null desc, g.luc desc, b.cap_nhat_luc desc), '[]'),
    coalesce(bool_or(t.duoc and nc.gia_tri is not null), false)
  into v, v_co_tien
  from public.ban_ghi b
  left join public.nhan_vien nv on nv.id = b.phu_trach_id
  left join public.doi_tac d on d.id = b.doi_tac_id
  left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = b.id
  left join public.ban_ghi_ghim g on g.ban_ghi_id = b.id and g.nhan_vien_id = public.toi()
  cross join lateral (select coalesce((select max(k.luc) from public.nhat_ky k
    where k.ban_ghi_id = b.id::text and k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id')), b.tao_luc) as luc) vb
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
    and (not p_chi_mo or public.giu_khi_chi_mo(b, v_dau_thang))
    and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
  if v_co_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  if p_chi_mo then
    select count(*) into v_an from public.ban_ghi b
    where b.cong_ty_id = p_cong_ty and b.module_id = p_module and not public.giu_khi_chi_mo(b, v_dau_thang)
      and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
    return jsonb_build_object('ds', v, 'so_an', v_an);
  end if;
  return v;
end $function$;

CREATE OR REPLACE FUNCTION public.nhac_han_crm()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_so int := 0; r record;
begin
  for r in
    with ung as (
      select b.id as doi_tuong_id, case when b.han_chot < v_nay then 'the_qua_han' else 'the_sap_han' end as loai, b.han_chot as ngay,
             b.he_sinh_thai_id as hst, b.phu_trach_id as nv, b.id as bg,
             case when b.han_chot < v_nay then 'Thẻ quá hạn ' || to_char(b.han_chot, 'DD/MM/YYYY')
                  when b.han_chot = v_nay then 'Thẻ đến hạn hôm nay' else 'Thẻ đến hạn ngày mai' end || ': ' || public.nhan_ban_ghi(b) as nd
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
      where b.ket_thuc_luc is null and b.phu_trach_id is not null and b.han_chot between v_nay - 7 and v_nay + 1
      union all
      -- người làm chính (doi_tuong_id = việc) và từng người cùng làm (doi_tuong_id = dòng ban_ghi_viec_nguoi của họ)
      select coalesce(n.id, v.id), case when v.han < v_nay then 'viec_qua_han' else 'viec_sap_han' end, v.han, b.he_sinh_thai_id,
             coalesce(n.nhan_vien_id, v.nguoi_lam_id), b.id,
             case when v.han < v_nay then 'Việc quá hạn ' || to_char(v.han, 'DD/MM/YYYY')
                  when v.han = v_nay then 'Việc đến hạn hôm nay' else 'Việc đến hạn ngày mai' end
               || coalesce(' lúc ' || to_char(v.han_gio, 'HH24:MI'), '')
               || ': ' || v.tieu_de || ' — ' || public.nhan_ban_ghi(b)
      from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
      cross join lateral (select null::uuid as id, null::uuid as nhan_vien_id
                          union all select x.id, x.nhan_vien_id from public.ban_ghi_viec_nguoi x where x.viec_id = v.id) n
      where v.xong_luc is null and b.ket_thuc_luc is null and v.han between v_nay - 7 and v_nay + 1
        and coalesce(n.nhan_vien_id, v.nguoi_lam_id) is not null
      union all
      -- như ds_cham_soc (081): hoạt động cuối = muộn nhất của (cập nhật thẻ, vào Khách, lần chăm sóc, bình luận)
      select b.id, 'cham_soc', (x.cuoi at time zone 'Asia/Ho_Chi_Minh')::date, b.he_sinh_thai_id, b.phu_trach_id, b.id,
             'Khách cần chăm sóc (' || floor(extract(epoch from now() - x.cuoi) / 86400)::int || ' ngày chưa có hoạt động): ' || public.nhan_ban_ghi(b)
      from public.ban_ghi b
      join public.module m on m.id = b.module_id
      join public.module_buoc mb on mb.id = b.buoc_id and mb.nhom = 'khach' and mb.loai <> 'huy'
      cross join lateral (select greatest(b.cap_nhat_luc, b.chuyen_khach_luc,
        (select max(c.luc) from public.ban_ghi_cham_soc c where c.ban_ghi_id = b.id),
        (select max(bl.tao_luc) from public.ban_ghi_binh_luan bl where bl.ban_ghi_id = b.id)) as cuoi) x
      where b.phu_trach_id is not null and x.cuoi <= now() - make_interval(days => m.cham_soc_ngay)
    ), moi as (
      insert into public.nhac_da_gui (doi_tuong_id, loai, ngay, nhan_vien_id)
      select doi_tuong_id, loai, ngay, nv from ung on conflict do nothing
      returning doi_tuong_id, loai, ngay
    )
    select u.* from ung u join moi using (doi_tuong_id, loai, ngay)
  loop
    perform public.gui_thong_bao(r.hst, r.nv, r.nd, r.bg);
    v_so := v_so + 1;
  end loop;
  return v_so;
end $function$;

CREATE OR REPLACE FUNCTION public.bao_cao_module(p_cong_ty uuid, p_module uuid, p_tu date, p_den date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
             -- 160: giai đoạn gộp theo ma_chuan; tên / thứ tự theo pipeline mặc định của HST (không có thì của chính bước)
             mb.ma_chuan, coalesce(gd.ten, mb.ten) gd_ten, coalesce(gd.thu_tu, mb.thu_tu) gd_thu_tu,
             public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) duoc_tien
      from public.ban_ghi b
      join public.module_buoc mb on mb.id = b.buoc_id
      left join lateral (select d0.ten, d0.thu_tu from public.module_buoc d0 join public.module_pipeline p0 on p0.id = d0.pipeline_id
                         where d0.module_id = p_module and d0.ma_chuan = mb.ma_chuan and p0.cong_ty_id is null and p0.khu_vuc_id is null
                         order by d0.dang_hoat_dong desc limit 1) gd on true
      left join public.nhan_vien nv on nv.id = b.phu_trach_id
      left join public.khu_vuc kv on kv.id = b.khu_vuc_id
      left join public.doi_tac d on d.id = b.doi_tac_id
      where b.cong_ty_id = p_cong_ty and b.module_id = p_module
        and (b.ket_thuc_luc is null or (b.ket_thuc_luc >= v_tu and b.ket_thuc_luc < v_den) or (b.tao_luc >= v_tu and b.tao_luc < v_den))
        and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)) x
    left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = x.id),
  -- cùng một bộ cột cho bốn cách nhóm: mỗi thẻ góp vào đúng một dòng của mỗi nhóm
  nhom as (
    select n.nhom, n.id, n.ten, min(n.thu_tu) thu_tu,
           count(*) filter (where la_moi) moi, count(*) filter (where la_mo) dang_mo,
           count(*) filter (where la_chot) chot, sum(gia_tri) filter (where la_chot) gia_tri,
           count(*) filter (where la_thua) thua, count(*) filter (where la_qua_han) qua_han,
           round(100.0 * count(*) filter (where la_chot) / nullif(count(*) filter (where la_chot or la_thua), 0)) ti_le_chot
    from the t
    cross join lateral (values ('nguoi', t.phu_trach_id::text, coalesce(t.ho_ten, 'Chưa giao'), null::int),
                               ('khu_vuc', t.khu_vuc_id::text, coalesce(t.khu_vuc, 'Chưa gán khu vực'), null),
                               ('nguon', t.nguon, t.nguon, null),
                               ('giai_doan', t.ma_chuan, t.gd_ten, t.gd_thu_tu)) n(nhom, id, ten, thu_tu)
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
    'theo_nguoi', (select coalesce(jsonb_agg(to_jsonb(x) - 'nhom' - 'thu_tu' order by chot desc, moi desc, ten), '[]') from nhom x where x.nhom = 'nguoi'),
    'theo_khu_vuc', (select coalesce(jsonb_agg(to_jsonb(x) - 'nhom' - 'thu_tu' order by chot desc, moi desc, ten), '[]') from nhom x where x.nhom = 'khu_vuc'),
    'theo_nguon', (select coalesce(jsonb_agg(to_jsonb(x) - 'nhom' - 'thu_tu' order by chot desc, moi desc, ten), '[]') from nhom x where x.nhom = 'nguon'),
    'theo_giai_doan', (select coalesce(jsonb_agg(to_jsonb(x) - 'nhom' - 'thu_tu' order by thu_tu, ten), '[]') from nhom x where x.nhom = 'giai_doan'),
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
end $function$;

drop function public.chuan_loai_tep(jsonb);
drop function public.tep_dung_loai(text, text[]);

alter table public.ban_ghi drop constraint ban_ghi_han_gio_can_ngay, drop column han_gio;
alter table public.ban_ghi_viec drop column loai_tep;
alter table public.module_viec_mau drop column loai_tep;
alter table public.module_buoc drop column bat_han, drop column tao_lich_hen, drop column cho_tra_ve, drop column doanh_thu;

delete from public.schema_migrations where ten = '241_co_giai_doan_nhiem_vu';

commit;
