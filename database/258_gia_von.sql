-- 258: GIÁ VỐN / LÃI GỘP (QLCV1 CommercialItemsTable cột "Giá vốn"): giá vốn một đơn vị trên hàng hoá, dòng hàng thẻ, dòng chứng từ.
--   hang_hoa.gia_von (luu_hang_hoa: không gửi khoá → giữ). ban_ghi_dong.gia_von, chung_tu_dong.gia_von — đơn giá vốn / đơn vị (null = chưa có).
--   luu_dong_ban_ghi / sua_chung_tu: không gửi khoá gia_von → lấy giá vốn của hàng hoá đã chọn; tao_chung_tu chép sang chứng từ;
--   ds_dong_ban_ghi / chi_tiet_chung_tu trả gia_von. Lãi gộp = thành tiền − giá vốn × SL × hệ số (tính ở giao diện; hàng tặng vẫn tính vốn).
--   Không in lên tờ báo giá. Quyền đọc như dòng hàng (cần "Xem giá trị tiền").
--   Hoàn tác: 258_gia_von_rollback.sql.
begin;

alter table public.hang_hoa add column gia_von numeric(16, 0) constraint hang_hoa_gia_von_check check (gia_von is null or gia_von >= 0);
alter table public.ban_ghi_dong add column gia_von numeric(16, 0) constraint ban_ghi_dong_gia_von_check check (gia_von is null or gia_von >= 0);
alter table public.chung_tu_dong add column gia_von numeric(16, 0) constraint chung_tu_dong_gia_von_check check (gia_von is null or gia_von >= 0);

CREATE OR REPLACE FUNCTION public.ds_dong_ban_ghi(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem_nhay_cam') then
    raise exception 'Cần quyền "Xem giá trị tiền" của thẻ này' using errcode = '42501';
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_dong', p_ban_ghi::text, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  return (select jsonb_build_object(
      'dong', coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'hang_hoa_id', d.hang_hoa_id, 'ma', h.ma, 'ten', d.ten, 'mo_ta', d.mo_ta, 'don_vi', d.don_vi,
          'so_luong', d.so_luong, 'don_gia', d.don_gia, 'chiet_khau', d.chiet_khau, 'thue', d.thue, 'nhom', d.nhom, 'quy_cach', d.quy_cach, 'he_so', d.he_so, 'tang', d.tang, 'thanh_tien_khoa', d.thanh_tien_khoa, 'gia_von', d.gia_von, 
          'thanh_tien', d.thanh_tien, 'tien_thue', d.tien_thue) order by d.thu_tu) filter (where d.id is not null), '[]'),
      'tong_truoc_thue', coalesce(sum(d.thanh_tien), 0), 'tien_thue', coalesce(sum(d.tien_thue), 0),
      'tong', coalesce(sum(d.thanh_tien + d.tien_thue), 0),
      'sua', public.co_quyen_ban_ghi(p_ban_ghi, 'sua'))
    from (select 1) x left join public.ban_ghi_dong d on d.ban_ghi_id = p_ban_ghi left join public.hang_hoa h on h.id = d.hang_hoa_id);
end $function$;

CREATE OR REPLACE FUNCTION public.luu_dong_ban_ghi(p_ban_ghi uuid, p_ds jsonb)
 RETURNS numeric
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v jsonb; h public.hang_hoa; v_i int := 0; v_tong numeric; v_cu numeric;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi for update;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem_nhay_cam') then
    raise exception 'Cần quyền sửa thẻ và "Xem giá trị tiền" để sửa dòng hàng' using errcode = '42501';
  end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách dòng hàng không hợp lệ'; end if;
  if jsonb_array_length(p_ds) > 200 then raise exception 'Mỗi thẻ tối đa 200 dòng hàng'; end if;
  delete from public.ban_ghi_dong where ban_ghi_id = p_ban_ghi;
  for v in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1;
    h := null;
    if nullif(v ->> 'hang_hoa_id', '') is not null then
      select * into h from public.hang_hoa where id = (v ->> 'hang_hoa_id')::uuid
        and he_sinh_thai_id = b.he_sinh_thai_id and (cong_ty_id is null or cong_ty_id = b.cong_ty_id);
      if not found then raise exception 'Dòng %: hàng không có trong danh mục của công ty này', v_i; end if;
    end if;
    begin
      insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta,
                                       nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von)
      values (p_ban_ghi, v_i, h.id, coalesce(nullif(trim(v ->> 'ten'), ''), h.ten), coalesce(nullif(trim(v ->> 'don_vi'), ''), h.don_vi, 'cái'),
        (v ->> 'so_luong')::numeric, coalesce((v ->> 'don_gia')::numeric, h.gia_ban), coalesce((v ->> 'chiet_khau')::numeric, 0),
        coalesce((v ->> 'thue')::numeric, 0), nullif(trim(v ->> 'mo_ta'), ''),
        nullif(trim(v ->> 'nhom'), ''), nullif(trim(v ->> 'quy_cach'), ''), coalesce((v ->> 'he_so')::numeric, 1),
        coalesce((v ->> 'tang')::boolean, false), (v ->> 'thanh_tien_khoa')::numeric,
        case when v ? 'gia_von' then nullif((v ->> 'gia_von'), '')::numeric else h.gia_von end);   -- 258: không gửi → giá vốn của hàng hoá
    exception when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range or invalid_parameter_value then
      raise exception 'Dòng %: dữ liệu không hợp lệ (cần tên, số lượng > 0, đơn giá ≥ 0, chiết khấu / thuế 0–100%%, diễn giải ≤ 1000 ký tự, nhóm / quy cách ≤ 200 ký tự, hệ số > 0, thành tiền khoá ≥ 0)', v_i;
    end;
  end loop;

  select sum(thanh_tien + tien_thue) into v_tong from public.ban_ghi_dong where ban_ghi_id = p_ban_ghi;
  if v_tong is not null then
    select gia_tri into v_cu from public.ban_ghi_nhay_cam where ban_ghi_id = p_ban_ghi;
    if v_cu is distinct from v_tong then
      insert into public.ban_ghi_nhay_cam values (p_ban_ghi, v_tong) on conflict (ban_ghi_id) do update set gia_tri = excluded.gia_tri;
      insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
      values (auth.uid(), 'ban_ghi_nhay_cam', p_ban_ghi::text, 'UPDATE', jsonb_build_object('cot_doi', jsonb_build_array('gia_tri'), 'tu', 'dong_hang'),
              b.cong_ty_id, b.he_sinh_thai_id);
    end if;
  end if;
  return coalesce(v_tong, 0);
end $function$;

CREATE OR REPLACE FUNCTION public.tao_chung_tu(b ban_ghi, p_loai text, p_goc uuid, p_tt jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_id uuid; v_so int; v_pb int := 1; v_kieu text; v_ck numeric;
begin
  v_kieu := coalesce(nullif(p_tt ->> 'chiet_khau_kieu', ''), 'tien');
  v_ck := coalesce((p_tt ->> 'chiet_khau')::numeric, 0);
  if v_kieu not in ('tien', 'phan_tram') or v_ck < 0 or (v_kieu = 'phan_tram' and v_ck > 100) or (v_kieu = 'tien' and v_ck <> round(v_ck)) then
    raise exception 'Chiết khấu tổng không hợp lệ (số tiền ≥ 0 hoặc 0–100%%)';
  end if;
  if length(p_tt ->> 'ghi_chu') > 2000 or length(p_tt ->> 'dieu_khoan') > 2000 then raise exception 'Ghi chú / điều khoản tối đa 2000 ký tự'; end if;
  perform pg_advisory_xact_lock(hashtext('chung_tu:' || b.cong_ty_id::text || p_loai));
  if p_loai = 'bao_gia' then
    select so, max(phien_ban) + 1 into v_so, v_pb from public.chung_tu
      where ban_ghi_id = b.id and loai = 'bao_gia' group by so order by so limit 1;
  end if;
  if v_so is null then
    v_so := coalesce((select max(so) from public.chung_tu where cong_ty_id = b.cong_ty_id and loai = p_loai), 0) + 1;
    v_pb := 1;
  end if;
  insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, phien_ban, goc_id, trang_thai, han, ghi_chu, nguoi_tao,
                               dieu_khoan, chiet_khau_kieu, chiet_khau)
  values (b.he_sinh_thai_id, b.cong_ty_id, b.id, p_loai, v_so, v_pb, p_goc,
          case p_loai when 'bao_gia' then 'nhap' when 'don_hang' then 'moi' else 'chua_thu' end,
          (p_tt ->> 'han')::date, nullif(trim(p_tt ->> 'ghi_chu'), ''), public.toi(), nullif(trim(p_tt ->> 'dieu_khoan'), ''), v_kieu, v_ck)
  returning id into v_id;
  if p_goc is null then
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von)
    select v_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von from public.ban_ghi_dong where ban_ghi_id = b.id;
  else
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von)
    select v_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von from public.chung_tu_dong where chung_tu_id = p_goc;
  end if;
  if not found then raise exception 'Thẻ chưa có dòng hàng — thêm dòng hàng trước khi lập báo giá'; end if;
  perform public.tinh_tong_chung_tu(v_id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', v_id::text, 'INSERT', jsonb_build_object('loai', p_loai, 'ma', public.ma_chung_tu(p_loai, v_so, v_pb), 'the', b.id),
          b.cong_ty_id, b.he_sinh_thai_id);
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.sua_chung_tu(p_id uuid, p_du_lieu jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c public.chung_tu; d jsonb := coalesce(p_du_lieu, '{}'); v jsonb; h public.hang_hoa; v_i int := 0; v_thu numeric; v_tong numeric;
  v_truoc jsonb; r public.chung_tu_dong;
begin
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if;
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if c.loai = 'bao_gia' then raise exception 'Báo giá không sửa trực tiếp — sửa dòng hàng của thẻ rồi tạo báo giá phiên bản mới'; end if;
  if c.trang_thai = 'huy' then raise exception 'Chứng từ đã huỷ — không sửa được'; end if;
  if c.loai = 'don_hang' and c.trang_thai = 'hoan_thanh' then raise exception 'Đơn đã hoàn thành — chuyển về "Đang làm" rồi mới sửa'; end if;
  if c.loai = 'don_hang' and (d ? 'dong' or d ? 'chiet_khau' or d ? 'chiet_khau_kieu')
     and exists (select 1 from public.chung_tu x where x.goc_id = p_id and x.trang_thai <> 'huy') then
    raise exception 'Đơn đã lập hoá đơn — sửa dòng hàng ở hoá đơn, hoặc huỷ hoá đơn trước';
  end if;
  v_truoc := jsonb_build_object('han', c.han, 'ngay', c.ngay, 'ghi_chu', c.ghi_chu, 'dieu_khoan', c.dieu_khoan,
    'chiet_khau_kieu', c.chiet_khau_kieu, 'chiet_khau', c.chiet_khau, 'tong_tien', c.tong_tien);

  if d ? 'han' then c.han := nullif(d ->> 'han', '')::date; end if;
  if d ? 'ngay' then c.ngay := coalesce(nullif(d ->> 'ngay', '')::date, c.ngay); end if;
  if d ? 'ghi_chu' then c.ghi_chu := nullif(trim(d ->> 'ghi_chu'), ''); end if;
  if d ? 'dieu_khoan' then c.dieu_khoan := nullif(trim(d ->> 'dieu_khoan'), ''); end if;
  if length(c.ghi_chu) > 2000 or length(c.dieu_khoan) > 2000 then raise exception 'Ghi chú / điều khoản tối đa 2000 ký tự'; end if;
  if d ? 'chiet_khau_kieu' then c.chiet_khau_kieu := coalesce(nullif(d ->> 'chiet_khau_kieu', ''), 'tien'); end if;
  if d ? 'chiet_khau' then c.chiet_khau := coalesce((d ->> 'chiet_khau')::numeric, 0); end if;
  if c.chiet_khau_kieu not in ('tien', 'phan_tram') or c.chiet_khau < 0 or (c.chiet_khau_kieu = 'phan_tram' and c.chiet_khau > 100)
     or (c.chiet_khau_kieu = 'tien' and c.chiet_khau <> round(c.chiet_khau)) then
    raise exception 'Chiết khấu tổng không hợp lệ (số tiền ≥ 0 hoặc 0–100%%)';
  end if;
  update public.chung_tu set han = c.han, ngay = c.ngay, ghi_chu = c.ghi_chu, dieu_khoan = c.dieu_khoan,
    chiet_khau_kieu = c.chiet_khau_kieu, chiet_khau = c.chiet_khau, cap_nhat_luc = now() where id = p_id;

  if d ? 'dong' then
    if jsonb_typeof(d -> 'dong') <> 'array' then raise exception 'Danh sách dòng hàng không hợp lệ'; end if;
    if jsonb_array_length(d -> 'dong') = 0 then raise exception 'Chứng từ phải có ít nhất một dòng hàng'; end if;
    if jsonb_array_length(d -> 'dong') > 200 then raise exception 'Mỗi chứng từ tối đa 200 dòng hàng'; end if;
    delete from public.chung_tu_dong where chung_tu_id = p_id;
    for v in select * from jsonb_array_elements(d -> 'dong') loop
      v_i := v_i + 1;
      h := null;
      if nullif(v ->> 'hang_hoa_id', '') is not null then
        select * into h from public.hang_hoa where id = (v ->> 'hang_hoa_id')::uuid
          and he_sinh_thai_id = c.he_sinh_thai_id and (cong_ty_id is null or cong_ty_id = c.cong_ty_id);
        if not found then raise exception 'Dòng %: hàng không có trong danh mục của công ty này', v_i; end if;
      end if;
      begin
        -- chung_tu_dong chỉ có vài ràng buộc (dòng vốn chép từ ban_ghi_dong đã kiểm) → kiểm ở đây đủ như ban_ghi_dong
        r.ten := coalesce(nullif(trim(v ->> 'ten'), ''), h.ten);
        r.don_vi := coalesce(nullif(trim(v ->> 'don_vi'), ''), h.don_vi, 'cái');
        r.so_luong := (v ->> 'so_luong')::numeric;
        r.don_gia := coalesce((v ->> 'don_gia')::numeric, h.gia_ban, 0);
        r.chiet_khau := coalesce((v ->> 'chiet_khau')::numeric, 0);
        r.thue := coalesce((v ->> 'thue')::numeric, 0);
        r.mo_ta := nullif(trim(v ->> 'mo_ta'), '');
        if coalesce(length(r.ten), 0) not between 1 and 255 or length(r.don_vi) > 30 or not coalesce(r.so_luong > 0, false) or r.don_gia < 0
           or r.chiet_khau not between 0 and 100 or r.thue not between 0 and 100 or length(r.mo_ta) > 1000 then
          raise check_violation;
        end if;
        insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta,
                                          nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von)
        values (p_id, v_i, h.id, r.ten, r.don_vi, r.so_luong, r.don_gia, r.chiet_khau, r.thue, r.mo_ta,
          nullif(trim(v ->> 'nhom'), ''), nullif(trim(v ->> 'quy_cach'), ''), coalesce((v ->> 'he_so')::numeric, 1),
          coalesce((v ->> 'tang')::boolean, false), (v ->> 'thanh_tien_khoa')::numeric,
          case when v ? 'gia_von' then nullif((v ->> 'gia_von'), '')::numeric else h.gia_von end);   -- 258
      exception when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range or invalid_parameter_value then
        raise exception 'Dòng %: dữ liệu không hợp lệ (cần tên, số lượng > 0, đơn giá ≥ 0, chiết khấu / thuế 0–100%%, diễn giải ≤ 1000 ký tự, nhóm / quy cách ≤ 200 ký tự, hệ số > 0, thành tiền khoá ≥ 0)', v_i;
      end;
    end loop;
  end if;

  perform public.tinh_tong_chung_tu(p_id);
  select tong_tien into v_tong from public.chung_tu where id = p_id;
  if c.loai = 'hoa_don' then
    select coalesce(sum(so_tien), 0) into v_thu from public.khoan_thu where chung_tu_id = p_id;
    if v_thu > v_tong then
      raise exception 'Tổng mới (% đ) nhỏ hơn số đã thu (% đ) — xoá bớt khoản thu trước', to_char(v_tong, 'FM999G999G999G999'), to_char(v_thu, 'FM999G999G999G999');
    end if;
    perform public.cap_nhat_tt_hoa_don(p_id);
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'UPDATE', v_truoc,
          jsonb_build_object('han', c.han, 'ngay', c.ngay, 'ghi_chu', c.ghi_chu, 'dieu_khoan', c.dieu_khoan, 'chiet_khau_kieu', c.chiet_khau_kieu,
            'chiet_khau', c.chiet_khau, 'tong_tien', v_tong, 'sua_dong', d ? 'dong'), c.cong_ty_id, c.he_sinh_thai_id);
end $function$;

CREATE OR REPLACE FUNCTION public.luu_hang_hoa(p_hst uuid, p_cong_ty uuid, p_ds jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_i int := 0; v_nhom uuid; v_ten_nhom text; v_id uuid;
begin
  if not public.quan_ly_hang_hoa(p_hst, p_cong_ty) then
    raise exception '%', case when p_cong_ty is null then 'Chỉ quản trị hệ sinh thái sửa được hàng dùng chung'
      else 'Cần quyền Quản lý hàng hoá ở công ty này' end using errcode = '42501';
  end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách hàng không hợp lệ'; end if;
  if jsonb_array_length(p_ds) > 2000 then raise exception 'Mỗi lần tối đa 2000 dòng'; end if;
  if (select count(distinct upper(n ->> 'ma')) from jsonb_array_elements(p_ds) n) <> jsonb_array_length(p_ds) then
    raise exception 'Mã hàng bị trùng trong danh sách';
  end if;
  for v in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1;
    v_nhom := null; v_ten_nhom := nullif(trim(v ->> 'nhom'), '');
    if v_ten_nhom is not null then
      select id into v_nhom from public.hang_hoa_nhom
        where he_sinh_thai_id = p_hst and (cong_ty_id is null or cong_ty_id = p_cong_ty) and lower(ten) = lower(v_ten_nhom)
        order by cong_ty_id nulls last limit 1;
      if v_nhom is null then
        insert into public.hang_hoa_nhom (he_sinh_thai_id, cong_ty_id, ten) values (p_hst, p_cong_ty, v_ten_nhom) returning id into v_nhom;
      end if;
    end if;
    begin
      if (v ->> 'id') is not null then
        update public.hang_hoa set ma = trim(v ->> 'ma'), ten = trim(v ->> 'ten'), don_vi = coalesce(nullif(trim(v ->> 'don_vi'), ''), 'cái'),
            gia_ban = coalesce((v ->> 'gia_ban')::numeric, 0), nhom_id = v_nhom, mo_ta = nullif(trim(v ->> 'mo_ta'), ''),
            dang_dung = coalesce((v ->> 'dang_dung')::boolean, true), sua_luc = now(),
            thue = case when v ? 'thue' then coalesce((v ->> 'thue')::numeric, 0) else thue end,
            quy_cach = case when v ? 'quy_cach' then nullif(trim(v ->> 'quy_cach'), '') else quy_cach end,
            gia_von = case when v ? 'gia_von' then nullif((v ->> 'gia_von'), '')::numeric else gia_von end   -- 258
          where id = (v ->> 'id')::uuid and he_sinh_thai_id = p_hst and cong_ty_id is not distinct from p_cong_ty
          returning id into v_id;
        if v_id is null then raise exception 'Không có hàng này trong phạm vi đang sửa'; end if;
      else
        insert into public.hang_hoa (he_sinh_thai_id, cong_ty_id, nhom_id, ma, ten, don_vi, gia_ban, mo_ta, dang_dung, thue, quy_cach, gia_von)
        values (p_hst, p_cong_ty, v_nhom, trim(v ->> 'ma'), trim(v ->> 'ten'), coalesce(nullif(trim(v ->> 'don_vi'), ''), 'cái'),
          coalesce((v ->> 'gia_ban')::numeric, 0), nullif(trim(v ->> 'mo_ta'), ''), coalesce((v ->> 'dang_dung')::boolean, true),
          coalesce((v ->> 'thue')::numeric, 0), nullif(trim(v ->> 'quy_cach'), ''), nullif((v ->> 'gia_von'), '')::numeric)
        on conflict (he_sinh_thai_id, cong_ty_id, ma) do update set ten = excluded.ten, don_vi = excluded.don_vi, gia_ban = excluded.gia_ban,
          nhom_id = excluded.nhom_id, mo_ta = excluded.mo_ta, dang_dung = excluded.dang_dung, sua_luc = now(),
          thue = case when v ? 'thue' then excluded.thue else public.hang_hoa.thue end,
          quy_cach = case when v ? 'quy_cach' then excluded.quy_cach else public.hang_hoa.quy_cach end,
          gia_von = case when v ? 'gia_von' then excluded.gia_von else public.hang_hoa.gia_von end;
      end if;
    exception
      when unique_violation then raise exception 'Dòng %: mã % đã có ở hàng khác', v_i, v ->> 'ma';
      when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range then
        raise exception 'Dòng %: dữ liệu không hợp lệ (mã chỉ gồm chữ, số, . _ / -; tên bắt buộc; giá ≥ 0; thuế 0–100%%; quy cách ≤ 200 ký tự)', v_i;
    end;
  end loop;
  return v_i;
end $function$;

CREATE OR REPLACE FUNCTION public.chi_tiet_chung_tu(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c public.chung_tu; b public.ban_ghi;
begin
  select * into c from public.chung_tu where id = p_id;
  if not found then raise exception 'Không có chứng từ này'; end if;
  b := public.kiem_quyen_tien(c.ban_ghi_id, null);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'XEM', c.cong_ty_id, c.he_sinh_thai_id);
  return to_jsonb(c) || jsonb_build_object(
    'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban),
    'het_han', public.bao_gia_het_han(c.loai, c.trang_thai, c.han),
    'xoa_duoc', c.loai = 'bao_gia' and c.trang_thai = 'nhap' and public.co_quyen_ban_ghi(b.id, 'sua'),
    'goc', (select jsonb_build_object('id', g.id, 'loai', g.loai, 'ma', public.ma_chung_tu(g.loai, g.so, g.phien_ban)) from public.chung_tu g where g.id = c.goc_id),
    'tiep', (select jsonb_agg(jsonb_build_object('id', x.id, 'loai', x.loai, 'ma', public.ma_chung_tu(x.loai, x.so, x.phien_ban), 'trang_thai', x.trang_thai))
             from public.chung_tu x where x.goc_id = c.id),
    'nguoi_tao_ten', (select ho_ten from public.nhan_vien where id = c.nguoi_tao),
    'cong_ty', (select jsonb_build_object('ten', ct.ten, 'ma_so_thue', ct.ma_so_thue, 'dia_chi', ct.dia_chi, 'so_dien_thoai', ct.so_dien_thoai, 'email', ct.email, 'mau_in', ct.mau_in)
                from public.cong_ty ct where ct.id = c.cong_ty_id),
    'khach', (select jsonb_build_object('ten', d.ten, 'sdt', d.sdt, 'email', d.email, 'dia_chi', d.dia_chi, 'ma_so_thue', d.ma_so_thue, 'ten_cong_ty', d.ten_cong_ty) from public.doi_tac d where d.id = b.doi_tac_id),
    'the', jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
             'module', (select ma from public.module where id = b.module_id)),
    'dong', coalesce((select jsonb_agg(jsonb_build_object('ten', d.ten, 'mo_ta', d.mo_ta, 'don_vi', d.don_vi, 'so_luong', d.so_luong, 'don_gia', d.don_gia,
             'chiet_khau', d.chiet_khau, 'thue', d.thue, 'thanh_tien', d.thanh_tien, 'tien_thue', d.tien_thue, 'ma', h.ma, 'nhom', d.nhom, 'quy_cach', d.quy_cach, 'he_so', d.he_so, 'tang', d.tang, 'thanh_tien_khoa', d.thanh_tien_khoa, 'gia_von', d.gia_von) order by d.thu_tu)
             from public.chung_tu_dong d left join public.hang_hoa h on h.id = d.hang_hoa_id where d.chung_tu_id = p_id), '[]'),
    'thu', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'so_tien', k.so_tien, 'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'ghi_chu', k.ghi_chu)
             order by k.ngay, k.tao_luc) from public.khoan_thu k where k.chung_tu_id = p_id), '[]'),
    'da_thu', coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p_id), 0),
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(b.id, 'sua'), 'chot', public.co_quyen_ban_ghi(b.id, 'chot')));
end $function$;

commit;
