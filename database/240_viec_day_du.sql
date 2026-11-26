-- 240: KHỐI VIỆC NGANG TAB "CÔNG VIỆC" QLCV1 (CRMTasksTab) — thân hàm dựng lại từ bản đang chạy trên DB dev (sau 237).
--   1. Hộp việc chặn: viec_chan(thẻ, giai đoạn đích) đọc các việc đang chặn lần chuyển đó (cùng điều kiện chuyen_buoc 180, không đổi chuyen_buoc).
--   2. Minh chứng: ban_ghi_viec.can_minh_chung / ket_qua; mẫu có can_minh_chung (sinh_viec_tu_mau chép sang). Việc cần minh chứng chỉ tích xong
--      khi có tệp gắn việc (ban_ghi_tep.viec_id) hoặc ghi chú kết quả. danh_gia 'du' | 'chua_du' cho việc đã xong — người phụ trách thẻ / người giám sát (giám sát không tự chấm việc mình làm / cùng làm).
--   3. Hạn có giờ: han_gio (việc + mẫu). nhac_han_crm ghi giờ trong lời nhắc.
--   4. Người giám sát: giam_sat_id — vào "tham gia" của thẻ, nhận thông báo khi việc được tích xong.
--   5. Nhiều người cùng làm: ban_ghi_viec_nguoi; mẫu có nguoi_cung_lam (mảng). Người cùng làm vào "tham gia", thấy ở Việc của tôi,
--      nhận thông báo giao việc (bao_giao_viec_nguoi + bao_giao_viec khi việc chờ tới lượt / tới giai đoạn) và nhắc hạn.
--   6. Hạn tuần tự: module_viec_bo.tuan_tu. Bộ tuần tự: trong mỗi giai đoạn chỉ việc đầu tiên chưa xong có hạn; việc sau ở trạng thái
--      cho_luot (không hạn, không báo, không vào Việc của tôi) tới khi việc trước xong → hạn = hôm nay + han_ngay của mẫu, báo người làm (mo_luot_viec).
--      Tắt tuần tự ở bộ, hoặc xoá việc đang tới lượt → việc chờ lượt mở ngay (xoa_viec_ban_ghi gọi mo_luot_viec). Mẫu không có hạn ngày thì không lưu giờ hạn.
--   7. thu_tu + xep_viec: kéo thả sắp xếp việc trong một nhóm (quyền sửa thẻ).
--   8. Mục checklist có thêm nguoi_id, ghi_chu (giữ dạng jsonb {ten, xong}). 9. luu_viec_ban_ghi khoi_phuc_checklist: thêm lại mục mẫu đã xoá.
--   11. Mẫu việc: han_gio, nguoi_cung_lam, can_minh_chung, uu_tien.
--   Hoàn tác: 240_viec_day_du_rollback.sql.
begin;

-- ── Cột / bảng ──
alter table public.ban_ghi_viec
  add column han_gio time,
  add column giam_sat_id uuid references public.nhan_vien(id) on delete set null,
  add column can_minh_chung boolean not null default false,
  add column ket_qua text check (length(ket_qua) <= 2000),
  add column danh_gia text check (danh_gia in ('du', 'chua_du')),
  add column thu_tu int,
  add column cho_luot boolean not null default false;

alter table public.module_viec_mau
  add column han_gio time,
  add column nguoi_cung_lam uuid[] not null default '{}' check (cardinality(nguoi_cung_lam) <= 20),
  add column can_minh_chung boolean not null default false,
  add column uu_tien text not null default 'thuong' check (uu_tien in ('thap', 'thuong', 'cao'));

alter table public.module_viec_bo add column tuan_tu boolean not null default false;

alter table public.ban_ghi_tep add column viec_id uuid references public.ban_ghi_viec(id) on delete set null;
create index ban_ghi_tep_viec on public.ban_ghi_tep (viec_id) where viec_id is not null;

create table public.ban_ghi_viec_nguoi (
  id uuid primary key default gen_random_uuid(),   -- khoá riêng: nhac_da_gui đánh dấu nhắc hạn theo dòng này
  viec_id uuid not null references public.ban_ghi_viec(id) on delete cascade,
  nhan_vien_id uuid not null references public.nhan_vien(id) on delete cascade,
  unique (viec_id, nhan_vien_id)
);
create index ban_ghi_viec_nguoi_nv on public.ban_ghi_viec_nguoi (nhan_vien_id);
alter table public.ban_ghi_viec_nguoi enable row level security;
create policy doc on public.ban_ghi_viec_nguoi for select to authenticated
  using (exists (select 1 from public.ban_ghi_viec v where v.id = viec_id and public.co_quyen_ban_ghi(v.ban_ghi_id, 'xem')));
revoke all on public.ban_ghi_viec_nguoi from anon, authenticated;
grant select on public.ban_ghi_viec_nguoi to authenticated;

-- ── Hạn tuần tự: mở lượt cho việc đứng đầu mỗi (bộ, giai đoạn) ──
create function public.mo_luot_viec(p_ban_ghi uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  -- việc chờ lượt được mở khi: đứng đầu (theo thu_tu rồi thứ tự sinh) trong số việc chưa xong cùng bộ + giai đoạn;
  -- hoặc bộ không còn tuần tự / mẫu đã bị xoá (không để việc kẹt chờ mãi). Trigger bao_giao_viec báo người làm.
  update public.ban_ghi_viec v set cho_luot = false,
    han = coalesce(v.han, v_nay + (select m.han_ngay from public.module_viec_mau m where m.id = v.mau_id))
  where v.ban_ghi_id = p_ban_ghi and v.cho_luot and v.xong_luc is null and not v.cho_giai_doan
    and (not exists (select 1 from public.module_viec_mau m join public.module_viec_bo x on x.id = m.bo_id where m.id = v.mau_id and x.tuan_tu)
      or v.id in (select distinct on (m.bo_id, w.ma_chuan) w.id
                  from public.ban_ghi_viec w join public.module_viec_mau m on m.id = w.mau_id
                  where w.ban_ghi_id = p_ban_ghi and w.xong_luc is null and not w.cho_giai_doan
                  order by m.bo_id, w.ma_chuan, w.thu_tu nulls last, w.tao_luc));
end $$;
revoke all on function public.mo_luot_viec(uuid) from public, anon, authenticated;

-- ── Thông báo giao việc (187): thêm hạn giờ; việc chờ lượt không báo; việc vừa tới lượt / tới giai đoạn báo cả người cùng làm ──
create or replace function public.bao_giao_viec() returns trigger
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_toi uuid := public.toi(); v_moi boolean; v_nd text;
begin
  if new.xong_luc is not null or new.cho_giai_doan or new.cho_luot then return null; end if;
  v_moi := tg_op = 'UPDATE' and (old.cho_giai_doan or old.cho_luot);
  if not v_moi and (new.nguoi_lam_id is null or new.nguoi_lam_id is not distinct from v_toi
     or (tg_op = 'UPDATE' and new.nguoi_lam_id is not distinct from old.nguoi_lam_id)) then return null; end if;
  select * into b from public.ban_ghi where id = new.ban_ghi_id;
  v_nd := 'Bạn có việc mới: ' || new.tieu_de
    || coalesce(' (hạn ' || to_char(new.han, 'DD/MM/YYYY') || coalesce(' ' || to_char(new.han_gio, 'HH24:MI'), '') || ')', '')
    || ' — ' || public.nhan_ban_ghi(b);
  if new.nguoi_lam_id is not null and new.nguoi_lam_id is distinct from v_toi
     and (tg_op = 'INSERT' or v_moi or new.nguoi_lam_id is distinct from old.nguoi_lam_id) then
    perform public.gui_thong_bao(b.he_sinh_thai_id, new.nguoi_lam_id, v_nd, b.id);
  end if;
  if v_moi then
    perform public.gui_thong_bao(b.he_sinh_thai_id, n.nhan_vien_id, v_nd, b.id)
    from public.ban_ghi_viec_nguoi n
    where n.viec_id = new.id and n.nhan_vien_id is distinct from v_toi and n.nhan_vien_id is distinct from new.nguoi_lam_id;
  end if;
  return null;
end $$;
drop trigger bao_giao_viec on public.ban_ghi_viec;
create trigger bao_giao_viec after insert or update of nguoi_lam_id, cho_giai_doan, cho_luot on public.ban_ghi_viec
  for each row execute function public.bao_giao_viec();

create function public.bao_giao_viec_nguoi() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v public.ban_ghi_viec; b public.ban_ghi;
begin
  if new.nhan_vien_id is not distinct from public.toi() then return null; end if;
  select * into v from public.ban_ghi_viec where id = new.viec_id;
  if v.xong_luc is not null or v.cho_giai_doan or v.cho_luot then return null; end if;   -- tới giai đoạn / tới lượt thì bao_giao_viec báo
  select * into b from public.ban_ghi where id = v.ban_ghi_id;
  perform public.gui_thong_bao(b.he_sinh_thai_id, new.nhan_vien_id, 'Bạn được thêm cùng làm việc: ' || v.tieu_de
    || coalesce(' (hạn ' || to_char(v.han, 'DD/MM/YYYY') || coalesce(' ' || to_char(v.han_gio, 'HH24:MI'), '') || ')', '')
    || ' — ' || public.nhan_ban_ghi(b), b.id);
  return null;
end $$;
revoke all on function public.bao_giao_viec_nguoi() from public, anon, authenticated;
create trigger bao_giao_viec_nguoi after insert on public.ban_ghi_viec_nguoi for each row execute function public.bao_giao_viec_nguoi();

-- ── Lưu việc (061 → 180 → 215): thêm giờ hạn, giám sát, minh chứng, đánh giá, người cùng làm, checklist chi tiết, khôi phục checklist ──
create or replace function public.luu_viec_ban_ghi(p_ban_ghi uuid, p_id uuid, p_du_lieu jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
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
end $$;

-- ── Xoá việc (061): xoá việc đang tới lượt của bộ tuần tự thì việc kế tiếp mở luôn (không kẹt chờ) ──
create or replace function public.xoa_viec_ban_ghi(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_the uuid;
begin
  select ban_ghi_id into v_the from public.ban_ghi_viec where id = p_id;
  if v_the is null or not public.co_quyen_ban_ghi(v_the, 'sua') then raise exception 'Không có quyền xoá việc này' using errcode = '42501'; end if;
  delete from public.ban_ghi_viec where id = p_id;
  perform public.mo_luot_viec(v_the);
end $$;

-- ── Danh sách việc của thẻ: thêm trường mới; việc đã được xếp tay (thu_tu) đứng theo thứ tự đã xếp ──
create or replace function public.ds_viec_ban_ghi(p_ban_ghi uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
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
end $$;

-- ── Việc đang chặn một lần chuyển giai đoạn: cùng điều kiện chuyen_buoc (180) — để mở hộp việc chặn ──
create function public.viec_chan(p_ban_ghi uuid, p_buoc uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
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
end $$;
revoke all on function public.viec_chan(uuid, uuid) from public, anon;
grant execute on function public.viec_chan(uuid, uuid) to authenticated;

-- ── Sắp xếp việc (kéo thả trong một nhóm): thu_tu = vị trí trong danh sách gửi lên ──
create function public.xep_viec(p_ban_ghi uuid, p_ids uuid[]) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  if coalesce(cardinality(p_ids), 0) = 0 or cardinality(p_ids) > 200 then raise exception 'Danh sách việc không hợp lệ'; end if;
  if exists (select 1 from unnest(p_ids) i where not exists (select 1 from public.ban_ghi_viec v where v.id = i and v.ban_ghi_id = p_ban_ghi)) then
    raise exception 'Việc không thuộc thẻ này';
  end if;
  update public.ban_ghi_viec v set thu_tu = x.n from unnest(p_ids) with ordinality x(id, n) where v.id = x.id and v.ban_ghi_id = p_ban_ghi;
end $$;
revoke all on function public.xep_viec(uuid, uuid[]) from public, anon;
grant execute on function public.xep_viec(uuid, uuid[]) to authenticated;

-- ── Sinh việc từ mẫu (235 → 236 → 237): chép giờ hạn / ưu tiên / minh chứng / người cùng làm; bộ tuần tự chỉ việc đầu có hạn ──
create or replace function public.sinh_viec_tu_mau(p_ban_ghi uuid)
returns integer language plpgsql security definer set search_path = '' as $$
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
end $$;

-- ── Việc của tôi (189 → 235): thêm việc tôi cùng làm; bỏ việc chờ lượt; giờ hạn ──
create or replace function public.viec_cua_toi(p_cong_ty uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object(
      'id', x.id, 'tieu_de', x.tieu_de, 'han', x.han, 'han_gio', to_char(x.han_gio, 'HH24:MI'), 'mo_ta', x.mo_ta, 'checklist', x.checklist,
      'ban_ghi_id', x.ban_ghi_id, 'so', x.so, 'the', x.the, 'module_ma', x.module_ma, 'module', x.module, 'buoc', x.buoc, 'cung_lam', x.cung_lam)
      order by x.han nulls last, x.han_gio nulls last, x.tao_luc), '[]')
    from (
      select v.id, v.tieu_de, v.han, v.han_gio, v.mo_ta, v.checklist, v.tao_luc, b.id as ban_ghi_id, b.so, b.tieu_de as the,
             m.ma as module_ma, m.ten as module, mb.ten as buoc, v.nguoi_lam_id is distinct from public.toi() as cung_lam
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
end $$;

-- ── Nhắc hạn (185): thêm người cùng làm (đánh dấu theo dòng ban_ghi_viec_nguoi), giờ hạn trong lời nhắc ──
create or replace function public.nhac_han_crm()
returns integer language plpgsql security definer set search_path = '' as $$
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
end $$;

-- ── Tệp theo việc: them_tep_ban_ghi nhận việc (của chính thẻ); ds_tep_ban_ghi trả việc gắn tệp ──
drop function public.them_tep_ban_ghi(uuid, text, text, text, text);
create function public.them_tep_ban_ghi(p_ban_ghi uuid, p_duong text, p_ten text, p_ghi_chu text default null, p_nhom text default null, p_viec uuid default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare o record; v uuid; v_loai text;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  if p_nhom is not null and p_nhom not in ('yeu_cau', 'ban_ve', 'hinh_anh', 'hop_dong', 'so_do', 'khac') then raise exception 'Nhóm tệp không hợp lệ'; end if;
  if p_viec is not null and not exists (select 1 from public.ban_ghi_viec where id = p_viec and ban_ghi_id = p_ban_ghi) then
    raise exception 'Việc không thuộc thẻ này';
  end if;
  -- tệp phải nằm trong thư mục của thẻ, do chính mình tải lên
  select name, metadata into o from storage.objects
  where bucket_id = 'ban_ghi' and name = p_duong and public.the_cua_tep(name) = p_ban_ghi
    and (owner = auth.uid() or owner_id = auth.uid()::text);
  if not found then raise exception 'Tệp không hợp lệ'; end if;
  if (select count(*) from public.ban_ghi_tep where ban_ghi_id = p_ban_ghi) >= 200 then raise exception 'Mỗi thẻ tối đa 200 tệp'; end if;
  v_loai := coalesce(o.metadata ->> 'mimetype', 'application/octet-stream');
  insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co, ghi_chu, tao_boi, nhom, viec_id)
  values (p_ban_ghi, o.name, left(coalesce(nullif(trim(p_ten), ''), storage.filename(o.name)), 200),
    v_loai, coalesce((o.metadata ->> 'size')::bigint, 0),
    nullif(trim(left(p_ghi_chu, 1000)), ''), public.toi(),
    coalesce(p_nhom, case when o.name ~* '\.(dwg|dxf)$' then 'ban_ve' when v_loai like 'image/%' then 'hinh_anh' else 'khac' end), p_viec)
  returning id into v;
  return v;
end $$;
revoke execute on function public.them_tep_ban_ghi(uuid, text, text, text, text, uuid) from public, anon;
grant execute on function public.them_tep_ban_ghi(uuid, text, text, text, text, uuid) to authenticated;

create or replace function public.ds_tep_ban_ghi(p_ban_ghi uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'duong', t.duong, 'ten', t.ten, 'loai', t.loai, 'co', t.co, 'nhom', t.nhom,
      'ghi_chu', t.ghi_chu, 'tao_boi', t.tao_boi, 'nguoi_tao', nv.ho_ten, 'tao_luc', t.tao_luc, 'viec_id', t.viec_id, 'viec', v.tieu_de) order by t.tao_luc desc), '[]')
    from public.ban_ghi_tep t left join public.nhan_vien nv on nv.id = t.tao_boi left join public.ban_ghi_viec v on v.id = t.viec_id
    where t.ban_ghi_id = p_ban_ghi);
end $$;

-- ── Mẫu việc (140 → 180 → 236): giờ hạn, người cùng làm mặc định, cần minh chứng, ưu tiên mặc định ──
create or replace function public.luu_viec_mau(p_module uuid, p_id uuid, p_du_lieu jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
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
end $$;

-- ── Bộ mẫu (236 → 237): cờ tuần tự (sửa không gửi cờ → giữ cờ cũ) ──
create or replace function public.luu_viec_bo(p_module uuid, p_id uuid, p_du_lieu jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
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
    insert into public.module_viec_bo (module_id, he_sinh_thai_id, loai, ten, mac_dinh, thu_tu, cong_ty_id, khu_vuc_id, tuan_tu)
    values (p_module, v_hst, v_loai, v_ten, v_md, (select coalesce(max(thu_tu), 0) + 1 from public.module_viec_bo where module_id = p_module and loai = v_loai), v_ct, v_kv,
      coalesce((d ->> 'tuan_tu')::boolean, false))
    returning id into v_id;
  else
    update public.module_viec_bo set ten = v_ten, mac_dinh = v_md,
      tuan_tu = case when d ? 'tuan_tu' then coalesce((d ->> 'tuan_tu')::boolean, false) else tuan_tu end
    where id = p_id;
    -- tắt tuần tự: việc đang chờ lượt của bộ này mở ngay (tính hạn, báo người làm) — không đợi lần tích xong kế tiếp
    if d ? 'tuan_tu' and not coalesce((d ->> 'tuan_tu')::boolean, false) then
      perform public.mo_luot_viec(g.ban_ghi_id) from (select distinct v.ban_ghi_id from public.ban_ghi_viec v
        join public.module_viec_mau m on m.id = v.mau_id where m.bo_id = p_id and v.cho_luot) g;
    end if;
  end if;
  return v_id;
end $$;

insert into public.schema_migrations (ten) values ('240_viec_day_du');
commit;
