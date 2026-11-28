-- 242: FORM ĐIỀN TRÊN VIỆC (QLCV1 "Phiếu khảo sát" / show_fill_form + form_config + form_data) + CHECKLIST THEO MỤC (ưu tiên, tệp)
--   — thân hàm dựng lại từ bản đang chạy trên DB dev (sau 241).
--   1. Form: module_viec_mau.form, ban_ghi_viec.form (cấu hình) + ban_ghi_viec.form_du_lieu (câu trả lời, { <id trường>: giá trị }).
--      Cấu hình { tieu_de, nut, truong: [{ id, nhom?, kieu, nhan, bat_buoc, goi_y?, lua_chon?: [{ id, nhan, khac? }] }] },
--      kieu: chu | doan | so | ngay | mot_lua_chon | nhieu_lua_chon | tep; ≤ 60 trường; kiểm + chuẩn hoá bằng kiem_form (nội bộ).
--      Giá trị: chu / doan → chuỗi; so → số; ngay → 'yyyy-mm-dd'; mot_lua_chon → { chon: id, khac? }; nhieu_lua_chon → { chon: [id], khac? };
--      tep → [id tệp gắn việc] (chỉ giữ id tệp còn ở thẻ). kiem_form_du_lieu (nội bộ) kiểm theo kiểu, bỏ khoá không phải trường.
--      luu_viec_mau lưu cấu hình; sinh_viec_tu_mau chép sang việc; luu_viec_ban_ghi nhận form_du_lieu (quyền sửa thẻ như mọi trường việc);
--      tích xong việc có form còn trường bắt buộc trống → lỗi nêu tên trường. ds_viec_ban_ghi / viec_chan / viec_cua_toi trả form + form_du_lieu.
--   2. Mục checklist thêm uu_tien ('thap' | 'cao'; 'thuong' = mặc định, không lưu) và tep [id tệp] — id nằm trong mục nên sắp xếp / xoá mục
--      không lệch tệp. luu_viec_ban_ghi chỉ giữ id tệp còn ở thẻ. xoa_tep_ban_ghi gỡ id tệp khỏi checklist và form_du_lieu của việc.
--   Hoàn tác: 242_form_viec_rollback.sql.
begin;

-- ── Cột ──
alter table public.module_viec_mau add column form jsonb check (octet_length(form::text) <= 60000);
alter table public.ban_ghi_viec
  add column form jsonb check (octet_length(form::text) <= 60000),
  add column form_du_lieu jsonb not null default '{}' check (jsonb_typeof(form_du_lieu) = 'object' and octet_length(form_du_lieu::text) <= 100000);

-- ── Kiểm + chuẩn hoá cấu hình form (nội bộ). Không có trường = không có form (null). ──
create function public.kiem_form(p jsonb) returns jsonb
language plpgsql immutable set search_path = '' as $$
declare f jsonb; o jsonb; v_ds jsonb := '[]'; v_ids text[] := '{}'; v_oids text[]; v_lc jsonb; v_kieu text; v_nhan text; v_tieu text; v_nut text;
begin
  if p is null or jsonb_typeof(p) = 'null' then return null; end if;
  if jsonb_typeof(p) <> 'object' or coalesce(jsonb_typeof(p -> 'truong'), '') <> 'array' then raise exception 'Cấu hình form không hợp lệ'; end if;
  if jsonb_array_length(p -> 'truong') = 0 then return null; end if;
  if jsonb_array_length(p -> 'truong') > 60 then raise exception 'Form tối đa 60 trường'; end if;
  if coalesce(jsonb_typeof(p -> 'tieu_de'), 'null') not in ('string', 'null') or coalesce(jsonb_typeof(p -> 'nut'), 'null') not in ('string', 'null') then
    raise exception 'Cấu hình form không hợp lệ';
  end if;
  v_tieu := coalesce(nullif(trim(p ->> 'tieu_de'), ''), 'Form');
  v_nut := coalesce(nullif(trim(p ->> 'nut'), ''), v_tieu);
  if length(v_tieu) > 200 then raise exception 'Tên form tối đa 200 ký tự'; end if;
  if length(v_nut) > 60 then raise exception 'Tên nút form tối đa 60 ký tự'; end if;
  for f in select * from jsonb_array_elements(p -> 'truong') loop
    if jsonb_typeof(f) <> 'object' then raise exception 'Trường form không hợp lệ'; end if;
    v_kieu := f ->> 'kieu';
    v_nhan := trim(f ->> 'nhan');
    if coalesce(jsonb_typeof(f -> 'nhan'), '') <> 'string' or length(v_nhan) not between 1 and 300 then
      raise exception 'Nhập nhãn cho mọi trường form (tối đa 300 ký tự)';
    end if;
    if coalesce(f ->> 'id', '') !~ '^[a-z0-9_]{1,40}$' then raise exception 'Mã trường "%" chỉ gồm a-z, 0-9, _ (tối đa 40 ký tự)', v_nhan; end if;
    if f ->> 'id' = any (v_ids) then raise exception 'Mã trường form "%" bị trùng', f ->> 'id'; end if;
    if coalesce(v_kieu, '') not in ('chu', 'doan', 'so', 'ngay', 'mot_lua_chon', 'nhieu_lua_chon', 'tep') then
      raise exception 'Kiểu của trường "%" không hợp lệ', v_nhan;
    end if;
    if coalesce(jsonb_typeof(f -> 'bat_buoc'), 'null') not in ('boolean', 'null')
       or coalesce(jsonb_typeof(f -> 'goi_y'), 'null') not in ('string', 'null') or coalesce(length(f ->> 'goi_y'), 0) > 500
       or coalesce(jsonb_typeof(f -> 'nhom'), 'null') not in ('string', 'null') or coalesce(length(f ->> 'nhom'), 0) > 100 then
      raise exception 'Trường "%" không hợp lệ (gợi ý tối đa 500 ký tự, nhóm tối đa 100 ký tự)', v_nhan;
    end if;
    v_lc := null;
    if v_kieu in ('mot_lua_chon', 'nhieu_lua_chon') then
      if coalesce(jsonb_typeof(f -> 'lua_chon'), '') <> 'array' or jsonb_array_length(f -> 'lua_chon') not between 1 and 50 then
        raise exception 'Trường "%" cần 1–50 lựa chọn', v_nhan;
      end if;
      v_oids := '{}'; v_lc := '[]';
      for o in select * from jsonb_array_elements(f -> 'lua_chon') loop
        if jsonb_typeof(o) <> 'object' or coalesce(o ->> 'id', '') !~ '^[A-Za-z0-9_]{1,40}$' or o ->> 'id' = any (v_oids)
           or coalesce(jsonb_typeof(o -> 'nhan'), '') <> 'string' or length(trim(o ->> 'nhan')) not between 1 and 200
           or coalesce(jsonb_typeof(o -> 'khac'), 'null') not in ('boolean', 'null') then
          raise exception 'Lựa chọn của trường "%" không hợp lệ (mã chữ không dấu, số, _ không trùng; nhãn 1–200 ký tự)', v_nhan;
        end if;
        v_oids := v_oids || (o ->> 'id');
        v_lc := v_lc || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('id', o ->> 'id', 'nhan', trim(o ->> 'nhan'),
          'khac', case when (o ->> 'khac')::boolean then true end)));
      end loop;
    end if;
    v_ids := v_ids || (f ->> 'id');
    v_ds := v_ds || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('id', f ->> 'id', 'nhom', nullif(trim(f ->> 'nhom'), ''), 'kieu', v_kieu,
      'nhan', v_nhan, 'bat_buoc', coalesce((f ->> 'bat_buoc')::boolean, false), 'goi_y', nullif(trim(f ->> 'goi_y'), ''), 'lua_chon', v_lc)));
  end loop;
  return jsonb_build_object('tieu_de', v_tieu, 'nut', v_nut, 'truong', v_ds);
end $$;
revoke all on function public.kiem_form(jsonb) from public, anon, authenticated;

-- ── Kiểm câu trả lời theo cấu hình (nội bộ): đúng kiểu từng trường, bỏ khoá lạ, trường tệp chỉ giữ id tệp còn ở thẻ ──
create function public.kiem_form_du_lieu(p_form jsonb, p jsonb, p_ban_ghi uuid) returns jsonb
language plpgsql stable set search_path = '' as $$
declare f jsonb; v jsonb; kq jsonb := '{}';
begin
  if p is null or jsonb_typeof(p) = 'null' then return '{}'; end if;
  if jsonb_typeof(p) <> 'object' then raise exception 'Câu trả lời form không hợp lệ'; end if;
  if p_form is null then raise exception 'Việc này không có form'; end if;
  if octet_length(p::text) > 100000 then raise exception 'Câu trả lời form quá dài'; end if;
  for f in select * from jsonb_array_elements(p_form -> 'truong') loop
    v := p -> (f ->> 'id');
    continue when v is null or jsonb_typeof(v) = 'null';
    if not (case f ->> 'kieu'
        when 'so' then jsonb_typeof(v) = 'number'
        when 'ngay' then jsonb_typeof(v) = 'string' and (v #>> '{}') ~ '^\d{4}-\d{2}-\d{2}$'
        when 'tep' then jsonb_typeof(v) = 'array' and jsonb_array_length(v) <= 50
        when 'mot_lua_chon' then jsonb_typeof(v) = 'object' and coalesce(jsonb_typeof(v -> 'chon'), 'null') in ('string', 'null')
          and coalesce(jsonb_typeof(v -> 'khac'), 'null') in ('string', 'null')
        when 'nhieu_lua_chon' then jsonb_typeof(v) = 'object' and coalesce(jsonb_typeof(v -> 'chon'), 'null') in ('array', 'null')
          and coalesce(jsonb_typeof(v -> 'khac'), 'null') in ('string', 'null')
        else jsonb_typeof(v) = 'string' end) then
      raise exception 'Câu trả lời "%" không hợp lệ', f ->> 'nhan';
    end if;
    if f ->> 'kieu' = 'tep' then
      v := (select coalesce(jsonb_agg(to_jsonb(t.id) order by x.i), '[]') from jsonb_array_elements_text(v) with ordinality x(s, i)
            join public.ban_ghi_tep t on t.id::text = x.s and t.ban_ghi_id = p_ban_ghi);
    end if;
    kq := kq || jsonb_build_object(f ->> 'id', v);
  end loop;
  return kq;
end $$;
revoke all on function public.kiem_form_du_lieu(jsonb, jsonb, uuid) from public, anon, authenticated;

-- ── Lưu mẫu việc (241): form ──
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
  v_lt text[]; v_form jsonb;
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
  v_lt := public.chuan_loai_tep(d -> 'loai_tep');   -- 241
  v_form := public.kiem_form(d -> 'form');          -- 242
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
      han_gio, nguoi_cung_lam, can_minh_chung, uu_tien, loai_tep, form)
    values (p_module, v_hst, v_ma, v_ten, nullif(trim(d ->> 'mo_ta'), ''), (d ->> 'han_ngay')::int, v_nguoi, v_cl,
      (select coalesce(max(thu_tu), 0) + 1 from public.module_viec_mau where bo_id = v_bo and ma_chuan = v_ma), v_chan, v_bo,
      v_gio, v_cung, v_mc, v_uu, v_lt, v_form)
    returning id into v_id;
  else
    -- không gửi khoá form → giữ form đang có
    update public.module_viec_mau set ma_chuan = v_ma, tieu_de = v_ten, mo_ta = nullif(trim(d ->> 'mo_ta'), ''),
      han_ngay = (d ->> 'han_ngay')::int, nguoi_lam_id = v_nguoi, checklist = v_cl, chan_chuyen = v_chan, bo_id = v_bo,
      han_gio = v_gio, nguoi_cung_lam = v_cung, can_minh_chung = v_mc, uu_tien = v_uu, loai_tep = v_lt,
      form = case when d ? 'form' then v_form else form end
    where id = p_id;
  end if;
  return v_id;
end $function$;

-- ── Sinh việc từ mẫu (241): chép form ──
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
                                     han_gio, uu_tien, can_minh_chung, cho_luot, loai_tep, form)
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
      m.han_gio, m.uu_tien, m.can_minh_chung, x.tuan_tu and m.ma_chuan = v_ma, m.loai_tep, m.form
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

-- ── Lưu việc của thẻ (241): form_du_lieu, chặn xong khi thiếu trường bắt buộc; mục checklist có uu_tien + tep ──
CREATE OR REPLACE FUNCTION public.luu_viec_ban_ghi(p_ban_ghi uuid, p_id uuid, p_du_lieu jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v public.ban_ghi_viec; b public.ban_ghi; d jsonb := coalesce(p_du_lieu, '{}'); m jsonb; v_toi uuid := public.toi();
  v_xong_cu boolean; v_cung uuid[]; v_thieu text;
begin
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  if p_id is not null then
    select * into v from public.ban_ghi_viec where id = p_id;
    if not found then raise exception 'Không có việc này'; end if;
  else
    v.ban_ghi_id := p_ban_ghi; v.checklist := '[]'; v.tao_boi := v_toi; v.chan_chuyen := false; v.uu_tien := 'thuong';
    v.can_minh_chung := false; v.cho_luot := false; v.loai_tep := '{}'; v.form_du_lieu := '{}';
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
  if d ? 'loai_tep' then v.loai_tep := public.chuan_loai_tep(d -> 'loai_tep'); end if;   -- 241
  if d ? 'form_du_lieu' then v.form_du_lieu := public.kiem_form_du_lieu(v.form, d -> 'form_du_lieu', b.id); end if;   -- 242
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
         or coalesce(jsonb_typeof(m -> 'ghi_chu'), 'null') not in ('string', 'null') or coalesce(length(m ->> 'ghi_chu'), 0) > 500
         or coalesce(m ->> 'uu_tien', 'thuong') not in ('thap', 'thuong', 'cao')   -- 242
         or (case when jsonb_typeof(m -> 'tep') = 'array' then jsonb_array_length(m -> 'tep') > 20 else coalesce(jsonb_typeof(m -> 'tep'), 'null') <> 'null' end) then
        raise exception 'Mục checklist không hợp lệ';
      end if;
      if m ->> 'nguoi_id' is not null and not exists (select 1 from public.nhan_vien
          where id = (m ->> 'nguoi_id')::uuid and he_sinh_thai_id = b.he_sinh_thai_id) then
        raise exception 'Người làm mục checklist không thuộc hệ sinh thái này';
      end if;
    end loop;
    -- 242: uu_tien 'thuong' là mặc định (không lưu); tep chỉ giữ id tệp còn ở thẻ này
    v.checklist := (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('ten', trim(x ->> 'ten'), 'xong', (x ->> 'xong')::boolean,
        'nguoi_id', x ->> 'nguoi_id', 'ghi_chu', nullif(trim(x ->> 'ghi_chu'), ''), 'uu_tien', nullif(x ->> 'uu_tien', 'thuong'),
        'tep', (select jsonb_agg(to_jsonb(tp.id) order by y.i)
                from jsonb_array_elements_text(case when jsonb_typeof(x -> 'tep') = 'array' then x -> 'tep' else '[]' end) with ordinality y(s, i)
                join public.ban_ghi_tep tp on tp.id::text = y.s and tp.ban_ghi_id = b.id))) order by i), '[]')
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
  -- 242: vừa tích xong việc có form mà còn trường bắt buộc trống (null, chuỗi rỗng, mảng rỗng, lựa chọn chưa chọn) → không cho
  if v.form is not null and v.xong_luc is not null and not v_xong_cu then
    select string_agg('"' || (f ->> 'nhan') || '"', ', ' order by i) into v_thieu
    from jsonb_array_elements(v.form -> 'truong') with ordinality t(f, i)
    cross join lateral (select v.form_du_lieu -> (f ->> 'id') g) x
    where (f ->> 'bat_buoc')::boolean
      and (g is null or jsonb_typeof(g) = 'null'
        or (jsonb_typeof(g) = 'string' and trim(g #>> '{}') = '')
        or (jsonb_typeof(g) = 'array' and jsonb_array_length(g) = 0)
        or (jsonb_typeof(g) = 'object' and coalesce(trim(g ->> 'khac'), '') = ''
            and coalesce(nullif(g -> 'chon', 'null'::jsonb), '""'::jsonb) in ('""'::jsonb, '[]'::jsonb)));
    if v_thieu is not null then
      raise exception 'Việc "%" chưa điền đủ "%": còn trống %', v.tieu_de, v.form ->> 'tieu_de', v_thieu;
    end if;
  end if;
  -- minh chứng: vừa tích xong việc cần minh chứng mà chưa có tệp gắn việc lẫn ghi chú kết quả → không cho
  if v.can_minh_chung and v.xong_luc is not null and not v_xong_cu and v.ket_qua is null
     and not exists (select 1 from public.ban_ghi_tep t where t.viec_id = v.id) then
    raise exception 'Việc "%" cần minh chứng: tải tệp hoặc ghi kết quả rồi mới đánh dấu xong', v.tieu_de;
  end if;
  -- 241: việc bắt loại tệp minh chứng — vừa tích xong mà chưa có tệp gắn việc đúng một trong các loại (theo đuôi tên tệp) → không cho
  if cardinality(v.loai_tep) > 0 and v.xong_luc is not null and not v_xong_cu
     and not exists (select 1 from public.ban_ghi_tep t where t.viec_id = v.id and public.tep_dung_loai(t.ten, v.loai_tep)) then
    raise exception 'Việc "%" cần tệp minh chứng loại: % — tải tệp đúng loại rồi mới đánh dấu xong', v.tieu_de,
      (select string_agg(case l when 'anh' then 'Ảnh' when 'pdf' then 'PDF' when 'excel' then 'Excel' when 'ban_ve' then 'Bản vẽ' else 'Video' end, ', ')
       from unnest(v.loai_tep) l);
  end if;

  if p_id is null then
    insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han, xong_luc, checklist, tao_boi, mo_ta, chan_chuyen, ma_chuan, uu_tien, xong_boi,
      han_gio, giam_sat_id, can_minh_chung, ket_qua, danh_gia, loai_tep)
    values (v.ban_ghi_id, v.tieu_de, v.nguoi_lam_id, v.han, v.xong_luc, v.checklist, v.tao_boi, v.mo_ta, v.chan_chuyen, v.ma_chuan, v.uu_tien, v.xong_boi,
      v.han_gio, v.giam_sat_id, v.can_minh_chung, v.ket_qua, v.danh_gia, v.loai_tep) returning id into v.id;
    if (select count(*) from public.ban_ghi_viec where ban_ghi_id = v.ban_ghi_id) > 200 then raise exception 'Mỗi thẻ tối đa 200 việc'; end if;
  else
    update public.ban_ghi_viec set tieu_de = v.tieu_de, nguoi_lam_id = v.nguoi_lam_id, han = v.han, xong_luc = v.xong_luc, checklist = v.checklist,
      mo_ta = v.mo_ta, chan_chuyen = v.chan_chuyen, ma_chuan = v.ma_chuan, uu_tien = v.uu_tien, xong_boi = v.xong_boi,
      han_gio = v.han_gio, giam_sat_id = v.giam_sat_id, can_minh_chung = v.can_minh_chung, ket_qua = v.ket_qua, danh_gia = v.danh_gia, cho_luot = v.cho_luot,
      loai_tep = v.loai_tep, form_du_lieu = v.form_du_lieu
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

-- ── Danh sách việc của thẻ (241): trả form, form_du_lieu ──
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
      'ket_qua', v.ket_qua, 'danh_gia', v.danh_gia, 'thu_tu', v.thu_tu, 'cho_luot', v.cho_luot, 'loai_tep', v.loai_tep,
      'form', v.form, 'form_du_lieu', v.form_du_lieu,
      'so_tep', (select count(*) from public.ban_ghi_tep t where t.viec_id = v.id),
      'nguoi_cung', (select coalesce(jsonb_agg(jsonb_build_object('id', n.nhan_vien_id, 'ho_ten', x.ho_ten) order by x.ho_ten), '[]')
                     from public.ban_ghi_viec_nguoi n join public.nhan_vien x on x.id = n.nhan_vien_id where n.viec_id = v.id))
      order by v.thu_tu nulls last, v.xong_luc is not null, v.cho_giai_doan, v.han nulls last, v.han_gio nulls last, v.tao_luc), '[]')
    from public.ban_ghi_viec v left join public.nhan_vien nv on nv.id = v.nguoi_lam_id
      left join public.nhan_vien nx on nx.id = v.xong_boi left join public.nhan_vien gs on gs.id = v.giam_sat_id
    where v.ban_ghi_id = p_ban_ghi);
end $function$;

-- ── Việc đang chặn chuyển giai đoạn (241): trả form, form_du_lieu (mở form ngay trong hộp việc chặn) ──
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
  return (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'tieu_de', v.tieu_de, 'can_minh_chung', v.can_minh_chung, 'loai_tep', v.loai_tep,
      'co_minh_chung', v.ket_qua is not null or exists (select 1 from public.ban_ghi_tep t where t.viec_id = v.id),
      'form', v.form, 'form_du_lieu', v.form_du_lieu) order by v.tao_luc), '[]')
    from public.ban_ghi_viec v
    where v.ban_ghi_id = p_ban_ghi and v.chan_chuyen and v.xong_luc is null and coalesce(v.ma_chuan, cu.ma_chuan) = cu.ma_chuan);
end $function$;

-- ── Việc của tôi (240): trả form, form_du_lieu ──
CREATE OR REPLACE FUNCTION public.viec_cua_toi(p_cong_ty uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object(
      'id', x.id, 'tieu_de', x.tieu_de, 'han', x.han, 'han_gio', to_char(x.han_gio, 'HH24:MI'), 'mo_ta', x.mo_ta, 'checklist', x.checklist,
      'ban_ghi_id', x.ban_ghi_id, 'so', x.so, 'the', x.the, 'module_ma', x.module_ma, 'module', x.module, 'buoc', x.buoc, 'cung_lam', x.cung_lam,
      'form', x.form, 'form_du_lieu', x.form_du_lieu)
      order by x.han nulls last, x.han_gio nulls last, x.tao_luc), '[]')
    from (
      select v.id, v.tieu_de, v.han, v.han_gio, v.mo_ta, v.checklist, v.tao_luc, b.id as ban_ghi_id, b.so, b.tieu_de as the,
             m.ma as module_ma, m.ten as module, mb.ten as buoc, v.nguoi_lam_id is distinct from public.toi() as cung_lam,
             v.form, v.form_du_lieu
      from public.ban_ghi_viec v
      join public.ban_ghi b on b.id = v.ban_ghi_id
      join public.module m on m.id = b.module_id
      left join public.module_buoc mb on mb.id = b.buoc_id
      where (v.nguoi_lam_id = public.toi()
             or exists (select 1 from public.ban_ghi_viec_nguoi n where n.viec_id = v.id and n.nhan_vien_id = public.toi()))
        and v.xong_luc is null and not v.cho_giai_doan and not v.cho_luot and b.ket_thuc_luc is null and b.cong_ty_id = p_cong_ty
        and public.co_quyen_ban_ghi(b.id, 'xem')
      order by v.han nulls last, v.han_gio nulls last, v.tao_luc
      limit 500) x);
end $function$;

-- ── Xoá tệp (060): gỡ id tệp khỏi mục checklist và câu trả lời form của các việc trong thẻ ──
CREATE OR REPLACE FUNCTION public.xoa_tep_ban_ghi(p_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.ban_ghi_tep;
begin
  select * into t from public.ban_ghi_tep where id = p_id;
  if not found or not public.co_quyen_ban_ghi(t.ban_ghi_id, 'sua') then raise exception 'Không có quyền xoá tệp này' using errcode = '42501'; end if;
  delete from public.ban_ghi_tep where id = p_id;
  update public.ban_ghi_viec v set
    checklist = (select coalesce(jsonb_agg(case when x ? 'tep' then jsonb_strip_nulls(x || jsonb_build_object('tep', nullif((x -> 'tep') - p_id::text, '[]'::jsonb)))
                   else x end order by i), '[]') from jsonb_array_elements(v.checklist) with ordinality c(x, i)),
    form_du_lieu = (select coalesce(jsonb_object_agg(k, case when jsonb_typeof(g) = 'array' then g - p_id::text else g end), '{}')
                    from jsonb_each(v.form_du_lieu) e(k, g))
  where v.ban_ghi_id = t.ban_ghi_id and (v.checklist::text like '%' || p_id || '%' or v.form_du_lieu::text like '%' || p_id || '%');
  return t.duong;
end $function$;

insert into public.schema_migrations (ten) values ('242_form_viec');

commit;
