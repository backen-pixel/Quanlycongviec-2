-- 245: PHÂN CÔNG PHÁT SINH (QLCV1 tab "Phát sinh" của deal: LeadMemberAssignmentsPanel) — mỗi phân công LÀ một việc của thẻ (ban_ghi_viec),
--   dùng lại người làm / cùng làm / giám sát / hạn giờ / tệp theo việc / minh chứng / Việc của tôi / thông báo / nhắc hạn sẵn có.
--   Thân luu_viec_ban_ghi / ds_viec_ban_ghi / viec_cua_toi / viec_chan / luu_module_phat_sinh_loai dựng lại từ bản đang chạy trên DB dev (sau 244).
--   1. ban_ghi_viec: ps_nguon ('khach' | 'loi_nv'; null = việc thường), ps_khoi (khối phân công: crm | san_xuat | lap_dat — bắt buộc khi có nguồn),
--      ps_khoi_loi (khối gây lỗi, cùng tập — có khi và chỉ khi nguồn 'loi_nv'), ps_loai_id (loại phát sinh của module, không bắt buộc),
--      phong_ban_id (bộ phận, thuộc công ty thẻ, không bắt buộc), bat_dau_luc (trạng thái: xong_luc → Xong; bat_dau_luc → Đang làm; còn lại Chờ).
--   2. module_phat_sinh_loai.han_ngay (0–365, null = không gợi ý): số ngày hạn mặc định khi chọn loại cho phân công.
--   3. luu_viec_ban_ghi nhận ps_nguon / ps_khoi / ps_khoi_loi / ps_loai_id (cùng module, đang dùng khi chọn mới) / phong_ban_id / bat_dau (boolean).
--      Quyền: giữ "sửa thẻ" như cũ; MỞ RỘNG: người làm / người cùng làm của việc được gửi riêng bat_dau / xong / ket_qua (đổi trạng thái việc
--      mình) dù không có quyền sửa thẻ (thẻ chưa xoá). Tạo việc qua POST /ban-ghi/:id/viec (cùng hàm) nhận các khoá này.
--   4. ds_viec_ban_ghi / viec_cua_toi / viec_chan trả thêm ps_nguon, ps_khoi, ps_khoi_loi, ps_loai_id, ps_loai (tên), phong_ban_id,
--      phong_ban (tên), bat_dau_luc.
--   Hoàn tác: 245_phan_cong_phat_sinh_rollback.sql.
begin;

-- ── Cột ──
alter table public.ban_ghi_viec
  add column ps_nguon text constraint ban_ghi_viec_ps_nguon_check check (ps_nguon in ('khach', 'loi_nv')),
  add column ps_khoi text constraint ban_ghi_viec_ps_khoi_check check (ps_khoi in ('crm', 'san_xuat', 'lap_dat')),
  add column ps_khoi_loi text constraint ban_ghi_viec_ps_khoi_loi_check check (ps_khoi_loi in ('crm', 'san_xuat', 'lap_dat')),
  add column ps_loai_id uuid references public.module_phat_sinh_loai(id) on delete set null,
  add column phong_ban_id uuid references public.phong_ban(id) on delete set null,
  add column bat_dau_luc timestamptz,
  -- có nguồn ⇔ có khối; có khối gây lỗi ⇔ nguồn lỗi NV; loại chỉ cho phân công phát sinh
  add constraint ban_ghi_viec_ps_check check (
    (ps_nguon is null) = (ps_khoi is null)
    and (ps_khoi_loi is not null) = (ps_nguon is not distinct from 'loi_nv')
    and (ps_loai_id is null or ps_nguon is not null));

alter table public.module_phat_sinh_loai
  add column han_ngay int constraint module_phat_sinh_loai_han_ngay_check check (han_ngay between 0 and 365);

-- ── Hàm (CREATE OR REPLACE giữ nguyên quyền EXECUTE: authenticated, không anon) ──
CREATE OR REPLACE FUNCTION public.luu_viec_ban_ghi(p_ban_ghi uuid, p_id uuid, p_du_lieu jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v public.ban_ghi_viec; b public.ban_ghi; d jsonb := coalesce(p_du_lieu, '{}'); m jsonb; v_toi uuid := public.toi();
  v_xong_cu boolean; v_cung uuid[]; v_thieu text; v_loai_cu uuid; v_pb_cu uuid;
begin
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  if p_id is not null then
    select * into v from public.ban_ghi_viec where id = p_id;
    if not found then raise exception 'Không có việc này'; end if;
  else
    v.ban_ghi_id := p_ban_ghi; v.checklist := '[]'; v.tao_boi := v_toi; v.chan_chuyen := false; v.uu_tien := 'thuong';
    v.can_minh_chung := false; v.cho_luot := false; v.loai_tep := '{}'; v.form_du_lieu := '{}';
  end if;
  v_xong_cu := v.xong_luc is not null; v_loai_cu := v.ps_loai_id; v_pb_cu := v.phong_ban_id;
  select * into b from public.ban_ghi where id = v.ban_ghi_id;
  -- 245: không có quyền sửa thẻ vẫn đổi trạng thái (bắt đầu / xong / ghi kết quả) được việc mình làm / cùng làm của thẻ chưa xoá
  if not found or not (public.co_quyen_ban_ghi(b.id, 'sua')
      or (p_id is not null and v_toi is not null and b.da_xoa_luc is null and d - 'bat_dau' - 'xong' - 'ket_qua' = '{}'::jsonb
          and (v.nguoi_lam_id is not distinct from v_toi or exists (select 1 from public.ban_ghi_viec_nguoi n where n.viec_id = v.id and n.nhan_vien_id = v_toi)))) then
    raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501';
  end if;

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
  -- 245: phân công phát sinh — nguồn (khách / lỗi nhân viên), khối phân công, khối gây lỗi, loại phát sinh, bộ phận, bắt đầu làm
  if d ? 'ps_nguon' then v.ps_nguon := d ->> 'ps_nguon'; end if;
  if d ? 'ps_khoi' then v.ps_khoi := d ->> 'ps_khoi'; end if;
  if d ? 'ps_khoi_loi' then v.ps_khoi_loi := d ->> 'ps_khoi_loi'; end if;
  if d ? 'ps_loai_id' then v.ps_loai_id := (d ->> 'ps_loai_id')::uuid; end if;
  if v.ps_nguon is null then v.ps_khoi := null; v.ps_khoi_loi := null; v.ps_loai_id := null;   -- bỏ nguồn = về việc thường
  else
    if v.ps_nguon not in ('khach', 'loi_nv') then raise exception 'Nguồn phát sinh không hợp lệ'; end if;
    if v.ps_khoi is null then raise exception 'Chọn khối phân công'; end if;
    if v.ps_khoi not in ('crm', 'san_xuat', 'lap_dat') then raise exception 'Khối phân công không hợp lệ'; end if;
    if v.ps_nguon = 'khach' then v.ps_khoi_loi := null;
    elsif v.ps_khoi_loi is null then raise exception 'Chọn khối gây lỗi';
    elsif v.ps_khoi_loi not in ('crm', 'san_xuat', 'lap_dat') then raise exception 'Khối gây lỗi không hợp lệ';
    end if;
  end if;
  -- loại đã chọn trước rồi bị tắt vẫn giữ được; chọn mới thì phải cùng module, đang dùng
  if v.ps_loai_id is distinct from v_loai_cu and v.ps_loai_id is not null and not exists (select 1 from public.module_phat_sinh_loai l
      where l.id = v.ps_loai_id and l.module_id = b.module_id and l.dang_dung) then
    raise exception 'Loại phát sinh không thuộc module này hoặc đã ngừng dùng';
  end if;
  if d ? 'phong_ban_id' then v.phong_ban_id := (d ->> 'phong_ban_id')::uuid; end if;
  if v.phong_ban_id is distinct from v_pb_cu and v.phong_ban_id is not null and not exists (select 1 from public.phong_ban pb
      where pb.id = v.phong_ban_id and pb.cong_ty_id = b.cong_ty_id) then
    raise exception 'Bộ phận không thuộc công ty của thẻ';
  end if;
  if d ? 'bat_dau' then
    v.bat_dau_luc := case when coalesce((d ->> 'bat_dau')::boolean, false) then coalesce(v.bat_dau_luc, now()) end;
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
      han_gio, giam_sat_id, can_minh_chung, ket_qua, danh_gia, loai_tep, ps_nguon, ps_khoi, ps_khoi_loi, ps_loai_id, phong_ban_id, bat_dau_luc)
    values (v.ban_ghi_id, v.tieu_de, v.nguoi_lam_id, v.han, v.xong_luc, v.checklist, v.tao_boi, v.mo_ta, v.chan_chuyen, v.ma_chuan, v.uu_tien, v.xong_boi,
      v.han_gio, v.giam_sat_id, v.can_minh_chung, v.ket_qua, v.danh_gia, v.loai_tep, v.ps_nguon, v.ps_khoi, v.ps_khoi_loi, v.ps_loai_id, v.phong_ban_id,
      v.bat_dau_luc) returning id into v.id;
    if (select count(*) from public.ban_ghi_viec where ban_ghi_id = v.ban_ghi_id) > 200 then raise exception 'Mỗi thẻ tối đa 200 việc'; end if;
  else
    update public.ban_ghi_viec set tieu_de = v.tieu_de, nguoi_lam_id = v.nguoi_lam_id, han = v.han, xong_luc = v.xong_luc, checklist = v.checklist,
      mo_ta = v.mo_ta, chan_chuyen = v.chan_chuyen, ma_chuan = v.ma_chuan, uu_tien = v.uu_tien, xong_boi = v.xong_boi,
      han_gio = v.han_gio, giam_sat_id = v.giam_sat_id, can_minh_chung = v.can_minh_chung, ket_qua = v.ket_qua, danh_gia = v.danh_gia, cho_luot = v.cho_luot,
      loai_tep = v.loai_tep, form_du_lieu = v.form_du_lieu, ps_nguon = v.ps_nguon, ps_khoi = v.ps_khoi, ps_khoi_loi = v.ps_khoi_loi,
      ps_loai_id = v.ps_loai_id, phong_ban_id = v.phong_ban_id, bat_dau_luc = v.bat_dau_luc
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
      'ps_nguon', v.ps_nguon, 'ps_khoi', v.ps_khoi, 'ps_khoi_loi', v.ps_khoi_loi, 'ps_loai_id', v.ps_loai_id,
      'ps_loai', (select l.ten from public.module_phat_sinh_loai l where l.id = v.ps_loai_id),
      'phong_ban_id', v.phong_ban_id, 'phong_ban', (select pb.ten from public.phong_ban pb where pb.id = v.phong_ban_id), 'bat_dau_luc', v.bat_dau_luc,   -- 245
      'so_tep', (select count(*) from public.ban_ghi_tep t where t.viec_id = v.id),
      'nguoi_cung', (select coalesce(jsonb_agg(jsonb_build_object('id', n.nhan_vien_id, 'ho_ten', x.ho_ten) order by x.ho_ten), '[]')
                     from public.ban_ghi_viec_nguoi n join public.nhan_vien x on x.id = n.nhan_vien_id where n.viec_id = v.id))
      order by v.thu_tu nulls last, v.xong_luc is not null, v.cho_giai_doan, v.han nulls last, v.han_gio nulls last, v.tao_luc), '[]')
    from public.ban_ghi_viec v left join public.nhan_vien nv on nv.id = v.nguoi_lam_id
      left join public.nhan_vien nx on nx.id = v.xong_boi left join public.nhan_vien gs on gs.id = v.giam_sat_id
    where v.ban_ghi_id = p_ban_ghi);
end $function$;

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
      'form', x.form, 'form_du_lieu', x.form_du_lieu,
      'ps_nguon', x.ps_nguon, 'ps_khoi', x.ps_khoi, 'ps_khoi_loi', x.ps_khoi_loi, 'ps_loai_id', x.ps_loai_id,
      'ps_loai', (select l.ten from public.module_phat_sinh_loai l where l.id = x.ps_loai_id),
      'phong_ban_id', x.phong_ban_id, 'phong_ban', (select pb.ten from public.phong_ban pb where pb.id = x.phong_ban_id), 'bat_dau_luc', x.bat_dau_luc)   -- 245
      order by x.han nulls last, x.han_gio nulls last, x.tao_luc), '[]')
    from (
      select v.id, v.tieu_de, v.han, v.han_gio, v.mo_ta, v.checklist, v.tao_luc, b.id as ban_ghi_id, b.so, b.tieu_de as the,
             m.ma as module_ma, m.ten as module, mb.ten as buoc, v.nguoi_lam_id is distinct from public.toi() as cung_lam,
             v.form, v.form_du_lieu, v.ps_nguon, v.ps_khoi, v.ps_khoi_loi, v.ps_loai_id, v.phong_ban_id, v.bat_dau_luc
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
      'form', v.form, 'form_du_lieu', v.form_du_lieu,
      'ps_nguon', v.ps_nguon, 'ps_khoi', v.ps_khoi, 'ps_khoi_loi', v.ps_khoi_loi, 'ps_loai_id', v.ps_loai_id,
      'ps_loai', (select l.ten from public.module_phat_sinh_loai l where l.id = v.ps_loai_id),
      'phong_ban_id', v.phong_ban_id, 'phong_ban', (select pb.ten from public.phong_ban pb where pb.id = v.phong_ban_id), 'bat_dau_luc', v.bat_dau_luc) order by v.tao_luc), '[]')   -- 245
    from public.ban_ghi_viec v
    where v.ban_ghi_id = p_ban_ghi and v.chan_chuyen and v.xong_luc is null and coalesce(v.ma_chuan, cu.ma_chuan) = cu.ma_chuan);
end $function$;

CREATE OR REPLACE FUNCTION public.luu_module_phat_sinh_loai(p_module uuid, p_ds jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_hst uuid; v jsonb; v_i int := 0; v_giu uuid[] := '{}'; v_id uuid;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) > 50 then raise exception 'Tối đa 50 loại phát sinh'; end if;
  for v in select * from jsonb_array_elements(p_ds) where nullif(value ->> 'id', '') is not null loop
    v_giu := v_giu || (v ->> 'id')::uuid;
  end loop;
  delete from public.module_phat_sinh_loai where module_id = p_module and id <> all (v_giu);
  for v in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1; v_id := null;
    if (v ->> 'han_ngay')::int not between 0 and 365 then raise exception 'Loại %: hạn mặc định 0–365 ngày', v_i; end if;   -- 245
    begin
      if nullif(v ->> 'id', '') is not null then
        update public.module_phat_sinh_loai set ten = trim(v ->> 'ten'), co_phi = coalesce((v ->> 'co_phi')::boolean, true),
          dang_dung = coalesce((v ->> 'dang_dung')::boolean, true), thu_tu = v_i, han_ngay = (v ->> 'han_ngay')::int
        where id = (v ->> 'id')::uuid and module_id = p_module returning id into v_id;
        if v_id is null then raise exception 'Loại % không thuộc module này', v_i; end if;
      else
        insert into public.module_phat_sinh_loai (module_id, he_sinh_thai_id, ten, co_phi, dang_dung, thu_tu, han_ngay)
        values (p_module, v_hst, trim(v ->> 'ten'), coalesce((v ->> 'co_phi')::boolean, true), coalesce((v ->> 'dang_dung')::boolean, true), v_i,
                (v ->> 'han_ngay')::int);
      end if;
    exception
      when unique_violation then raise exception 'Tên loại phát sinh bị trùng: %', trim(v ->> 'ten');
      when check_violation or not_null_violation then raise exception 'Loại %: cần tên (1–60 ký tự)', v_i;
    end;
  end loop;
end $function$;

insert into public.schema_migrations (ten) values ('245_phan_cong_phat_sinh');
commit;
