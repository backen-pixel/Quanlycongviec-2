-- 130: HÀNH TRÌNH DEAL + PHÁT SINH (docs/14 #15) — bản gọn của DealModulePathStrip / DealProductionProjectsPanel / CrmPhatSinhPage QLCV1.
--   1. hanh_trinh_ban_ghi(thẻ): các thẻ đi ra từ thẻ này qua ban_ghi_lien_ket (CRM → Sản xuất → Lắp đặt…, tối đa 4 bước), mỗi thẻ: giai đoạn,
--      hạn, người phụ trách. Chỉ tóm tắt như chi_tiet_ban_ghi (023): bước nào nguon_duoc_xem = 'khong' và mình không xem được thẻ đích thì dừng.
--      KHÔNG có tiền của bên kia.
--   2. tao_the_san_xuat(deal): tạo thẻ Sản xuất từ deal CRM khi chưa có. Có quy trình đang chạy với đường vào nút Sản xuất (thẳng từ nút CRM
--      hoặc qua duyệt / thông báo / rẽ nhánh) thì chạy ĐÚNG đường đó bằng luong_den (023/025): khi deal sau này tới đó, luồng thấy liên kết
--      đã có và không tạo trùng (bấm tay = bỏ qua bước duyệt của luồng). Không có quy trình thì tạo tay (canh_id 'tay:san_xuat').
--      Cần quyền sửa deal.
--   3. module_phat_sinh_loai: loại phát sinh của module (Cài đặt CRM), như module_nguon (054): đọc thành viên HST, ghi chỉ quản trị HST.
--   4. ban_ghi_phat_sinh: phát sinh trên thẻ (loại, có phí / không phí, số tiền, ngày, ghi chú). Tiền là dữ liệu nhạy cảm: bảng KHÔNG policy,
--      chỉ qua hàm. Phát sinh CÓ PHÍ sinh một hoá đơn (chung_tu 086, một dòng "Phát sinh: …") → tự vào công nợ của deal, thu tiền như
--      hoá đơn thường. Quyền: ghi cần "sua"; có phí thêm "xem_nhay_cam" + "chot" (như lập hoá đơn 086). Đọc cần "xem"; số tiền / hoá đơn
--      chỉ trả khi có "xem_nhay_cam" (ghi nhật ký XEM). Xoá phát sinh có phí: hoá đơn chưa thu → huỷ hoá đơn; đã thu → chặn.
--   Bật khối bằng khoá "hanh_trinh", "phat_sinh" trong module.chuc_nang của CRM (đặt thẳng như 085).
--   Cần 023, 025, 054, 086. Hoàn tác: 130_hanh_trinh_phat_sinh_rollback.sql.
begin;

-- ═════════════ 1. Hành trình ═════════════
create function public.tom_tat_the(p_id uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'module', m.ten, 'module_ma', m.ma, 'cong_ty', c.ten,
           'buoc', mb.ten, 'buoc_loai', mb.loai, 'han_chot', b.han_chot, 'ket_thuc_luc', b.ket_thuc_luc,
           'qua_han', b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date,
           'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
           'mo_duoc', public.co_quyen_ban_ghi(b.id, 'xem'))
  from public.ban_ghi b join public.module m on m.id = b.module_id join public.cong_ty c on c.id = b.cong_ty_id
  left join public.module_buoc mb on mb.id = b.buoc_id
  where b.id = p_id
$$;

-- Thẻ Sản xuất cùng HST mà deal đã sinh ra (null = chưa có).
create function public.the_sx_cua_deal(p_deal uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select d.id from public.ban_ghi_lien_ket lk join public.ban_ghi d on d.id = lk.dich_id join public.module m on m.id = d.module_id
  where lk.nguon_id = p_deal and m.ma = 'san_xuat' order by lk.tao_luc limit 1
$$;

create function public.hanh_trinh_ban_ghi(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi; v_ma text;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  select ma into v_ma from public.module where id = b.module_id;
  return jsonb_build_object(
    'goc', public.tom_tat_the(p_id),
    'the', (with recursive c(id, cha, sau, duong, tao_luc) as (
        select lk.dich_id, lk.nguon_id, 1, array[p_id, lk.dich_id], lk.tao_luc from public.ban_ghi_lien_ket lk
        where lk.nguon_id = p_id and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
        union all
        select lk.dich_id, lk.nguon_id, c.sau + 1, c.duong || lk.dich_id, lk.tao_luc from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
        where c.sau < 4 and lk.dich_id <> all (c.duong) and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem')))
      select coalesce(jsonb_agg(public.tom_tat_the(x.id) || jsonb_build_object('cha_id', x.cha, 'sau', x.sau) order by x.sau, x.tao_luc), '[]')
      from (select distinct on (id) * from c order by id, sau) x),
    'tao_sx', v_ma = 'crm' and public.the_sx_cua_deal(p_id) is null and public.co_quyen_ban_ghi(p_id, 'sua')
      and not exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy')
      and exists (select 1 from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = b.cong_ty_id
                  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong));
end $$;

-- Deal CRM → thẻ Sản xuất. Trả id thẻ mới.
-- or replace: 111 (số nhỏ hơn, viết sau) đã tạo hàm này khi dựng CSDL mới; 260 drop bản 1 tham số nên schema cuối như nhau
create or replace function public.tao_the_san_xuat(p_deal uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_sx uuid; v_pb uuid; v_canh jsonb; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid;
begin
  select * into b from public.ban_ghi where id = p_deal for update;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'sua') then
    raise exception 'Cần quyền sửa deal để tạo thẻ Sản xuất' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Chỉ tạo thẻ Sản xuất từ thẻ CRM'; end if;
  if exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy') then raise exception 'Deal đã huỷ'; end if;
  if public.the_sx_cua_deal(p_deal) is not null then raise exception 'Deal này đã có thẻ Sản xuất'; end if;
  select m.id into v_sx from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = b.cong_ty_id
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong;
  if v_sx is null then raise exception 'Công ty chưa dùng module Sản xuất'; end if;

  -- Quy trình đang chạy có đường nối CRM → Sản xuất: đi đúng đường đó (bản deal đã gắn trước, rồi bản phát hành mới nhất)
  select pb.id, c into v_pb, v_canh
  from public.luong l
  join lateral (select p.* from public.luong_phien_ban p where p.luong_id = l.id
                order by (p.id = b.luong_phien_ban_id) desc, p.so desc limit 1) pb on true
  cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n1
  cross join lateral jsonb_array_elements(pb.do_thi -> 'canh') c
  cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n2
  where l.he_sinh_thai_id = b.he_sinh_thai_id and l.dang_hoat_dong
    and n1 ->> 'loai' = 'module' and n1 ->> 'module_id' = b.module_id::text
    and c ->> 'den' = n2 ->> 'id' and n2 ->> 'loai' = 'module' and n2 ->> 'module_id' = v_sx::text
    -- đường vào Sản xuất đi thẳng từ nút CRM, hoặc qua nút duyệt / thông báo / rẽ nhánh (nguồn vẫn là deal)
    and (c ->> 'tu' = n1 ->> 'id' or exists (select 1 from jsonb_array_elements(pb.do_thi -> 'nut') nt where nt ->> 'id' = c ->> 'tu' and nt ->> 'loai' <> 'module'))
  order by (pb.id = b.luong_phien_ban_id) desc, (c ->> 'tu' = n1 ->> 'id') desc, l.tao_luc
  limit 1;
  if v_canh is not null then
    perform public.luong_den(p_deal, v_pb, v_canh);
    select dich_id into v_id from public.ban_ghi_lien_ket where nguon_id = p_deal and canh_id = v_canh ->> 'id';
    return v_id;
  end if;

  select id into v_buoc from public.module_buoc where module_id = v_sx and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
  if v_buoc is null then raise exception 'Module Sản xuất chưa có giai đoạn bắt đầu'; end if;
  select * into tv from public.thanh_vien where nhan_vien_id = b.phu_trach_id and cong_ty_id = b.cong_ty_id
    and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
  if found then v_pt := b.phu_trach_id; end if;   -- người phụ trách deal đã nghỉ → "chưa giao"
  perform pg_advisory_xact_lock(hashtext(b.cong_ty_id::text || v_sx::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao, doi_tac_id)
  values (b.he_sinh_thai_id, b.cong_ty_id, v_sx, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = b.cong_ty_id and module_id = v_sx), 0) + 1,
          b.tieu_de, b.mo_ta, v_pt, tv.phong_ban_id, tv.khu_vuc_id, b.han_chot, b.uu_tien, coalesce(public.toi(), b.nguoi_tao), b.doi_tac_id)
  returning id into v_id;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_deal, v_id, 'tay:san_xuat', null, 'tom_tat');
  perform public.gui_thong_bao(b.he_sinh_thai_id, v_pt,
    'Bạn được giao ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — tạo từ ' || public.nhan_ban_ghi(b), v_id);
  return v_id;
end $$;


-- ═════════════ 2. Loại phát sinh (Cài đặt) ═════════════
create table public.module_phat_sinh_loai (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null,
  he_sinh_thai_id uuid not null,
  ten text not null check (length(trim(ten)) between 1 and 60),
  co_phi boolean not null default true,          -- mặc định khi ghi phát sinh loại này
  thu_tu int not null default 0,
  dang_dung boolean not null default true,
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id) on delete cascade
);
create unique index module_phat_sinh_loai_ten on public.module_phat_sinh_loai (module_id, lower(ten));
alter table public.module_phat_sinh_loai enable row level security;
create policy doc on public.module_phat_sinh_loai for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
revoke all on public.module_phat_sinh_loai from anon, authenticated;
grant select on public.module_phat_sinh_loai to authenticated;

-- Thay cả danh sách: {id?, ten, co_phi?, dang_dung?}; có id = sửa, không id = thêm, vắng mặt = xoá (phát sinh đã ghi giữ tên loại).
create function public.luu_module_phat_sinh_loai(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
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
    begin
      if nullif(v ->> 'id', '') is not null then
        update public.module_phat_sinh_loai set ten = trim(v ->> 'ten'), co_phi = coalesce((v ->> 'co_phi')::boolean, true),
          dang_dung = coalesce((v ->> 'dang_dung')::boolean, true), thu_tu = v_i
        where id = (v ->> 'id')::uuid and module_id = p_module returning id into v_id;
        if v_id is null then raise exception 'Loại % không thuộc module này', v_i; end if;
      else
        insert into public.module_phat_sinh_loai (module_id, he_sinh_thai_id, ten, co_phi, dang_dung, thu_tu)
        values (p_module, v_hst, trim(v ->> 'ten'), coalesce((v ->> 'co_phi')::boolean, true), coalesce((v ->> 'dang_dung')::boolean, true), v_i);
      end if;
    exception
      when unique_violation then raise exception 'Tên loại phát sinh bị trùng: %', trim(v ->> 'ten');
      when check_violation or not_null_violation then raise exception 'Loại %: cần tên (1–60 ký tự)', v_i;
    end;
  end loop;
end $$;


-- ═════════════ 3. Phát sinh trên thẻ ═════════════
create table public.ban_ghi_phat_sinh (
  id uuid primary key default gen_random_uuid(),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  loai_id uuid references public.module_phat_sinh_loai(id) on delete set null,
  loai_ten text not null,
  co_phi boolean not null,
  so_tien numeric(16, 0),
  ngay date not null default (now() at time zone 'Asia/Ho_Chi_Minh')::date,
  ghi_chu text check (length(ghi_chu) <= 1000),
  hoa_don_id uuid references public.chung_tu(id) on delete set null,
  nguoi_tao uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default now(),
  check (case when co_phi then so_tien > 0 else so_tien is null end)
);
create index ban_ghi_phat_sinh_idx on public.ban_ghi_phat_sinh (ban_ghi_id, ngay desc);
alter table public.ban_ghi_phat_sinh enable row level security;   -- không policy: chỉ qua hàm
revoke all on public.ban_ghi_phat_sinh from anon, authenticated;

-- Ghi phát sinh. p_du_lieu: {loai_id, co_phi, so_tien?, ngay?, ghi_chu?}. Có phí → hoá đơn một dòng (vào công nợ 086). Trả id phát sinh.
create function public.ghi_phat_sinh(p_ban_ghi uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; l public.module_phat_sinh_loai; v_phi boolean := coalesce((p_du_lieu ->> 'co_phi')::boolean, false);
        v_tien numeric; v_ngay date; v_gc text := nullif(trim(p_du_lieu ->> 'ghi_chu'), ''); v_so int; v_hd uuid; v_id uuid;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi for update;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Cần quyền sửa thẻ để ghi phát sinh' using errcode = '42501'; end if;
  if v_phi then perform public.kiem_quyen_tien(p_ban_ghi, 'chot'); end if;   -- có phí = lập hoá đơn
  select * into l from public.module_phat_sinh_loai where id = nullif(p_du_lieu ->> 'loai_id', '')::uuid and module_id = b.module_id and dang_dung;
  if not found then raise exception 'Chọn loại phát sinh (Cài đặt → Phát sinh)'; end if;
  begin
    v_tien := case when v_phi then (p_du_lieu ->> 'so_tien')::numeric end;
    v_ngay := coalesce((p_du_lieu ->> 'ngay')::date, (now() at time zone 'Asia/Ho_Chi_Minh')::date);
  exception when invalid_text_representation or invalid_datetime_format or datetime_field_overflow then
    raise exception 'Số tiền hoặc ngày không hợp lệ';
  end;
  if v_phi and (v_tien is null or v_tien <= 0 or v_tien >= 1e16) then raise exception 'Phát sinh có phí cần số tiền lớn hơn 0'; end if;
  if length(v_gc) > 1000 then raise exception 'Ghi chú tối đa 1000 ký tự'; end if;

  if v_phi then
    perform pg_advisory_xact_lock(hashtext('chung_tu:' || b.cong_ty_id::text || 'hoa_don'));   -- cùng khoá đánh số với tao_chung_tu (086)
    v_so := coalesce((select max(so) from public.chung_tu where cong_ty_id = b.cong_ty_id and loai = 'hoa_don'), 0) + 1;
    insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, ngay, ghi_chu,
                                 tong_truoc_thue, tien_thue, tong_tien, nguoi_tao)
    values (b.he_sinh_thai_id, b.cong_ty_id, b.id, 'hoa_don', v_so, 'chua_thu', v_ngay, left('Phát sinh: ' || l.ten || coalesce(' — ' || v_gc, ''), 2000),
            v_tien, 0, v_tien, public.toi())
    returning id into v_hd;
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, ten, don_vi, so_luong, don_gia, chiet_khau, thue)
    values (v_hd, 1, 'Phát sinh: ' || l.ten, 'lần', 1, v_tien, 0, 0);
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'chung_tu', v_hd::text, 'INSERT', jsonb_build_object('loai', 'hoa_don', 'ma', public.ma_chung_tu('hoa_don', v_so, 1), 'the', b.id, 'tu', 'phat_sinh'),
            b.cong_ty_id, b.he_sinh_thai_id);
  end if;

  insert into public.ban_ghi_phat_sinh (ban_ghi_id, loai_id, loai_ten, co_phi, so_tien, ngay, ghi_chu, hoa_don_id, nguoi_tao)
  values (p_ban_ghi, l.id, l.ten, v_phi, v_tien, v_ngay, v_gc, v_hd, public.toi())
  returning id into v_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_phat_sinh', p_ban_ghi::text, 'INSERT', jsonb_build_object('id', v_id, 'loai', l.ten, 'co_phi', v_phi),
          b.cong_ty_id, b.he_sinh_thai_id);
  return v_id;
end $$;

-- Xoá phát sinh. Có phí: hoá đơn chưa thu → huỷ; đã thu → chặn.
create function public.xoa_phat_sinh(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; b public.ban_ghi;
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_id;
  if not found then raise exception 'Không có phát sinh này'; end if;
  select * into b from public.ban_ghi where id = p.ban_ghi_id for update;
  if not public.co_quyen_ban_ghi(b.id, 'sua') then raise exception 'Cần quyền sửa thẻ để xoá phát sinh' using errcode = '42501'; end if;
  if p.co_phi then perform public.kiem_quyen_tien(b.id, 'chot'); end if;
  if p.hoa_don_id is not null then
    if exists (select 1 from public.khoan_thu where chung_tu_id = p.hoa_don_id) then
      raise exception 'Hoá đơn của phát sinh này đã có khoản thu — xoá khoản thu trước';
    end if;
    update public.chung_tu set trang_thai = 'huy', cap_nhat_luc = now() where id = p.hoa_don_id and trang_thai <> 'huy';
  end if;
  delete from public.ban_ghi_phat_sinh where id = p_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_phat_sinh', b.id::text, 'DELETE', jsonb_build_object('id', p_id, 'loai', p.loai_ten, 'co_phi', p.co_phi),
          b.cong_ty_id, b.he_sinh_thai_id);
end $$;

-- Phát sinh của thẻ. Người không xem được tiền thấy loại / có phí / ghi chú, không thấy số tiền và hoá đơn.
create function public.ds_phat_sinh_ban_ghi(p_ban_ghi uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_tien boolean;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  v_tien := public.co_quyen_ban_ghi(p_ban_ghi, 'xem_nhay_cam');
  if v_tien and exists (select 1 from public.ban_ghi_phat_sinh where ban_ghi_id = p_ban_ghi and co_phi) then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_phat_sinh', p_ban_ghi::text, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  end if;
  return jsonb_build_object(
    'ds', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'loai', p.loai_ten, 'co_phi', p.co_phi, 'ngay', p.ngay, 'ghi_chu', p.ghi_chu,
              'nguoi', nv.ho_ten, 'tao_luc', p.tao_luc)
            || case when v_tien then jsonb_build_object('so_tien', p.so_tien, 'hoa_don', case when c.id is not null then jsonb_build_object(
                 'id', c.id, 'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'trang_thai', c.trang_thai,
                 'da_thu', coalesce((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id), 0)) end) else '{}' end
            order by p.ngay desc, p.tao_luc desc)
          from public.ban_ghi_phat_sinh p left join public.chung_tu c on c.id = p.hoa_don_id left join public.nhan_vien nv on nv.id = p.nguoi_tao
          where p.ban_ghi_id = p_ban_ghi), '[]'),
    'tong_co_phi', case when v_tien then coalesce((select sum(p.so_tien) from public.ban_ghi_phat_sinh p
                     left join public.chung_tu c on c.id = p.hoa_don_id where p.ban_ghi_id = p_ban_ghi and p.co_phi and c.trang_thai is distinct from 'huy'), 0) end,
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(p_ban_ghi, 'sua'), 'chot', public.co_quyen_ban_ghi(p_ban_ghi, 'chot'), 'xem_tien', v_tien));
end $$;


-- ═════════════ 4. Quyền gọi, bật khối ═════════════
revoke execute on function public.tom_tat_the(uuid), public.the_sx_cua_deal(uuid) from public, anon, authenticated;
revoke execute on function public.hanh_trinh_ban_ghi(uuid), public.tao_the_san_xuat(uuid), public.luu_module_phat_sinh_loai(uuid, jsonb),
  public.ghi_phat_sinh(uuid, jsonb), public.xoa_phat_sinh(uuid), public.ds_phat_sinh_ban_ghi(uuid) from public, anon;
grant execute on function public.hanh_trinh_ban_ghi(uuid), public.tao_the_san_xuat(uuid), public.luu_module_phat_sinh_loai(uuid, jsonb),
  public.ghi_phat_sinh(uuid, jsonb), public.xoa_phat_sinh(uuid), public.ds_phat_sinh_ban_ghi(uuid) to authenticated;

update public.module set chuc_nang = chuc_nang || '{"hanh_trinh": true, "phat_sinh": true}' where ma = 'crm';
update public.module_mau set chuc_nang = chuc_nang || '{"hanh_trinh": true, "phat_sinh": true}' where ma = 'crm';

insert into public.schema_migrations (ten) values ('130_hanh_trinh_phat_sinh');

commit;
