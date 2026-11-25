-- 180: VIỆC CHẶN GIAI ĐOẠN + GHI CHÚ VIỆC (docs/16 nhánh I; QLCV1: task "bắt buộc" chặn kéo thẻ)
--   1. module_viec_mau.chan_chuyen, ban_ghi_viec.chan_chuyen: việc phải xong thì thẻ mới rời giai đoạn của việc để TIẾN lên
--      (cột có thu_tu lớn hơn trong cùng pipeline) hoặc sang cột 'thang'. Sang cột 'huy' và lùi cột không bị chặn.
--      ban_ghi_viec.ma_chuan: giai đoạn (mã chuẩn 110) việc gắn vào — việc mẫu lấy mã của mẫu, việc tay lấy giai đoạn thẻ đang đứng
--      lúc tạo. Việc cũ không có mã (NULL) thì coi như thuộc giai đoạn hiện tại.
--   2. luu_viec_mau / sinh_viec_tu_mau (140): mang cờ chan_chuyen từ mẫu sang việc.
--   3. luu_viec_ban_ghi (061): nhận mo_ta (ghi chú việc, cột có từ 140) và chan_chuyen. ds_viec_ban_ghi trả chan_chuyen.
--   4. chuyen_buoc (110): kiểm việc chặn; lỗi liệt kê tên việc. Kéo thả, thanh giai đoạn, hàng loạt (thao_tac_hang_loat bắt lỗi
--      từng thẻ) đều đi qua đây. Thân hàm dựng từ bản đang chạy trên DB dev.
--   Hoàn tác: 180_viec_chan_giai_doan_rollback.sql.
begin;

alter table public.module_viec_mau add column chan_chuyen boolean not null default false;
alter table public.ban_ghi_viec add column chan_chuyen boolean not null default false,
  add column ma_chuan text;
update public.ban_ghi_viec v set ma_chuan = m.ma_chuan from public.module_viec_mau m where m.id = v.mau_id;

-- ═════════════ 2. Mẫu mang cờ ═════════════
create or replace function public.luu_viec_mau(p_module uuid, p_id uuid, p_du_lieu jsonb)
 returns uuid language plpgsql security definer set search_path to ''
as $function$
declare v_hst uuid; d jsonb := coalesce(p_du_lieu, '{}'); v_ma text := d ->> 'ma_chuan'; v_ten text := trim(d ->> 'tieu_de');
  v_nguoi uuid := (d ->> 'nguoi_lam_id')::uuid; v_cl jsonb := coalesce(d -> 'checklist', '[]'); v_id uuid := p_id;
  v_chan boolean := coalesce((d ->> 'chan_chuyen')::boolean, false);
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
  if coalesce(v_ten, '') = '' then raise exception 'Nhập tên việc'; end if;
  if v_nguoi is not null and not exists (select 1 from public.nhan_vien where id = v_nguoi and he_sinh_thai_id = v_hst) then
    raise exception 'Người làm không thuộc hệ sinh thái này';
  end if;
  if jsonb_typeof(v_cl) <> 'array' or jsonb_array_length(v_cl) > 50 then raise exception 'Checklist tối đa 50 mục'; end if;
  if exists (select 1 from jsonb_array_elements(v_cl) x where jsonb_typeof(x) <> 'string' or length(trim(x #>> '{}')) not between 1 and 300) then
    raise exception 'Mục checklist không hợp lệ';
  end if;
  v_cl := (select coalesce(jsonb_agg(to_jsonb(trim(x)) order by i), '[]') from jsonb_array_elements_text(v_cl) with ordinality t(x, i));
  if p_id is null then
    if (select count(*) from public.module_viec_mau where module_id = p_module and ma_chuan = v_ma) >= 30 then
      raise exception 'Mỗi giai đoạn tối đa 30 mẫu việc';
    end if;
    insert into public.module_viec_mau (module_id, he_sinh_thai_id, ma_chuan, tieu_de, mo_ta, han_ngay, nguoi_lam_id, checklist, thu_tu, chan_chuyen)
    values (p_module, v_hst, v_ma, v_ten, nullif(trim(d ->> 'mo_ta'), ''), (d ->> 'han_ngay')::int, v_nguoi, v_cl,
      (select coalesce(max(thu_tu), 0) + 1 from public.module_viec_mau where module_id = p_module and ma_chuan = v_ma), v_chan)
    returning id into v_id;
  else
    update public.module_viec_mau set ma_chuan = v_ma, tieu_de = v_ten, mo_ta = nullif(trim(d ->> 'mo_ta'), ''),
      han_ngay = (d ->> 'han_ngay')::int, nguoi_lam_id = v_nguoi, checklist = v_cl, chan_chuyen = v_chan
    where id = p_id;
  end if;
  return v_id;
end $function$;

create or replace function public.sinh_viec_tu_mau(p_ban_ghi uuid)
 returns integer language plpgsql security definer set search_path to ''
as $function$
declare b public.ban_ghi; v_ma text; v_n int; v_hom_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;   -- đọc lại: phụ trách có thể vừa được trigger 120 tự giao
  select s.ma_chuan into v_ma from public.module_buoc s join public.module m on m.id = s.module_id
  where s.id = b.buoc_id and s.module_id = b.module_id and m.chuc_nang @> '{"viec": true}';
  if v_ma is null then return 0; end if;
  with moi as (
    insert into public.ban_ghi_viec (ban_ghi_id, mau_id, tieu_de, mo_ta, nguoi_lam_id, han, checklist, tao_luc, ma_chuan, chan_chuyen)
    select b.id, m.id, m.tieu_de, m.mo_ta,
      case when m.nguoi_lam_id is not null and exists (select 1 from public.thanh_vien tv
          where tv.nhan_vien_id = m.nguoi_lam_id and tv.cong_ty_id = b.cong_ty_id
            and tv.tu_ngay <= v_hom_nay and (tv.den_ngay is null or tv.den_ngay >= v_hom_nay))
        then m.nguoi_lam_id else b.phu_trach_id end,
      v_hom_nay + m.han_ngay,
      (select coalesce(jsonb_agg(jsonb_build_object('ten', x, 'xong', false) order by i), '[]')
       from jsonb_array_elements_text(m.checklist) with ordinality t(x, i)),
      now() + m.thu_tu * interval '1 microsecond',   -- giữ thứ tự mẫu khi danh sách xếp theo tao_luc
      m.ma_chuan, m.chan_chuyen
    from public.module_viec_mau m
    where m.module_id = b.module_id and m.ma_chuan = v_ma
    on conflict (ban_ghi_id, mau_id) do nothing
    returning nguoi_lam_id
  ), tham_gia as (
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select distinct b.id, nguoi_lam_id, 'tham_gia' from moi where nguoi_lam_id is not null and nguoi_lam_id is distinct from b.phu_trach_id
    on conflict (ban_ghi_id, nhan_vien_id) do nothing
  )
  select count(*) into v_n from moi;
  return v_n;
end $function$;

-- ═════════════ 3. Việc trên thẻ: ghi chú + cờ chặn ═════════════
create or replace function public.luu_viec_ban_ghi(p_ban_ghi uuid, p_id uuid, p_du_lieu jsonb)
 returns uuid language plpgsql security definer set search_path to ''
as $function$
declare v public.ban_ghi_viec; b public.ban_ghi; d jsonb := coalesce(p_du_lieu, '{}'); m jsonb;
begin
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  if p_id is not null then
    select * into v from public.ban_ghi_viec where id = p_id;
    if not found then raise exception 'Không có việc này'; end if;
  else
    v.ban_ghi_id := p_ban_ghi; v.checklist := '[]'; v.tao_boi := public.toi(); v.chan_chuyen := false;
  end if;
  select * into b from public.ban_ghi where id = v.ban_ghi_id;
  if not found or not public.co_quyen_ban_ghi(b.id, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;

  if d ? 'tieu_de' then v.tieu_de := trim(d ->> 'tieu_de'); end if;
  if coalesce(v.tieu_de, '') = '' then raise exception 'Nhập tên việc'; end if;
  if length(v.tieu_de) > 300 then raise exception 'Tên việc tối đa 300 ký tự'; end if;
  if d ? 'mo_ta' then v.mo_ta := nullif(trim(d ->> 'mo_ta'), ''); end if;
  if length(v.mo_ta) > 2000 then raise exception 'Ghi chú việc tối đa 2000 ký tự'; end if;
  if d ? 'chan_chuyen' then v.chan_chuyen := coalesce((d ->> 'chan_chuyen')::boolean, false); end if;
  -- việc tay gắn giai đoạn thẻ đang đứng (việc cũ chưa có mã: gắn khi sửa)
  v.ma_chuan := coalesce(v.ma_chuan, (select ma_chuan from public.module_buoc where id = b.buoc_id));
  if d ? 'han' then v.han := (d ->> 'han')::date; end if;
  if d ? 'xong' then
    v.xong_luc := case when (d ->> 'xong')::boolean then coalesce(v.xong_luc, now()) end;
  end if;
  if d ? 'checklist' then
    if jsonb_typeof(d -> 'checklist') <> 'array' or jsonb_array_length(d -> 'checklist') > 50 then raise exception 'Checklist tối đa 50 mục'; end if;
    for m in select * from jsonb_array_elements(d -> 'checklist') loop
      if jsonb_typeof(m -> 'ten') <> 'string' or length(trim(m ->> 'ten')) not between 1 and 300 or jsonb_typeof(m -> 'xong') <> 'boolean' then
        raise exception 'Mục checklist không hợp lệ';
      end if;
    end loop;
    v.checklist := (select coalesce(jsonb_agg(jsonb_build_object('ten', trim(x ->> 'ten'), 'xong', (x ->> 'xong')::boolean)), '[]')
                    from jsonb_array_elements(d -> 'checklist') x);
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

  if p_id is null then
    insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han, xong_luc, checklist, tao_boi, mo_ta, chan_chuyen, ma_chuan)
    values (v.ban_ghi_id, v.tieu_de, v.nguoi_lam_id, v.han, v.xong_luc, v.checklist, v.tao_boi, v.mo_ta, v.chan_chuyen, v.ma_chuan) returning id into v.id;
    if (select count(*) from public.ban_ghi_viec where ban_ghi_id = v.ban_ghi_id) > 200 then raise exception 'Mỗi thẻ tối đa 200 việc'; end if;
  else
    update public.ban_ghi_viec set tieu_de = v.tieu_de, nguoi_lam_id = v.nguoi_lam_id, han = v.han, xong_luc = v.xong_luc, checklist = v.checklist,
      mo_ta = v.mo_ta, chan_chuyen = v.chan_chuyen, ma_chuan = v.ma_chuan
    where id = p_id;
  end if;
  return v.id;
end $function$;

create or replace function public.ds_viec_ban_ghi(p_ban_ghi uuid)
 returns jsonb language plpgsql stable security definer set search_path to ''
as $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'tieu_de', v.tieu_de, 'nguoi_lam_id', v.nguoi_lam_id, 'nguoi_lam', nv.ho_ten,
      'han', v.han, 'xong', v.xong_luc is not null, 'xong_luc', v.xong_luc, 'checklist', v.checklist, 'tao_luc', v.tao_luc,
      'mo_ta', v.mo_ta, 'mau_id', v.mau_id, 'chan_chuyen', v.chan_chuyen)
      order by v.xong_luc is not null, v.han nulls last, v.tao_luc), '[]')
    from public.ban_ghi_viec v left join public.nhan_vien nv on nv.id = v.nguoi_lam_id where v.ban_ghi_id = p_ban_ghi);
end $function$;

-- ═════════════ 4. chuyen_buoc kiểm việc chặn ═════════════
create or replace function public.chuyen_buoc(p_id uuid, p_buoc uuid, p_ly_do text default null::text)
 returns void language plpgsql security definer set search_path to ''
as $function$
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
    update public.ban_ghi set buoc_id = t.id, cap_nhat_luc = now(),
      ket_thuc_luc = case when t.loai in ('thang', 'huy') then
        case when t.loai = 'thang' and d.loai = 'thang' and ket_thuc_luc is not null then ket_thuc_luc else now() end end,
      han_chot = case when han_chot is null and t.han_ngay is not null
                      then (now() at time zone 'Asia/Ho_Chi_Minh')::date + t.han_ngay else han_chot end,
      chuyen_deal_luc = coalesce(chuyen_deal_luc, now()),
      chuyen_khach_luc = case when t.nhom = 'khach' then coalesce(chuyen_khach_luc, now()) else chuyen_khach_luc end
    where id = p_id;
  end if;
end $function$;

insert into public.schema_migrations (ten) values ('180_viec_chan_giai_doan');
commit;
