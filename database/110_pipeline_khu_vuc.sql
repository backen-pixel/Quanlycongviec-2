-- 110: PIPELINE THEO CÔNG TY / KHU VỰC (ADR 0001) — tầng module_pipeline giữa module và giai đoạn.
--   · module_pipeline (module, công ty NULL, khu vực NULL): mỗi chỗ một pipeline; (NULL, NULL) = mặc định của HST = bộ giai đoạn đang có.
--   · module_buoc.pipeline_id + ma_chuan (mã ổn định, dùng ánh xạ giữa pipeline, luồng, KPI). ban_ghi KHÔNG thêm pipeline_id:
--       pipeline của thẻ = pipeline của bước nó đứng.
--   · pipeline_cua(module, công ty, khu vực): (công ty, khu vực) → (công ty, NULL) → (NULL, NULL). buoc_bat_dau() = cột bắt đầu của pipeline đó.
--       Thay mọi chỗ tự chọn 'bat_dau': tao_ban_ghi, tao_the_khach (kênh), chuyen_lead_noi_bo, luong_den (bàn giao).
--   · Trigger ban_ghi_dung_pipeline (lưới an toàn — hàm nào sau này quên cũng không để thẻ nằm sai pipeline):
--       thẻ mới / đổi công ty / đổi khu vực → bước cùng ma_chuan ở pipeline mới, không có thì cột bắt đầu;
--       thẻ đã kết thúc mà pipeline mới không có bước kết thúc cùng mã + cùng loại → CHẶN (không mở lại, không để lạc pipeline);
--       thẻ đang mở không bao giờ bị ánh xạ vào cột kết thúc (về cột bắt đầu) — không lách quyền chốt / huỷ qua đường đổi khu vực.
--       Chỉ đổi bước: bước đích phải cùng pipeline với bước cũ (hoặc là pipeline đúng của thẻ).
--   · chuyen_buoc: bước đích + cột tự chuyển (056) cùng pipeline. Luồng (023/025): so cổng theo ma_chuan, không theo id;
--       đổi pipeline mà vẫn cùng mã thì không chạy lại luồng. KPI 'vao_buoc' (100) so theo ma_chuan.
--   · tao_pipeline (chép pipeline đang áp, giữ ma_chuan; thẻ đang ở chỗ đó sang bước cùng mã) / luu_pipeline: chỉ quản trị HST.
--   · luu_module sửa pipeline MẶC ĐỊNH (không còn tắt nhầm giai đoạn của pipeline khu vực).
--   Hành vi giống hệt trước 110 cho tới khi có người tạo pipeline riêng. Hoàn tác: 110_pipeline_khu_vuc_rollback.sql.
begin;

-- ═════════════ 1. Bảng ═════════════
create table public.module_pipeline (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null,
  he_sinh_thai_id uuid not null,
  cong_ty_id uuid references public.cong_ty(id),
  khu_vuc_id uuid,
  ten text not null check (length(trim(ten)) > 0),
  dang_hoat_dong boolean not null default true,
  tao_luc timestamptz not null default now(),
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id),
  foreign key (khu_vuc_id, cong_ty_id) references public.khu_vuc(id, cong_ty_id),
  check (khu_vuc_id is null or cong_ty_id is not null),
  unique nulls not distinct (module_id, cong_ty_id, khu_vuc_id),
  unique (id, module_id)
);
alter table public.module_pipeline enable row level security;
create policy doc on public.module_pipeline for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
grant select on public.module_pipeline to authenticated;

insert into public.module_pipeline (module_id, he_sinh_thai_id, ten) select id, he_sinh_thai_id, 'Mặc định' from public.module;

alter table public.module_buoc add column pipeline_id uuid, add column ma_chuan text check (ma_chuan ~ '^[a-z0-9_]{1,40}$');
-- mã = 'b' + thứ tự; giai đoạn đang dùng đánh trước nên trùng thu_tu cũ của bước đã ngừng không sinh trùng mã
update public.module_buoc b set pipeline_id = p.id, ma_chuan = 'b' || x.n
from public.module_pipeline p,
     (select id, row_number() over (partition by module_id order by dang_hoat_dong desc, thu_tu, id) n from public.module_buoc) x
where p.module_id = b.module_id and x.id = b.id;
alter table public.module_buoc alter column pipeline_id set not null, alter column ma_chuan set not null,
  add foreign key (pipeline_id, module_id) references public.module_pipeline(id, module_id);
create unique index module_buoc_ma_chuan_uq on public.module_buoc (pipeline_id, ma_chuan) where dang_hoat_dong;

-- ═════════════ 2. Chọn pipeline / cột bắt đầu ═════════════
create function public.pipeline_cua(p_module uuid, p_cong_ty uuid, p_khu_vuc uuid) returns uuid
language sql stable set search_path = '' as $$
  select id from public.module_pipeline
  where module_id = p_module and dang_hoat_dong
    and (cong_ty_id is null or (cong_ty_id = p_cong_ty and (khu_vuc_id is null or khu_vuc_id = p_khu_vuc)))
  order by khu_vuc_id is null, cong_ty_id is null
  limit 1
$$;

create function public.buoc_bat_dau(p_module uuid, p_cong_ty uuid, p_khu_vuc uuid) returns uuid
language sql stable set search_path = '' as $$
  select id from public.module_buoc
  where pipeline_id = public.pipeline_cua(p_module, p_cong_ty, p_khu_vuc) and dang_hoat_dong and loai = 'bat_dau'
  order by thu_tu limit 1
$$;

-- giai đoạn thêm không ghi pipeline (bộ mẫu chep_module_mau, test cũ, module mới) → vào pipeline mặc định, mã 'b' + thứ tự
create function public.module_buoc_dien_pipeline() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.pipeline_id is null then
    select id into new.pipeline_id from public.module_pipeline where module_id = new.module_id and cong_ty_id is null and khu_vuc_id is null;
    if new.pipeline_id is null then
      insert into public.module_pipeline (module_id, he_sinh_thai_id, ten) values (new.module_id, new.he_sinh_thai_id, 'Mặc định')
      returning id into new.pipeline_id;
    end if;
  end if;
  if new.ma_chuan is null then
    new.ma_chuan := 'b' || new.thu_tu;
    if exists (select 1 from public.module_buoc where pipeline_id = new.pipeline_id and ma_chuan = new.ma_chuan and dang_hoat_dong) then
      new.ma_chuan := new.ma_chuan || '_' || substr(md5(random()::text), 1, 4);
    end if;
  end if;
  return new;
end $$;
create trigger dien_pipeline before insert on public.module_buoc for each row execute function public.module_buoc_dien_pipeline();

-- ═════════════ 3. Lưới an toàn trên thẻ ═════════════
create function public.ban_ghi_dung_pipeline() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_pl uuid; c public.module_buoc; d public.module_buoc;
begin
  if new.buoc_id is null then return new; end if;
  select * into c from public.module_buoc where id = new.buoc_id;
  if c.module_id is distinct from new.module_id then return new; end if;   -- bước khác module: chỗ khác kiểm, giữ như trước 110
  v_pl := public.pipeline_cua(new.module_id, new.cong_ty_id, new.khu_vuc_id);
  if v_pl is null or c.pipeline_id = v_pl then return new; end if;
  if tg_op = 'UPDATE' and new.cong_ty_id is not distinct from old.cong_ty_id and new.khu_vuc_id is not distinct from old.khu_vuc_id then
    -- chỉ đổi bước: ở lại pipeline đang đứng
    if new.buoc_id is not distinct from old.buoc_id
       or c.pipeline_id = (select pipeline_id from public.module_buoc where id = old.buoc_id) then return new; end if;
    raise exception 'Giai đoạn "%" không thuộc pipeline của thẻ', c.ten;
  end if;
  -- thẻ mới / đổi công ty / đổi khu vực → bước tương ứng ở pipeline đúng
  if tg_op = 'INSERT' and c.loai = 'bat_dau' then
    new.buoc_id := public.buoc_bat_dau(new.module_id, new.cong_ty_id, new.khu_vuc_id);
    return new;
  end if;
  select * into d from public.module_buoc where pipeline_id = v_pl and dang_hoat_dong and ma_chuan = c.ma_chuan;
  if c.loai in ('thang', 'huy') then
    if d.id is null or d.loai <> c.loai then
      raise exception 'Pipeline "%" không có giai đoạn kết thúc cùng mã "%" (%) — thêm giai đoạn đó rồi đổi lại',
        (select ten from public.module_pipeline where id = v_pl), c.ma_chuan, c.ten;
    end if;
  elsif d.id is null or d.loai in ('thang', 'huy') then
    d.id := public.buoc_bat_dau(new.module_id, new.cong_ty_id, new.khu_vuc_id);
  end if;
  new.buoc_id := d.id;
  return new;
end $$;
create trigger dung_pipeline before insert or update of buoc_id, cong_ty_id, khu_vuc_id on public.ban_ghi
  for each row execute function public.ban_ghi_dung_pipeline();

-- ═════════════ 4. Thay chỗ chọn 'bat_dau' + chuyen_buoc + KPI (dựng từ thân hiện tại trên DB) ═════════════
CREATE OR REPLACE FUNCTION public.tao_ban_ghi(p_cong_ty uuid, p_module uuid, p_du_lieu jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  m public.module; c public.cong_ty; r public.ban_ghi; v_buoc public.module_buoc; v_gia numeric; v_id uuid; v_truong jsonb;
begin
  select * into c from public.cong_ty where id = p_cong_ty;
  select * into m from public.module where id = p_module and he_sinh_thai_id = c.he_sinh_thai_id and dang_hoat_dong;
  if not found or not exists (select 1 from public.quyen where module = m.ma) then raise exception 'Không có module này'; end if;
  r := jsonb_populate_record(null::public.ban_ghi, p_du_lieu - 'truong');

  r.phu_trach_id := case when p_du_lieu ? 'phu_trach_id' then r.phu_trach_id else public.toi() end;
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id
  from public.kiem_vi_tri_ban_ghi(p_cong_ty, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, true) p;
  -- 110: giai đoạn lấy theo pipeline của (công ty, khu vực) thẻ; chọn cột của pipeline khác thì lấy cột cùng ma_chuan
  if (p_du_lieu ->> 'buoc_id') is not null then
    select * into v_buoc from public.module_buoc
    where pipeline_id = public.pipeline_cua(m.id, p_cong_ty, r.khu_vuc_id) and dang_hoat_dong and loai in ('bat_dau', 'thuong')
      and ma_chuan = (select x.ma_chuan from public.module_buoc x where x.id = r.buoc_id and x.module_id = m.id);
  else
    select * into v_buoc from public.module_buoc where id = public.buoc_bat_dau(m.id, p_cong_ty, r.khu_vuc_id);
  end if;
  if v_buoc.id is null then raise exception 'Giai đoạn không hợp lệ (không tạo thẳng vào giai đoạn kết thúc)'; end if;
  if r.han_chot is null and v_buoc.han_ngay is not null then
    r.han_chot := (now() at time zone 'Asia/Ho_Chi_Minh')::date + v_buoc.han_ngay;
  end if;
  if not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.tao', null, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Không có quyền tạo bản ghi ở vị trí này' using errcode = '42501';
  end if;
  v_gia := (p_du_lieu ->> 'gia_tri')::numeric;
  if v_gia is not null and not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.xem_nhay_cam', null, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Không có quyền nhập giá trị tiền' using errcode = '42501';
  end if;
  v_truong := public.chuan_truong(m.id, '{}', coalesce(p_du_lieu -> 'truong', '{}'), true);

  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || p_module::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao, truong)
  values (c.he_sinh_thai_id, p_cong_ty, m.id, v_buoc.id,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = m.id), 0) + 1,
          r.tieu_de, r.mo_ta, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, r.han_chot, coalesce(r.uu_tien, 'thuong'), public.toi(), v_truong)
  returning id into v_id;
  -- người tạo khác người phụ trách vẫn theo dõi được (phạm vi "tham_gia")
  if public.toi() is distinct from r.phu_trach_id and public.toi() is not null then
    insert into public.ban_ghi_nguoi values (v_id, public.toi(), 'theo_doi');
  end if;
  if v_gia is not null then insert into public.ban_ghi_nhay_cam values (v_id, v_gia); end if;
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.tao_the_khach(k ket_noi_kenh, p_hoi_thoai uuid, p_noi_dung text, p_tat boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare h public.kh_hoi_thoai; v_dt uuid; v_buoc uuid; v_bg uuid; v_chuyen boolean := false; v_nv uuid;
begin
  select * into h from public.kh_hoi_thoai where id = p_hoi_thoai for update;
  v_dt := h.doi_tac_id;
  if h.ban_ghi_id is not null and exists (select 1 from public.ban_ghi where id = h.ban_ghi_id and ket_thuc_luc is null) then
    return jsonb_build_object('ban_ghi_id', h.ban_ghi_id, 'moi', false, 'chuyen', false);
  end if;
  select public.buoc_bat_dau(m.id, k.cong_ty_id, null) into v_buoc from public.module m where m.id = k.module_id and m.dang_hoat_dong;   -- 110
  if v_buoc is null then raise exception 'Module nhận thẻ của kết nối "%" đã ngừng dùng', k.ten; end if;
  update public.doi_tac set sdt = public.sdt_ban_chep(id), cap_nhat_luc = now() where id = v_dt and sdt is null and public.sdt_ban_chep(id) is not null;
  -- 072: SĐT nằm trong danh sách chặn của HST → không tạo thẻ (tin vẫn ghi, hội thoại về hộp thư của đơn vị nhận lead)
  if public.sdt_bi_chan(k.he_sinh_thai_id, (select coalesce(sdt, public.sdt_ban_chep(id)) from public.doi_tac where id = v_dt)) then
    if h.ban_ghi_id is not null then update public.kh_hoi_thoai set ban_ghi_id = null where id = h.id; end if;
    if (select n.chi_tiet from public.tu_dong_nhat_ky n where n.hoi_thoai_id = h.id and n.viec = 'tao_lead' order by n.id desc limit 1)
       is distinct from 'SĐT bị chặn' then
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tao_lead', 'bo_qua', 'SĐT bị chặn');
    end if;
    return jsonb_build_object('ban_ghi_id', null, 'moi', false, 'chuyen', false);
  end if;
  perform pg_advisory_xact_lock(hashtext(k.cong_ty_id::text || k.module_id::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, doi_tac_id)
  values (k.he_sinh_thai_id, k.cong_ty_id, k.module_id, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = k.cong_ty_id and module_id = k.module_id), 0) + 1,
          left((select ten from public.doi_tac where id = v_dt) || ' — ' || coalesce(nullif(trim(p_noi_dung), ''), '(tệp / ảnh)'), 300), v_dt)
  returning id into v_bg;
  update public.kh_hoi_thoai set ban_ghi_id = v_bg where id = h.id;
  perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tao_lead', 'xong', null);
  if p_tat then perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'chay', 'bo_qua', 'Trang đang tắt chạy tự động'); end if;
  -- Trang có công ty sở hữu (037): chuyển ngay sang CRM công ty đó; lỗi thì giữ ở Marketing chung
  if k.cong_ty_so_huu_id is not null and k.cong_ty_so_huu_id <> k.cong_ty_id
     and exists (select 1 from public.cong_ty where id = k.cong_ty_id and loai = 'chung') then
    begin
      v_bg := public.chuyen_lead_noi_bo(v_bg, k.cong_ty_so_huu_id, k.phu_trach_id, k.khu_vuc_id);
      v_chuyen := true;
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'chuyen_lead', 'xong', 'Chuyển sang ' || (select ten from public.cong_ty where id = k.cong_ty_so_huu_id));
    exception when others then
      raise warning 'Tự chuyển lead của Trang "%" về công ty sở hữu không được: %', k.ten, sqlerrm;
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'chuyen_lead', 'loi', sqlerrm);
    end;
  end if;
  -- tin lúc chờ đủ tên + SĐT gắn vào thẻ cuối (sau chuyển: thẻ CRM — người nhận thấy cả trong hộp thư)
  update public.kh_tin_nhan set ban_ghi_id = v_bg where hoi_thoai_id = h.id and ban_ghi_id is null;
  if not v_chuyen then
    -- giao người phụ trách của Trang (034); không có thì người ít việc nhất trong vai trò (033)
    v_nv := case when public.la_thanh_vien_dang_lam(k.phu_trach_id, k.cong_ty_id) then k.phu_trach_id end;
    if v_nv is null and coalesce((k.tu_dong -> 'giao_nguoi' ->> 'bat')::boolean, false) then
      v_nv := public.luong_nguoi_it_viec(k.cong_ty_id, k.tu_dong -> 'giao_nguoi' ->> 'vai_tro', k.module_id);
    end if;
    if v_nv is not null then
      update public.ban_ghi set phu_trach_id = v_nv where id = v_bg and phu_trach_id is null;  -- quy trình giao trước thì giữ
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'giao_nguoi', 'xong', 'Giao ' || (select ho_ten from public.nhan_vien where id = v_nv));
    end if;
    if coalesce((k.tu_dong ->> 'bao_lead_moi')::boolean, false) then
      select phu_trach_id into v_nv from public.ban_ghi where id = v_bg;
      -- lead mới: báo người được giao; chưa giao ai thì báo quản lý đơn vị (đã chuyển thì chuyen_lead_noi_bo đã báo)
      perform public.gui_thong_bao(k.he_sinh_thai_id, x, 'Lead mới từ ' || initcap(k.kenh) || ': ' || left(coalesce(p_noi_dung, '(tệp / ảnh)'), 200), v_bg)
      from (select v_nv x where v_nv is not null
            union select y from public.nguoi_theo_vai(k.cong_ty_id, 'quan_tri') y where v_nv is null) s;
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'bao_lead', 'xong', null);
    end if;
  end if;
  return jsonb_build_object('ban_ghi_id', v_bg, 'moi', true, 'chuyen', v_chuyen);
end $function$;

CREATE OR REPLACE FUNCTION public.chuyen_lead_noi_bo(p_ban_ghi uuid, p_cong_ty uuid, p_phu_trach uuid, p_khu_vuc uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; nguon public.cong_ty; dich public.cong_ty; v_crm uuid; v_buoc uuid; v_thang uuid; v_dt uuid; d public.doi_tac; v_id uuid;
        v_nv uuid;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi for update;
  if not found then raise exception 'Không có thẻ này'; end if;
  select * into nguon from public.cong_ty where id = b.cong_ty_id;
  if nguon.loai <> 'chung' then raise exception 'Chỉ chuyển được thẻ của đơn vị Marketing chung'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
  if exists (select 1 from public.ban_ghi_lien_ket where nguon_id = p_ban_ghi and canh_id = 'chuyen_cong_ty') then
    raise exception 'Thẻ này đã chuyển cho công ty rồi';
  end if;
  select * into dich from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = b.he_sinh_thai_id and loai = 'cong_ty' and dang_hoat_dong;
  if not found then raise exception 'Công ty nhận không hợp lệ'; end if;
  select m.id into v_crm from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = p_cong_ty
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'crm' and m.dang_hoat_dong;
  if v_crm is null then raise exception 'Công ty "%" không thuộc khối có CRM', dich.ten; end if;
  -- 110: bắt đầu ở pipeline của (công ty nhận, khu vực nhận); thẻ nguồn đóng ở cột thắng của CHÍNH pipeline nó đang đứng
  v_buoc := public.buoc_bat_dau(v_crm, p_cong_ty, (select id from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong));
  select id into v_thang from public.module_buoc where pipeline_id = (select x.pipeline_id from public.module_buoc x where x.id = b.buoc_id)
    and dang_hoat_dong and loai = 'thang' order by thu_tu limit 1;
  if v_thang is null then raise exception 'Module của thẻ chưa có giai đoạn thắng'; end if;
  v_nv := case when public.la_thanh_vien_dang_lam(p_phu_trach, p_cong_ty) then p_phu_trach end;   -- đã nghỉ / chuyển đi → để trống

  if b.doi_tac_id is not null then
    select * into d from public.doi_tac where id = b.doi_tac_id;
    if d.sdt is not null then select id into v_dt from public.doi_tac where cong_ty_id = p_cong_ty and sdt = d.sdt and loai = 'khach' limit 1; end if;
    if v_dt is null then
      insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt, email, dia_chi, ghi_chu, nguon, tao_boi)
      values (dich.he_sinh_thai_id, p_cong_ty, 'khach', d.ten, d.sdt, d.email, d.dia_chi, d.ghi_chu, d.nguon, public.toi())
      returning id into v_dt;
    end if;
  end if;

  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || v_crm::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, han_chot, uu_tien, nguoi_tao, doi_tac_id,
                              phu_trach_id, khu_vuc_id)
  values (b.he_sinh_thai_id, p_cong_ty, v_crm, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = v_crm), 0) + 1,
          b.tieu_de, b.mo_ta, b.han_chot, b.uu_tien, public.toi(), v_dt, v_nv,
          (select id from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong))
  returning id into v_id;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_ban_ghi, v_id, 'chuyen_cong_ty', null, 'tom_tat');
  perform set_config('app.ly_do', 'Chuyển cho ' || dich.ten, true);
  update public.ban_ghi set buoc_id = v_thang, cap_nhat_luc = now(), ket_thuc_luc = now() where id = p_ban_ghi;
  -- tin sau của khách vào thẳng thẻ CRM, người của công ty nhận trả lời được
  update public.kh_hoi_thoai set ban_ghi_id = v_id where ban_ghi_id = p_ban_ghi;
  -- báo người được giao; chưa giao ai thì báo quản lý công ty nhận
  perform public.gui_thong_bao(b.he_sinh_thai_id, x, 'Lead mới từ Marketing: ' || left(b.tieu_de, 200), v_id)
  from (select v_nv x where v_nv is not null union select y from public.nguoi_theo_vai(p_cong_ty, 'quan_tri') y where v_nv is null) s;
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.luong_den(p_bg uuid, p_pb uuid, p_canh jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  b public.ban_ghi; v_dt jsonb; n jsonb; ch jsonb := coalesce(p_canh -> 'cau_hinh', '{}'); nch jsonb;
  v_sau int := coalesce(nullif(current_setting('app.luong_sau', true), ''), '0')::int;
  v_ct uuid; m public.module; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_giao text;
  v_nhanh jsonb; v_cong text; v_nd text; v_ds uuid[]; v_luc timestamptz; v_so int; v_doi text[] := '{}';
  v_uu text; v_han date;
begin
  if v_sau >= 50 then raise exception 'Quy trình lặp quá nhiều bước trong một lần chuyển — kiểm tra lại các đường nối vòng'; end if;
  perform set_config('app.luong_sau', (v_sau + 1)::text, true);
  select * into b from public.ban_ghi where id = p_bg;
  select do_thi into v_dt from public.luong_phien_ban where id = p_pb;
  select x into n from jsonb_array_elements(v_dt -> 'nut') x where x ->> 'id' = p_canh ->> 'den';
  if n is null then return; end if;
  nch := coalesce(n -> 'cau_hinh', '{}');

  if n ->> 'loai' = 'module' then
    if exists (select 1 from public.ban_ghi_lien_ket where nguon_id = b.id and canh_id = p_canh ->> 'id') then
      perform public.luong_ghi(b.id, p_pb, n, 'bo_qua', 'Đã bàn giao ở lần trước — không tạo trùng');
      return;
    end if;
    v_ct := case when ch ->> 'cong_ty_dich' ~ '^[0-9a-f-]{36}$' then (ch ->> 'cong_ty_dich')::uuid else b.cong_ty_id end;
    -- shortcut: "người bàn giao chọn lúc chuyển" chưa có màn chọn → tạm giao cùng công ty; làm khi có nhu cầu bàn giao liên công ty
    if not exists (select 1 from public.cong_ty where id = v_ct and he_sinh_thai_id = b.he_sinh_thai_id) then
      raise exception 'Quy trình bàn giao sang công ty không thuộc hệ sinh thái';
    end if;
    select * into m from public.module where id = (n ->> 'module_id')::uuid and he_sinh_thai_id = b.he_sinh_thai_id and dang_hoat_dong;
    if not found then raise exception 'Quy trình trỏ tới module đã ngừng — sửa và phát hành lại quy trình'; end if;
    if not exists (select 1 from public.cong_ty_module where cong_ty_id = v_ct and module_id = m.id) then
      raise exception 'Quy trình bàn giao sang "%" nhưng công ty % chưa dùng module này', m.ten, (select ten from public.cong_ty where id = v_ct);
    end if;
    v_giao := coalesce(ch ->> 'giao_cho', 'nguoi_phu_trach_nguon');
    v_pt := case when v_giao like 'vai_tro:%' then public.luong_nguoi_it_viec(v_ct, substr(v_giao, 9), m.id) else b.phu_trach_id end;
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    if not found then v_pt := null; end if; -- người nhận không làm ở công ty đích → để "chưa giao"
    v_buoc := public.buoc_bat_dau(m.id, v_ct, tv.khu_vuc_id);   -- 110: pipeline theo công ty đích + khu vực người nhận
    perform pg_advisory_xact_lock(hashtext(v_ct::text || m.id::text));
    insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                                han_chot, uu_tien, nguoi_tao, luong_phien_ban_id, luong_nut)
    values (b.he_sinh_thai_id, v_ct, m.id, v_buoc,
            coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = m.id), 0) + 1,
            b.tieu_de, b.mo_ta, v_pt, tv.phong_ban_id, tv.khu_vuc_id, b.han_chot, b.uu_tien, coalesce(public.toi(), b.nguoi_tao), p_pb, n ->> 'id')
    returning id, so into v_id, v_so;
    insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
    values (b.id, v_id, p_canh ->> 'id', p_pb, coalesce(nullif(ch ->> 'nguon_duoc_xem', ''), 'tom_tat'));
    perform public.gui_thong_bao(b.he_sinh_thai_id, v_pt,
      'Bạn được giao ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — bàn giao từ ' || public.nhan_ban_ghi(b), v_id);
    perform public.luong_ghi(b.id, p_pb, n, 'xong', 'Bàn giao sang ' || m.ten || ' #' || v_so || ', giao '
      || coalesce((select ho_ten from public.nhan_vien where id = v_pt), 'chưa có người'));

  elsif n ->> 'loai' = 'duyet' then
    insert into public.luong_cho_duyet (he_sinh_thai_id, cong_ty_id, ban_ghi_id, luong_phien_ban_id, nut_id, vai_tro)
    values (b.he_sinh_thai_id, b.cong_ty_id, b.id, p_pb, n ->> 'id', nch ->> 'vai_tro')
    on conflict (ban_ghi_id, luong_phien_ban_id, nut_id) do nothing
    returning id into v_id;
    if v_id is not null then
      perform public.gui_thong_bao(b.he_sinh_thai_id, x, 'Cần bạn duyệt: ' || public.nhan_ban_ghi(b), b.id)
      from public.nguoi_theo_vai(b.cong_ty_id, nch ->> 'vai_tro') x;
      perform public.luong_ghi(b.id, p_pb, n, 'cho', 'Chờ '
        || coalesce((select ten from public.vai_tro v where v.he_sinh_thai_id = b.he_sinh_thai_id and v.ma = nch ->> 'vai_tro'), nch ->> 'vai_tro') || ' duyệt');
    else
      perform public.luong_ghi(b.id, p_pb, n, 'bo_qua', 'Đã có yêu cầu duyệt từ trước');
    end if;

  elsif n ->> 'loai' = 'thong_bao' then
    v_nd := coalesce(nullif(trim(nch ->> 'noi_dung'), ''), 'Cập nhật quy trình') || ' — ' || public.nhan_ban_ghi(b);
    v_ds := case when nch ->> 'gui_cho' like 'vai_tro:%'
                 then array(select public.nguoi_theo_vai(b.cong_ty_id, substr(nch ->> 'gui_cho', 9)))
                 else array_remove(array[b.phu_trach_id], null) end;
    perform public.gui_thong_bao(b.he_sinh_thai_id, x, v_nd, b.id) from unnest(v_ds) x;
    if coalesce((nch ->> 'kenh_email')::boolean, false) and cardinality(v_ds) > 0 then
      insert into public.luong_viec (he_sinh_thai_id, ban_ghi_id, luong_phien_ban_id, nut_id, loai, du_lieu)
      -- email ra hộp thư ngoài chỉ mang mã việc, không tiêu đề: người nhận theo vai trò chưa chắc có quyền xem việc (mở link phải đăng nhập)
      values (b.he_sinh_thai_id, b.id, p_pb, n ->> 'id', 'email', jsonb_build_object('nguoi', to_jsonb(v_ds), 'noi_dung',
        coalesce(nullif(trim(nch ->> 'noi_dung'), ''), 'Cập nhật quy trình') || ' — ['
        || (select md.ten from public.module md where md.id = b.module_id) || ' #' || b.so || ']'));
    end if;
    perform public.luong_ghi(b.id, p_pb, n, 'xong', 'Báo ' || cardinality(v_ds) || ' người'
      || case when coalesce((nch ->> 'kenh_email')::boolean, false) and cardinality(v_ds) > 0 then ' (kèm email, đang gửi)' else '' end);
    perform public.luong_di_tiep(b.id, p_pb, n ->> 'id', 'ra');

  elsif n ->> 'loai' = 're_nhanh' then
    v_cong := 'con_lai';
    for v_nhanh in select x from jsonb_array_elements(coalesce(nch -> 'nhanh', '[]')) x loop
      if public.luong_nhanh_khop(b, v_nhanh) then v_cong := v_nhanh ->> 'id'; exit; end if;
    end loop;
    perform public.luong_ghi(b.id, p_pb, n, 'xong', case when v_cong = 'con_lai' then 'Không khớp điều kiện nào → Còn lại'
      else 'Khớp nhánh ' || (select o from jsonb_array_elements(nch -> 'nhanh') with ordinality e(x, o) where x ->> 'id' = v_cong) end);
    perform public.luong_di_tiep(b.id, p_pb, n ->> 'id', v_cong);

  elsif n ->> 'loai' = 'cho' then
    if nch ->> 'kieu' = 'truoc_han' then
      if b.han_chot is null then
        perform public.luong_ghi(b.id, p_pb, n, 'bo_qua', 'Việc chưa có hạn chót — không hẹn được');
        return;
      end if;
      v_luc := ((b.han_chot - coalesce((nch ->> 'so')::int, 1)) + time '08:00') at time zone 'Asia/Ho_Chi_Minh';
    else
      v_luc := now() + make_interval(mins => coalesce((nch ->> 'so')::int, 1)
        * case nch ->> 'don_vi' when 'phut' then 1 when 'gio' then 60 else 1440 end);
    end if;
    insert into public.luong_viec (he_sinh_thai_id, ban_ghi_id, luong_phien_ban_id, nut_id, loai, du_lieu, chay_luc)
    values (b.he_sinh_thai_id, b.id, p_pb, n ->> 'id', 'cho',
            jsonb_build_object('bo_neu_ket_thuc', coalesce((nch ->> 'bo_neu_ket_thuc')::boolean, true)), greatest(v_luc, now()))
    on conflict (ban_ghi_id, luong_phien_ban_id, nut_id) where loai = 'cho' and trang_thai = 'cho' do nothing
    returning id into v_id;
    perform public.luong_ghi(b.id, p_pb, n, case when v_id is null then 'bo_qua' else 'cho' end,
      case when v_id is null then 'Đang chờ từ lần trước' else 'Chờ tới ' || to_char(greatest(v_luc, now()) at time zone 'Asia/Ho_Chi_Minh', 'HH24:MI DD/MM/YYYY') end);

  elsif n ->> 'loai' = 'cap_nhat' then
    v_uu := nullif(nch ->> 'uu_tien', '');
    v_han := case when nch ->> 'han_chot_sau' ~ '^\d+$' then (now() at time zone 'Asia/Ho_Chi_Minh')::date + (nch ->> 'han_chot_sau')::int end;
    v_pt := case when nch ->> 'giao_cho' like 'vai_tro:%' then public.luong_nguoi_it_viec(b.cong_ty_id, substr(nch ->> 'giao_cho', 9), b.module_id) end;
    if v_uu in ('thap', 'thuong', 'cao') and v_uu is distinct from b.uu_tien then v_doi := v_doi || ('ưu tiên ' || v_uu); else v_uu := null; end if;
    if v_han is not null and v_han is distinct from b.han_chot then v_doi := v_doi || ('hạn ' || to_char(v_han, 'DD/MM/YYYY')); else v_han := null; end if;
    if v_pt is not null and v_pt is distinct from b.phu_trach_id then
      v_doi := v_doi || ('giao ' || (select ho_ten from public.nhan_vien where id = v_pt));
    else v_pt := null; end if;
    if cardinality(v_doi) > 0 then
      update public.ban_ghi set uu_tien = coalesce(v_uu, uu_tien), han_chot = coalesce(v_han, han_chot),
        phu_trach_id = coalesce(v_pt, phu_trach_id), cap_nhat_luc = now()
      where id = b.id;
      if v_pt is not null then
        perform public.gui_thong_bao(b.he_sinh_thai_id, v_pt, 'Bạn được giao ' || public.nhan_ban_ghi(b) || ' (quy trình tự giao)', b.id);
      end if;
    end if;
    perform public.luong_ghi(b.id, p_pb, n, case when cardinality(v_doi) > 0 then 'xong' else 'bo_qua' end,
      case when cardinality(v_doi) > 0 then 'Đổi ' || array_to_string(v_doi, ', ')
           else 'Không có gì cần đổi (giá trị đã đúng, hoặc không ai giữ vai trò cần giao)' end);
    perform public.luong_di_tiep(b.id, p_pb, n ->> 'id', 'ra');
  end if;
end $function$;

CREATE OR REPLACE FUNCTION public.chuyen_buoc(p_id uuid, p_buoc uuid, p_ly_do text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.module_buoc; t public.module_buoc; v_loai_cu text;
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

CREATE OR REPLACE FUNCTION public.kpi_ghi_tu_nhat_ky(k nhat_ky)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  insert into public.kpi_so_diem (nhat_ky_id, su_kien, cong_ty_id, module_id, ban_ghi_id, buoc_id, nhan_vien_id, khu_vuc_id, diem, luc)
  select k.id, q.su_kien, (k.sau ->> 'cong_ty_id')::uuid, q.module_id, (k.sau ->> 'id')::uuid, q.buoc_id,
         (k.sau ->> 'phu_trach_id')::uuid, (k.sau ->> 'khu_vuc_id')::uuid, q.diem, k.luc
  from public.kpi_quy_tac q
  left join public.module_buoc moi on moi.id = (k.sau ->> 'buoc_id')::uuid
  left join public.module_buoc cu on cu.id = (k.truoc ->> 'buoc_id')::uuid
  where q.module_id = (k.sau ->> 'module_id')::uuid and q.dang_dung
    and k.sau ->> 'phu_trach_id' is not null
    and case q.su_kien
      when 'the_moi' then k.hanh_dong = 'INSERT'
      -- 110: so theo ma_chuan — vào bước cùng mã ở pipeline khu vực khác cũng tính; chỉ đổi pipeline (cùng mã) thì không
      when 'vao_buoc' then moi.ma_chuan = (select x.ma_chuan from public.module_buoc x where x.id = q.buoc_id and x.module_id = q.module_id)
        and cu.ma_chuan is distinct from moi.ma_chuan
      when 'chuyen_deal' then k.sau ->> 'chuyen_deal_luc' is not null and k.truoc ->> 'chuyen_deal_luc' is null
      when 'chuyen_khach' then k.sau ->> 'chuyen_khach_luc' is not null and k.truoc ->> 'chuyen_khach_luc' is null
      when 'chot' then moi.loai = 'thang' and cu.loai is distinct from 'thang'   -- đi giữa hai cột 'thang' (Chốt → Khách mới) không chốt lần hai
      when 'thua' then moi.loai = 'huy' and cu.loai is distinct from 'huy'
    end
  on conflict do nothing;
$function$;

-- ═════════════ 5. Luồng: cổng so theo ma_chuan ═════════════
-- cạnh vẫn lưu id bước (không sửa đồ thị đã phát hành); bước cùng module cùng mã ở pipeline khác cũng khớp cổng
create or replace function public.luong_di_tiep(p_bg uuid, p_pb uuid, p_nut text, p_cong text)
 returns void language plpgsql security definer set search_path = '' as $$
declare v_dt jsonb; v_canh jsonb; v_cung text[] := array[p_cong];
begin
  if p_cong ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    v_cung := v_cung || array(select x.id::text from public.module_buoc x join public.module_buoc y on y.module_id = x.module_id and y.ma_chuan = x.ma_chuan
                               where y.id = p_cong::uuid);
  end if;
  select do_thi into v_dt from public.luong_phien_ban where id = p_pb;
  for v_canh in select c from jsonb_array_elements(coalesce(v_dt -> 'canh', '[]')) c
                where c ->> 'tu' = p_nut and c ->> 'tu_cong' = any(v_cung) loop
    perform public.luong_den(p_bg, p_pb, v_canh);
  end loop;
end $$;

create or replace function public.luong_khi_vao_buoc()
 returns trigger language plpgsql security definer set search_path = '' as $$
declare v_pb uuid := new.luong_phien_ban_id; v_nut text := new.luong_nut; v_cung text[];
begin
  -- chỉ đổi pipeline (đổi khu vực, tạo pipeline riêng): bước mới cùng mã bước cũ → không chạy lại luồng
  if tg_op = 'UPDATE' and old.buoc_id is distinct from new.buoc_id
     and (select ma_chuan from public.module_buoc where id = old.buoc_id) = (select ma_chuan from public.module_buoc where id = new.buoc_id) then
    return null;
  end if;
  if v_pb is null then
    v_cung := array(select x.id::text from public.module_buoc x join public.module_buoc y on y.module_id = x.module_id and y.ma_chuan = x.ma_chuan
                    where y.id = new.buoc_id);
    select pb.id, n ->> 'id' into v_pb, v_nut
    from public.luong l
    join lateral (select * from public.luong_phien_ban p where p.luong_id = l.id order by p.so desc limit 1) pb on true
    cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n
    where l.he_sinh_thai_id = new.he_sinh_thai_id and l.dang_hoat_dong
      and n ->> 'loai' = 'module' and n ->> 'module_id' = new.module_id::text
      and exists (select 1 from jsonb_array_elements(pb.do_thi -> 'canh') c where c ->> 'tu' = n ->> 'id' and c ->> 'tu_cong' = any(v_cung))
    order by l.tao_luc, n ->> 'id'
    limit 1;
    if v_pb is null then return null; end if;
    update public.ban_ghi set luong_phien_ban_id = v_pb, luong_nut = v_nut where id = new.id;
  end if;
  perform public.luong_di_tiep(new.id, v_pb, v_nut, new.buoc_id::text);
  return null;
end $$;

-- ═════════════ 6. Lưu giai đoạn của MỘT pipeline (luật 056 giữ nguyên, thêm ma_chuan) ═════════════
create function public.luu_buoc_pipeline(p_pipeline uuid, p_buoc jsonb) returns void
language plpgsql security definer set search_path = '' as $$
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
end $$;

-- luu_module: như trước, giai đoạn là của pipeline MẶC ĐỊNH
create or replace function public.luu_module(p_hst uuid, p_id uuid, p_ten text, p_mo_ta text, p_mau text, p_buoc jsonb, p_dang_hoat_dong boolean default true)
 returns uuid language plpgsql security definer set search_path = '' as $$
declare v_id uuid := p_id; v_pl uuid;
begin
  perform public.kiem_quan_tri_hst(p_hst);
  if jsonb_typeof(p_buoc) <> 'array' or jsonb_array_length(p_buoc) = 0 then raise exception 'Module cần ít nhất một giai đoạn'; end if;
  if v_id is null then
    insert into public.module (he_sinh_thai_id, ma, ten, mo_ta, mau)
    values (p_hst, 'm_' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 10), p_ten, p_mo_ta, coalesce(p_mau, 'xanh'))
    returning id into v_id;
  else
    update public.module set ten = p_ten, mo_ta = p_mo_ta, mau = coalesce(p_mau, mau), dang_hoat_dong = p_dang_hoat_dong
    where id = v_id and he_sinh_thai_id = p_hst;
    if not found then raise exception 'Không có module này'; end if;
  end if;
  select id into v_pl from public.module_pipeline where module_id = v_id and cong_ty_id is null and khu_vuc_id is null;
  if v_pl is null then
    insert into public.module_pipeline (module_id, he_sinh_thai_id, ten) values (v_id, p_hst, 'Mặc định') returning id into v_pl;
  end if;
  perform public.luu_buoc_pipeline(v_pl, p_buoc);
  return v_id;
end $$;

-- ═════════════ 7. Tạo / sửa pipeline riêng (quản trị HST) ═════════════
create function public.tao_pipeline(p_module uuid, p_cong_ty uuid, p_khu_vuc uuid, p_ten text) returns uuid
language plpgsql security definer set search_path = '' as $$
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
end $$;

create function public.luu_pipeline(p_pipeline uuid, p_ten text, p_buoc jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare pl public.module_pipeline;
begin
  select * into pl from public.module_pipeline where id = p_pipeline;
  if not found then raise exception 'Không có pipeline này'; end if;
  perform public.kiem_quan_tri_hst(pl.he_sinh_thai_id);
  if nullif(trim(p_ten), '') is not null then update public.module_pipeline set ten = left(trim(p_ten), 120) where id = p_pipeline; end if;
  perform public.luu_buoc_pipeline(p_pipeline, p_buoc);
end $$;

revoke execute on function public.module_buoc_dien_pipeline(), public.ban_ghi_dung_pipeline(), public.luu_buoc_pipeline(uuid, jsonb)
  from public, anon, authenticated;
revoke execute on function public.tao_pipeline(uuid, uuid, uuid, text), public.luu_pipeline(uuid, text, jsonb) from public, anon;
grant execute on function public.tao_pipeline(uuid, uuid, uuid, text), public.luu_pipeline(uuid, text, jsonb) to authenticated;

insert into public.schema_migrations (ten) values ('110_pipeline_khu_vuc');
commit;
