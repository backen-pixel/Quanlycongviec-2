-- 563: MẪU QUY CÁCH THEO NHÓM HÀNG (đặc tả docs/modules/quy-cach-san-pham.md, Đợt 1).
--   · hang_hoa_nhom.quy_cach_mau: {truong: [{ma, nhan, kieu so|chon|chu, don_vi?, lua_chon?, cho_go_khac?, bat_buoc?}], he_so: {kieu cai|m_dai|m2, a?, b?}}.
--   · hang_hoa.quy_cach_ct: giá trị mặc định của hàng {ma: giá_trị}. ban_ghi_dong.quy_cach_ct: {nhom_id, gt: {ma: giá_trị}}.
--   Chữ quy_cach vẫn là bản chính (in, xưởng, lắp, thu mua đọc); quy_cach_ct chỉ để mở lại ô theo mẫu. Màn ghép chữ + tính hệ số.
--   chung_tu_dong không thêm cột, tao_chung_tu không sửa (chứng từ giữ chữ + hệ số lúc lập — không hồi tố).
--   Hàm mới luu_mau_quy_cach (quyền = quan_ly_hang_hoa như sửa hàng). luu_hang_hoa / luu_dong_ban_ghi / ds_dong_ban_ghi: thân 258 + quy_cach_ct.
--   Quyền: không nới, không siết. Không đụng 5 hàm chung. Hoàn tác: 563_quy_cach_mau_rollback.sql.
begin;

-- Giá trị điền: object ≤ 20 khoá, khoá là mã trường, giá trị chữ / số ≤ 100 ký tự.
create function public.quy_cach_gt_hop_le(p jsonb) returns boolean
language sql immutable set search_path = '' as $$
  select jsonb_typeof(p) = 'object'
    and (select count(*) from jsonb_each(p)) <= 20
    and not exists (select 1 from jsonb_each(p) e
      where e.key !~ '^[a-z0-9_]{1,30}$' or jsonb_typeof(e.value) not in ('string', 'number') or length(e.value #>> '{}') > 100)
$$;

create function public.quy_cach_mau_hop_le(p jsonb) returns boolean
language plpgsql immutable set search_path = '' as $$
declare t jsonb; v_ma text[] := '{}'; v_so text[] := '{}'; h jsonb;
begin
  if jsonb_typeof(p) <> 'object' or jsonb_typeof(p -> 'truong') <> 'array'
     or jsonb_array_length(p -> 'truong') not between 1 and 20 then return false; end if;
  for t in select * from jsonb_array_elements(p -> 'truong') loop
    if jsonb_typeof(t) <> 'object' or coalesce(t ->> 'ma', '') !~ '^[a-z0-9_]{1,30}$' or (t ->> 'ma') = any(v_ma)
       or length(trim(coalesce(t ->> 'nhan', ''))) not between 1 and 50
       or coalesce(t ->> 'kieu', '') not in ('so', 'chon', 'chu')
       or (t ? 'don_vi' and jsonb_typeof(t -> 'don_vi') not in ('string', 'null'))
       or length(t ->> 'don_vi') > 20
       or (t ? 'bat_buoc' and jsonb_typeof(t -> 'bat_buoc') not in ('boolean', 'null'))
       or (t ? 'cho_go_khac' and jsonb_typeof(t -> 'cho_go_khac') not in ('boolean', 'null')) then return false; end if;
    if t ? 'lua_chon' and jsonb_typeof(t -> 'lua_chon') <> 'null' then
      if jsonb_typeof(t -> 'lua_chon') <> 'array' or jsonb_array_length(t -> 'lua_chon') > 50
         or exists (select 1 from jsonb_array_elements(t -> 'lua_chon') l
                    where jsonb_typeof(l) <> 'string' or length(trim(l #>> '{}')) not between 1 and 100) then return false; end if;
    end if;
    if t ->> 'kieu' = 'chon' and coalesce(jsonb_array_length(case when jsonb_typeof(t -> 'lua_chon') = 'array' then t -> 'lua_chon' end), 0) = 0 then
      return false;
    end if;
    v_ma := v_ma || (t ->> 'ma');
    if t ->> 'kieu' = 'so' then v_so := v_so || (t ->> 'ma'); end if;
  end loop;
  h := coalesce(p -> 'he_so', '{"kieu": "cai"}');
  if jsonb_typeof(h) <> 'object' then return false; end if;
  return case coalesce(h ->> 'kieu', 'cai')
    when 'cai' then true
    when 'm_dai' then (h ->> 'a') = any(v_so)
    when 'm2' then (h ->> 'a') = any(v_so) and (h ->> 'b') = any(v_so) and (h ->> 'a') <> (h ->> 'b')
    else false end;
end $$;

-- Dòng hàng: {nhom_id, gt} — CHECK không được chứa truy vấn con nên gói vào hàm.
create function public.quy_cach_dong_hop_le(p jsonb) returns boolean
language sql immutable set search_path = '' as $$
  select jsonb_typeof(p) = 'object' and p ?& array['nhom_id', 'gt'] and (select count(*) from jsonb_object_keys(p)) = 2
    and coalesce(p ->> 'nhom_id', '') ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    and public.quy_cach_gt_hop_le(p -> 'gt')
$$;

alter table public.hang_hoa_nhom add column quy_cach_mau jsonb
  constraint hang_hoa_nhom_quy_cach_mau_check check (quy_cach_mau is null or public.quy_cach_mau_hop_le(quy_cach_mau));
alter table public.hang_hoa add column quy_cach_ct jsonb
  constraint hang_hoa_quy_cach_ct_check check (quy_cach_ct is null or public.quy_cach_gt_hop_le(quy_cach_ct));
alter table public.ban_ghi_dong add column quy_cach_ct jsonb
  constraint ban_ghi_dong_quy_cach_ct_check check (quy_cach_ct is null or public.quy_cach_dong_hop_le(quy_cach_ct));

-- Sửa mẫu ghi nhật ký (ai, nhóm, lúc nào). Nhóm tạo mới qua luu_hang_hoa cũng ghi.
create trigger nhat_ky_hang_hoa_nhom after insert or update or delete on public.hang_hoa_nhom for each row execute function public.ghi_nhat_ky();

-- Lưu / bỏ mẫu của một nhóm. p_mau null = bỏ mẫu (ô quy cách về chữ tự do).
create function public.luu_mau_quy_cach(p_nhom uuid, p_mau jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare n public.hang_hoa_nhom;
begin
  select * into n from public.hang_hoa_nhom where id = p_nhom for update;
  if not found or not public.quan_ly_hang_hoa(n.he_sinh_thai_id, n.cong_ty_id) then
    raise exception '%', case when found and n.cong_ty_id is null then 'Chỉ quản trị hệ sinh thái sửa được mẫu của nhóm dùng chung'
      else 'Không có nhóm này hoặc cần quyền Quản lý hàng hoá ở công ty của nhóm' end using errcode = '42501';
  end if;
  begin
    update public.hang_hoa_nhom set quy_cach_mau = case when jsonb_typeof(p_mau) = 'null' then null else p_mau end where id = p_nhom;
  exception when check_violation then
    raise exception 'Mẫu quy cách không hợp lệ (1–20 trường; mã chữ thường / số / _ không trùng; nhãn 1–50 ký tự; trường lựa chọn cần ít nhất 1 lựa chọn; hệ số m dài / m² phải chọn trường số)';
  end;
end $$;
revoke execute on function public.luu_mau_quy_cach(uuid, jsonb) from public, anon;
grant execute on function public.luu_mau_quy_cach(uuid, jsonb) to authenticated;

-- JSON null / {} → null (hàng không có giá trị mặc định).
create function public.quy_cach_ct_hang(p jsonb) returns jsonb language sql immutable set search_path = '' as $$
  select case when jsonb_typeof(p) = 'object' and p <> '{}'::jsonb then p end
$$;

-- ═══ Thân 258 + quy_cach_ct ═══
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
          'so_luong', d.so_luong, 'don_gia', d.don_gia, 'chiet_khau', d.chiet_khau, 'thue', d.thue, 'nhom', d.nhom, 'quy_cach', d.quy_cach, 'he_so', d.he_so, 'tang', d.tang, 'thanh_tien_khoa', d.thanh_tien_khoa, 'gia_von', d.gia_von, 'quy_cach_ct', d.quy_cach_ct, 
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
                                       nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von, quy_cach_ct)
      values (p_ban_ghi, v_i, h.id, coalesce(nullif(trim(v ->> 'ten'), ''), h.ten), coalesce(nullif(trim(v ->> 'don_vi'), ''), h.don_vi, 'cái'),
        (v ->> 'so_luong')::numeric, coalesce((v ->> 'don_gia')::numeric, h.gia_ban), coalesce((v ->> 'chiet_khau')::numeric, 0),
        coalesce((v ->> 'thue')::numeric, 0), nullif(trim(v ->> 'mo_ta'), ''),
        nullif(trim(v ->> 'nhom'), ''), nullif(trim(v ->> 'quy_cach'), ''), coalesce((v ->> 'he_so')::numeric, 1),
        coalesce((v ->> 'tang')::boolean, false), (v ->> 'thanh_tien_khoa')::numeric,
        case when v ? 'gia_von' then nullif((v ->> 'gia_von'), '')::numeric else h.gia_von end,   -- 258: không gửi → giá vốn của hàng hoá
        case when jsonb_typeof(v -> 'quy_cach_ct') = 'object' then v -> 'quy_cach_ct' end);   -- 563
    exception when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range or invalid_parameter_value then
      raise exception 'Dòng %: dữ liệu không hợp lệ (cần tên, số lượng > 0, đơn giá ≥ 0, chiết khấu / thuế 0–100%%, diễn giải ≤ 1000 ký tự, nhóm / quy cách ≤ 200 ký tự, hệ số > 0, thành tiền khoá ≥ 0, quy cách theo mẫu ≤ 20 trường × 100 ký tự)', v_i;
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
            gia_von = case when v ? 'gia_von' then nullif((v ->> 'gia_von'), '')::numeric else gia_von end,   -- 258
            quy_cach_ct = case when v ? 'quy_cach_ct' then public.quy_cach_ct_hang(v -> 'quy_cach_ct') else quy_cach_ct end   -- 563
          where id = (v ->> 'id')::uuid and he_sinh_thai_id = p_hst and cong_ty_id is not distinct from p_cong_ty
          returning id into v_id;
        if v_id is null then raise exception 'Không có hàng này trong phạm vi đang sửa'; end if;
      else
        insert into public.hang_hoa (he_sinh_thai_id, cong_ty_id, nhom_id, ma, ten, don_vi, gia_ban, mo_ta, dang_dung, thue, quy_cach, gia_von, quy_cach_ct)
        values (p_hst, p_cong_ty, v_nhom, trim(v ->> 'ma'), trim(v ->> 'ten'), coalesce(nullif(trim(v ->> 'don_vi'), ''), 'cái'),
          coalesce((v ->> 'gia_ban')::numeric, 0), nullif(trim(v ->> 'mo_ta'), ''), coalesce((v ->> 'dang_dung')::boolean, true),
          coalesce((v ->> 'thue')::numeric, 0), nullif(trim(v ->> 'quy_cach'), ''), nullif((v ->> 'gia_von'), '')::numeric, public.quy_cach_ct_hang(v -> 'quy_cach_ct'))
        on conflict (he_sinh_thai_id, cong_ty_id, ma) do update set ten = excluded.ten, don_vi = excluded.don_vi, gia_ban = excluded.gia_ban,
          nhom_id = excluded.nhom_id, mo_ta = excluded.mo_ta, dang_dung = excluded.dang_dung, sua_luc = now(),
          thue = case when v ? 'thue' then excluded.thue else public.hang_hoa.thue end,
          quy_cach = case when v ? 'quy_cach' then excluded.quy_cach else public.hang_hoa.quy_cach end,
          gia_von = case when v ? 'gia_von' then excluded.gia_von else public.hang_hoa.gia_von end,
          quy_cach_ct = case when v ? 'quy_cach_ct' then excluded.quy_cach_ct else public.hang_hoa.quy_cach_ct end;
      end if;
    exception
      when unique_violation then raise exception 'Dòng %: mã % đã có ở hàng khác', v_i, v ->> 'ma';
      when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range then
        raise exception 'Dòng %: dữ liệu không hợp lệ (mã chỉ gồm chữ, số, . _ / -; tên bắt buộc; giá ≥ 0; thuế 0–100%%; quy cách ≤ 200 ký tự; quy cách theo mẫu ≤ 20 trường × 100 ký tự)', v_i;
    end;
  end loop;
  return v_i;
end $function$;

insert into public.schema_migrations (ten) values ('563_quy_cach_mau');
commit;
