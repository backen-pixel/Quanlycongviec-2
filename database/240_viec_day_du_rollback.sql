-- Hoàn tác 240: thân hàm như sau 237 (lấy nguyên văn từ DB dev bằng pg_get_functiondef), bỏ bảng / cột mới của 240.
--   Mất: người cùng làm, giám sát, giờ hạn, minh chứng (ket_qua, danh_gia), thứ tự xếp tay, cờ tuần tự; tệp gắn việc thành tệp thường của thẻ.
begin;

CREATE OR REPLACE FUNCTION public.bao_giao_viec()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi;
begin
  if new.nguoi_lam_id is null or new.xong_luc is not null or new.cho_giai_doan or new.nguoi_lam_id is not distinct from public.toi()
     or (tg_op = 'UPDATE' and new.nguoi_lam_id is not distinct from old.nguoi_lam_id and not old.cho_giai_doan) then return null; end if;
  select * into b from public.ban_ghi where id = new.ban_ghi_id;
  perform public.gui_thong_bao(b.he_sinh_thai_id, new.nguoi_lam_id,
    'Bạn có việc mới: ' || new.tieu_de || coalesce(' (hạn ' || to_char(new.han, 'DD/MM/YYYY') || ')', '') || ' — ' || public.nhan_ban_ghi(b), b.id);
  return null;
end $function$
;

CREATE OR REPLACE FUNCTION public.luu_viec_ban_ghi(p_ban_ghi uuid, p_id uuid, p_du_lieu jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v public.ban_ghi_viec; b public.ban_ghi; d jsonb := coalesce(p_du_lieu, '{}'); m jsonb;
begin
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  if p_id is not null then
    select * into v from public.ban_ghi_viec where id = p_id;
    if not found then raise exception 'Không có việc này'; end if;
  else
    v.ban_ghi_id := p_ban_ghi; v.checklist := '[]'; v.tao_boi := public.toi(); v.chan_chuyen := false; v.uu_tien := 'thuong';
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
  if d ? 'uu_tien' then v.uu_tien := d ->> 'uu_tien'; end if;
  if v.uu_tien is null or v.uu_tien not in ('thap', 'thuong', 'cao') then raise exception 'Ưu tiên không hợp lệ'; end if;
  if d ? 'xong' then
    -- 215: ghi người tích xong; việc đã xong thì giữ người và lúc cũ; bỏ tích thì xoá cả hai
    if (d ->> 'xong')::boolean then
      if v.xong_luc is null then v.xong_luc := now(); v.xong_boi := public.toi(); end if;
    else v.xong_luc := null; v.xong_boi := null;
    end if;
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
    insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han, xong_luc, checklist, tao_boi, mo_ta, chan_chuyen, ma_chuan, uu_tien, xong_boi)
    values (v.ban_ghi_id, v.tieu_de, v.nguoi_lam_id, v.han, v.xong_luc, v.checklist, v.tao_boi, v.mo_ta, v.chan_chuyen, v.ma_chuan, v.uu_tien, v.xong_boi) returning id into v.id;
    if (select count(*) from public.ban_ghi_viec where ban_ghi_id = v.ban_ghi_id) > 200 then raise exception 'Mỗi thẻ tối đa 200 việc'; end if;
  else
    update public.ban_ghi_viec set tieu_de = v.tieu_de, nguoi_lam_id = v.nguoi_lam_id, han = v.han, xong_luc = v.xong_luc, checklist = v.checklist,
      mo_ta = v.mo_ta, chan_chuyen = v.chan_chuyen, ma_chuan = v.ma_chuan, uu_tien = v.uu_tien, xong_boi = v.xong_boi
    where id = p_id;
  end if;
  return v.id;
end $function$
;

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
      'ma_chuan', v.ma_chuan, 'uu_tien', v.uu_tien, 'nguoi_xong', nx.ho_ten, 'cho_giai_doan', v.cho_giai_doan)
      order by v.xong_luc is not null, v.cho_giai_doan, v.han nulls last, v.tao_luc), '[]')
    from public.ban_ghi_viec v left join public.nhan_vien nv on nv.id = v.nguoi_lam_id
      left join public.nhan_vien nx on nx.id = v.xong_boi where v.ban_ghi_id = p_ban_ghi);
end $function$
;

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

  -- kích hoạt việc chờ của giai đoạn vừa vào (trước khi sinh, để việc mới sinh không bị đụng)
  with kich as (
    update public.ban_ghi_viec v set cho_giai_doan = false,
      han = coalesce(v.han, v_hom_nay + m.han_ngay),
      nguoi_lam_id = coalesce(v.nguoi_lam_id, b.phu_trach_id)
    from public.module_viec_mau m
    where v.ban_ghi_id = b.id and v.cho_giai_doan and v.mau_id = m.id and m.ma_chuan = v_ma
    returning v.nguoi_lam_id
  )
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
  select distinct b.id, nguoi_lam_id, 'tham_gia' from kich where nguoi_lam_id is not null and nguoi_lam_id is distinct from b.phu_trach_id
  on conflict (ban_ghi_id, nhan_vien_id) do nothing;

  with moi as (
    insert into public.ban_ghi_viec (ban_ghi_id, mau_id, tieu_de, mo_ta, nguoi_lam_id, han, checklist, tao_luc, ma_chuan, chan_chuyen, cho_giai_doan)
    select b.id, m.id, m.tieu_de, m.mo_ta,
      case when m.nguoi_lam_id is not null and exists (select 1 from public.thanh_vien tv
          where tv.nhan_vien_id = m.nguoi_lam_id and tv.cong_ty_id = b.cong_ty_id
            and tv.tu_ngay <= v_hom_nay and (tv.den_ngay is null or tv.den_ngay >= v_hom_nay))
        then m.nguoi_lam_id when m.ma_chuan = v_ma then b.phu_trach_id end,
      case when m.ma_chuan = v_ma then v_hom_nay + m.han_ngay end,
      (select coalesce(jsonb_agg(jsonb_build_object('ten', x, 'xong', false) order by i), '[]')
       from jsonb_array_elements_text(m.checklist) with ordinality t(x, i)),
      now() + m.thu_tu * interval '1 microsecond',   -- giữ thứ tự mẫu khi danh sách xếp theo tao_luc
      m.ma_chuan, m.chan_chuyen, m.ma_chuan <> v_ma
    from public.module_viec_mau m
    join public.ban_ghi_viec_bo g on g.ban_ghi_id = b.id and g.bo_id = m.bo_id
    where m.module_id = b.module_id and m.ma_chuan = any (v_bo)
    on conflict (ban_ghi_id, mau_id) do nothing
    returning nguoi_lam_id
  ), tham_gia as (
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select distinct b.id, nguoi_lam_id, 'tham_gia' from moi where nguoi_lam_id is not null and nguoi_lam_id is distinct from b.phu_trach_id
    on conflict (ban_ghi_id, nhan_vien_id) do nothing
  )
  select count(*) into v_n from moi;
  return v_n;
end $function$
;

CREATE OR REPLACE FUNCTION public.viec_cua_toi(p_cong_ty uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object(
      'id', x.id, 'tieu_de', x.tieu_de, 'han', x.han, 'mo_ta', x.mo_ta, 'checklist', x.checklist,
      'ban_ghi_id', x.ban_ghi_id, 'so', x.so, 'the', x.the, 'module_ma', x.module_ma, 'module', x.module, 'buoc', x.buoc)
      order by x.han nulls last, x.tao_luc), '[]')
    from (
      select v.id, v.tieu_de, v.han, v.mo_ta, v.checklist, v.tao_luc, b.id as ban_ghi_id, b.so, b.tieu_de as the,
             m.ma as module_ma, m.ten as module, mb.ten as buoc
      from public.ban_ghi_viec v
      join public.ban_ghi b on b.id = v.ban_ghi_id
      join public.module m on m.id = b.module_id
      left join public.module_buoc mb on mb.id = b.buoc_id
      where v.nguoi_lam_id = public.toi() and v.xong_luc is null and not v.cho_giai_doan and b.ket_thuc_luc is null and b.cong_ty_id = p_cong_ty
        and public.co_quyen_ban_ghi(b.id, 'xem')
      order by v.han nulls last, v.tao_luc
      limit 500) x);
end $function$
;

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
      select v.id, case when v.han < v_nay then 'viec_qua_han' else 'viec_sap_han' end, v.han, b.he_sinh_thai_id, v.nguoi_lam_id, b.id,
             case when v.han < v_nay then 'Việc quá hạn ' || to_char(v.han, 'DD/MM/YYYY')
                  when v.han = v_nay then 'Việc đến hạn hôm nay' else 'Việc đến hạn ngày mai' end
               || ': ' || v.tieu_de || ' — ' || public.nhan_ban_ghi(b)
      from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
      where v.xong_luc is null and v.nguoi_lam_id is not null and b.ket_thuc_luc is null and v.han between v_nay - 7 and v_nay + 1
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
end $function$
;

CREATE OR REPLACE FUNCTION public.ds_tep_ban_ghi(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'duong', t.duong, 'ten', t.ten, 'loai', t.loai, 'co', t.co, 'nhom', t.nhom,
      'ghi_chu', t.ghi_chu, 'tao_boi', t.tao_boi, 'nguoi_tao', nv.ho_ten, 'tao_luc', t.tao_luc) order by t.tao_luc desc), '[]')
    from public.ban_ghi_tep t left join public.nhan_vien nv on nv.id = t.tao_boi where t.ban_ghi_id = p_ban_ghi);
end $function$
;

CREATE OR REPLACE FUNCTION public.luu_viec_mau(p_module uuid, p_id uuid, p_du_lieu jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_hst uuid; d jsonb := coalesce(p_du_lieu, '{}'); v_ma text := d ->> 'ma_chuan'; v_ten text := trim(d ->> 'tieu_de');
  v_nguoi uuid := (d ->> 'nguoi_lam_id')::uuid; v_cl jsonb := coalesce(d -> 'checklist', '[]'); v_id uuid := p_id;
  v_chan boolean := coalesce((d ->> 'chan_chuyen')::boolean, false); v_bo uuid := (d ->> 'bo_id')::uuid; v_loai text;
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
  if jsonb_typeof(v_cl) <> 'array' or jsonb_array_length(v_cl) > 50 then raise exception 'Checklist tối đa 50 mục'; end if;
  if exists (select 1 from jsonb_array_elements(v_cl) x where jsonb_typeof(x) <> 'string' or length(trim(x #>> '{}')) not between 1 and 300) then
    raise exception 'Mục checklist không hợp lệ';
  end if;
  v_cl := (select coalesce(jsonb_agg(to_jsonb(trim(x)) order by i), '[]') from jsonb_array_elements_text(v_cl) with ordinality t(x, i));
  if p_id is null then
    if (select count(*) from public.module_viec_mau where bo_id = v_bo and ma_chuan = v_ma) >= 30 then
      raise exception 'Mỗi giai đoạn của một bộ tối đa 30 mẫu việc';
    end if;
    insert into public.module_viec_mau (module_id, he_sinh_thai_id, ma_chuan, tieu_de, mo_ta, han_ngay, nguoi_lam_id, checklist, thu_tu, chan_chuyen, bo_id)
    values (p_module, v_hst, v_ma, v_ten, nullif(trim(d ->> 'mo_ta'), ''), (d ->> 'han_ngay')::int, v_nguoi, v_cl,
      (select coalesce(max(thu_tu), 0) + 1 from public.module_viec_mau where bo_id = v_bo and ma_chuan = v_ma), v_chan, v_bo)
    returning id into v_id;
  else
    update public.module_viec_mau set ma_chuan = v_ma, tieu_de = v_ten, mo_ta = nullif(trim(d ->> 'mo_ta'), ''),
      han_ngay = (d ->> 'han_ngay')::int, nguoi_lam_id = v_nguoi, checklist = v_cl, chan_chuyen = v_chan, bo_id = v_bo
    where id = p_id;
  end if;
  return v_id;
end $function$
;

CREATE OR REPLACE FUNCTION public.luu_viec_bo(p_module uuid, p_id uuid, p_du_lieu jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_hst uuid; d jsonb := coalesce(p_du_lieu, '{}'); v_ten text := trim(d ->> 'ten'); v_loai text; v_id uuid := p_id;
  v_md boolean := coalesce((d ->> 'mac_dinh')::boolean, false); v_ct uuid; v_kv uuid;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if coalesce(v_ten, '') = '' then raise exception 'Nhập tên bộ'; end if;
  if length(v_ten) > 120 then raise exception 'Tên bộ tối đa 120 ký tự'; end if;
  if p_id is null then
    v_loai := d ->> 'loai';
    if v_loai is null or v_loai not in ('lead', 'deal', 'chung') then raise exception 'Loại bộ không hợp lệ'; end if;
    if (select count(*) from public.module_viec_bo where module_id = p_module) >= 200 then raise exception 'Mỗi module tối đa 200 bộ mẫu'; end if;
    v_ct := (d ->> 'cong_ty_id')::uuid; v_kv := (d ->> 'khu_vuc_id')::uuid;
    if v_ct is not null and not exists (select 1 from public.cong_ty where id = v_ct and he_sinh_thai_id = v_hst) then
      raise exception 'Công ty không thuộc hệ sinh thái này';
    end if;
    if v_kv is not null and not exists (select 1 from public.khu_vuc where id = v_kv and cong_ty_id = v_ct) then
      raise exception 'Khu vực không thuộc công ty đã chọn';
    end if;
  else
    select loai, cong_ty_id, khu_vuc_id into v_loai, v_ct, v_kv from public.module_viec_bo where id = p_id and module_id = p_module;
    if v_loai is null then raise exception 'Không có bộ mẫu này'; end if;
  end if;
  if v_md then
    update public.module_viec_bo set mac_dinh = false
    where module_id = p_module and loai = v_loai and mac_dinh and id is distinct from p_id
      and cong_ty_id is not distinct from v_ct and khu_vuc_id is not distinct from v_kv;
  end if;
  if p_id is null then
    insert into public.module_viec_bo (module_id, he_sinh_thai_id, loai, ten, mac_dinh, thu_tu, cong_ty_id, khu_vuc_id)
    values (p_module, v_hst, v_loai, v_ten, v_md, (select coalesce(max(thu_tu), 0) + 1 from public.module_viec_bo where module_id = p_module and loai = v_loai), v_ct, v_kv)
    returning id into v_id;
  else
    update public.module_viec_bo set ten = v_ten, mac_dinh = v_md where id = p_id;
  end if;
  return v_id;
end $function$
;

drop function public.them_tep_ban_ghi(uuid, text, text, text, text, uuid);
CREATE OR REPLACE FUNCTION public.them_tep_ban_ghi(p_ban_ghi uuid, p_duong text, p_ten text, p_ghi_chu text DEFAULT NULL::text, p_nhom text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare o record; v uuid; v_loai text;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  if p_nhom is not null and p_nhom not in ('yeu_cau', 'ban_ve', 'hinh_anh', 'hop_dong', 'so_do', 'khac') then raise exception 'Nhóm tệp không hợp lệ'; end if;
  -- tệp phải nằm trong thư mục của thẻ, do chính mình tải lên
  select name, metadata into o from storage.objects
  where bucket_id = 'ban_ghi' and name = p_duong and public.the_cua_tep(name) = p_ban_ghi
    and (owner = auth.uid() or owner_id = auth.uid()::text);
  if not found then raise exception 'Tệp không hợp lệ'; end if;
  if (select count(*) from public.ban_ghi_tep where ban_ghi_id = p_ban_ghi) >= 200 then raise exception 'Mỗi thẻ tối đa 200 tệp'; end if;
  v_loai := coalesce(o.metadata ->> 'mimetype', 'application/octet-stream');
  insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co, ghi_chu, tao_boi, nhom)
  values (p_ban_ghi, o.name, left(coalesce(nullif(trim(p_ten), ''), storage.filename(o.name)), 200),
    v_loai, coalesce((o.metadata ->> 'size')::bigint, 0),
    nullif(trim(left(p_ghi_chu, 1000)), ''), public.toi(),
    coalesce(p_nhom, case when o.name ~* '\.(dwg|dxf)$' then 'ban_ve' when v_loai like 'image/%' then 'hinh_anh' else 'khac' end))
  returning id into v;
  return v;
end $function$
;
revoke execute on function public.them_tep_ban_ghi(uuid, text, text, text, text) from public, anon;
grant execute on function public.them_tep_ban_ghi(uuid, text, text, text, text) to authenticated;

drop trigger bao_giao_viec on public.ban_ghi_viec;
create trigger bao_giao_viec after insert or update of nguoi_lam_id, cho_giai_doan on public.ban_ghi_viec
  for each row execute function public.bao_giao_viec();
drop function public.viec_chan(uuid, uuid);
drop function public.xep_viec(uuid, uuid[]);
create or replace function public.xoa_viec_ban_ghi(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_the uuid;
begin
  select ban_ghi_id into v_the from public.ban_ghi_viec where id = p_id;
  if v_the is null or not public.co_quyen_ban_ghi(v_the, 'sua') then raise exception 'Không có quyền xoá việc này' using errcode = '42501'; end if;
  delete from public.ban_ghi_viec where id = p_id;
end $$;
drop function public.mo_luot_viec(uuid);
drop table public.ban_ghi_viec_nguoi;   -- kéo theo trigger bao_giao_viec_nguoi
drop function public.bao_giao_viec_nguoi();
alter table public.ban_ghi_tep drop column viec_id;
alter table public.module_viec_bo drop column tuan_tu;
alter table public.module_viec_mau drop column han_gio, drop column nguoi_cung_lam, drop column can_minh_chung, drop column uu_tien;
alter table public.ban_ghi_viec drop column han_gio, drop column giam_sat_id, drop column can_minh_chung, drop column ket_qua,
  drop column danh_gia, drop column thu_tu, drop column cho_luot;
delete from public.schema_migrations where ten = '240_viec_day_du';
commit;
