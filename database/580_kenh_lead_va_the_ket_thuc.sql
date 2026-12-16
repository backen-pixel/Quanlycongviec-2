-- 580: SỬA SAU RÀ SOÁT T-447 — miền kênh + thẻ kết thúc. Không sửa migration cũ.
--   KENH-1 / ISO-3  ket_noi_lua_chon / dat_so_huu_ket_noi (037): chỉ nhận công ty đích khác công ty của kết nối khi kết nối thuộc
--                   đơn vị loai = 'chung' VÀ người gọi là quản trị HST hoặc có nhan_vien.xem ở công ty đích. Ngược lại
--                   ket_noi_lua_chon bỏ qua p_cong_ty (trả người của chính công ty kết nối), dat_so_huu_ket_noi báo 42501.
--   KENH-2 / PII-6  lead từ webhook / kênh KHÔNG ghép vào khách có sẵn theo SĐT lấy từ tin nhắn: luôn dùng lại bản đã chép từ đúng
--                   khách nguồn đó (cột nguon_doi_tac_id) hoặc tạo bản mới; có khách trùng SĐT thì đánh dấu
--                   trung_voi_doi_tac_id để nhân viên có quyền trên khách cũ tự gộp. Chỉ ghép khi khách nguồn do nhân viên nhập
--                   (nguon = 'nhap_tay') hoặc chuyển tay bởi người xem được khách đích. sdt_ban_chep chỉ lấy số của bản chép
--                   từ đúng khách nguồn (nguon_doi_tac_id), không đi theo doi_tac_id hiện tại của thẻ đích.
--   B7-R            dat_nguoi_ban_ghi (thân gộp với bản 545, xem dưới; gan_doi_tac: chờ pkmax-bit, xem dưới) từ chối thẻ đã thắng / huỷ (kiem_the_mo, khoá hàng). Bình luận vẫn cho.
begin;

-- ═════════════ 1. Cột mới trên khách ═════════════
alter table public.doi_tac
  add column nguon_doi_tac_id uuid references public.doi_tac(id) on delete set null,       -- bản này chép từ khách nào (Marketing chung → công ty nhận)
  add column trung_voi_doi_tac_id uuid references public.doi_tac(id) on delete set null;   -- lúc tạo đã có khách khác cùng SĐT ở công ty này (chưa gộp)
create index doi_tac_nguon_idx on public.doi_tac (nguon_doi_tac_id) where nguon_doi_tac_id is not null;
create index doi_tac_trung_idx on public.doi_tac (trung_voi_doi_tac_id) where trung_voi_doi_tac_id is not null;

-- Bản chép đã có từ trước: chỉ nhận bản sinh cùng giao dịch với thẻ CRM (tao_luc bằng nhau = do chuyen_lead_noi_bo tạo mới,
-- không phải khách có sẵn bị ghép vào). Ghép cũ giữ nguyên, không gỡ.
update public.doi_tac d2 set nguon_doi_tac_id = b1.doi_tac_id
from public.ban_ghi b1
join public.ban_ghi_lien_ket lk on lk.nguon_id = b1.id and lk.canh_id = 'chuyen_cong_ty'
join public.ban_ghi b2 on b2.id = lk.dich_id
where d2.id = b2.doi_tac_id and b1.doi_tac_id is not null and b1.doi_tac_id <> d2.id and d2.tao_luc = b2.tao_luc and d2.nguon_doi_tac_id is null;

-- ═════════════ 2. KENH-1 / ISO-3 ═════════════
-- Nội bộ: công ty đích p_dich có được chọn cho kết nối của công ty p_cong_ty_kn không
create function public.duoc_chon_cong_ty_dich(p_cong_ty_kn uuid, p_dich uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_dich is not null and (
    p_dich = p_cong_ty_kn
    or (exists (select 1 from public.cong_ty c where c.id = p_cong_ty_kn and c.loai = 'chung')
        and (exists (select 1 from public.cong_ty d where d.id = p_dich and d.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
             or public.co_quyen(p_dich, 'nhan_vien.xem'))))
$$;

create or replace function public.ket_noi_lua_chon(p_id uuid, p_cong_ty uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare k public.ket_noi_kenh; v_ct uuid;
begin
  select * into k from public.ket_noi_kenh where id = p_id;
  if not found or not public.quan_ly_ket_noi(k.cong_ty_id) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  -- công ty đang chọn: kinh doanh, cùng HST, VÀ người gọi được phép nhìn (580); không thì lấy người của đơn vị nhận lead
  select id into v_ct from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = k.he_sinh_thai_id and loai = 'cong_ty' and dang_hoat_dong
    and public.duoc_chon_cong_ty_dich(k.cong_ty_id, id);
  return jsonb_build_object(
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.ten), '[]') from public.cong_ty c
                where c.he_sinh_thai_id = k.he_sinh_thai_id and c.loai = 'cong_ty' and c.dang_hoat_dong),
    'nguoi', (select coalesce(jsonb_agg(jsonb_build_object('id', nv.id, 'ho_ten', nv.ho_ten) order by nv.ho_ten), '[]') from public.nhan_vien nv
              where nv.he_sinh_thai_id = k.he_sinh_thai_id and public.la_thanh_vien_dang_lam(nv.id, coalesce(v_ct, k.cong_ty_id))
                and (v_ct is null or v_ct = k.cong_ty_id or public.co_quyen_tren_nv_tai(nv.id, v_ct, 'nhan_vien.xem'))),   -- PR #26 Codex v1: công ty đích khác — từng người phải nằm trong phạm vi nhan_vien.xem của người gọi
    'khu_vuc', (select coalesce(jsonb_agg(jsonb_build_object('id', kv.id, 'ten', kv.ten) order by kv.ten), '[]') from public.khu_vuc kv
                where kv.cong_ty_id = v_ct and kv.dang_hoat_dong));
end $$;

create or replace function public.dat_so_huu_ket_noi(p_id uuid, p_cong_ty uuid, p_phu_trach uuid, p_khu_vuc uuid default null) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh;
begin
  select * into k from public.ket_noi_kenh where id = p_id for update;
  if not found or not public.quan_ly_ket_noi(k.cong_ty_id) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  if p_cong_ty is not null and not exists (select 1 from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = k.he_sinh_thai_id
                                            and loai = 'cong_ty' and dang_hoat_dong) then
    raise exception 'Công ty sở hữu phải là công ty đang hoạt động cùng hệ sinh thái';
  end if;
  -- sau khi biết công ty hợp lệ: người gọi phải được phép chọn nó (580)
  if p_cong_ty is not null and not public.duoc_chon_cong_ty_dich(k.cong_ty_id, p_cong_ty) then
    raise exception 'Không có quyền chọn công ty này làm nơi nhận' using errcode = '42501';
  end if;
  if p_phu_trach is not null and not public.la_thanh_vien_dang_lam(p_phu_trach, coalesce(p_cong_ty, k.cong_ty_id)) then
    raise exception '%', case when p_cong_ty is null then 'Người phụ trách phải là thành viên đang làm của đơn vị nhận lead'
                              else 'Người phụ trách phải là nhân viên đang làm của công ty sở hữu' end;
  end if;
  -- PR #26 Codex v1: công ty đích KHÁC công ty của kết nối → người được gán phải nằm trong phạm vi nhan_vien.xem của người gọi (như ket_noi_lua_chon).
  -- Cùng công ty của kết nối (p_cong_ty null hoặc bằng) không kiểm: đó là danh sách của chính đơn vị mình quản lý kênh, ket_noi_lua_chon cũng không lọc ở đó.
  if p_phu_trach is not null and p_cong_ty is not null and p_cong_ty <> k.cong_ty_id
     and not public.co_quyen_tren_nv_tai(p_phu_trach, p_cong_ty, 'nhan_vien.xem') then
    raise exception 'Người phụ trách nằm ngoài phạm vi xem nhân viên của bạn ở công ty sở hữu' using errcode = '42501';
  end if;
  if p_khu_vuc is not null and (p_cong_ty is null or not exists (select 1 from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong)) then
    raise exception 'Khu vực phải thuộc công ty sở hữu';
  end if;
  update public.ket_noi_kenh set cong_ty_so_huu_id = p_cong_ty, phu_trach_id = p_phu_trach, khu_vuc_id = p_khu_vuc, cap_nhat_luc = now()
  where id = p_id;
end $$;

-- ═════════════ 3. KENH-2 / PII-6 ═════════════
-- chuyen_lead_noi_bo: thêm p_chuyen_tay (mặc định false = đường webhook / tự động). Hàm 4 tham số cũ bị thay.
drop function public.chuyen_lead_noi_bo(uuid, uuid, uuid, uuid);
create function public.chuyen_lead_noi_bo(p_ban_ghi uuid, p_cong_ty uuid, p_phu_trach uuid, p_khu_vuc uuid, p_chuyen_tay boolean default false) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; nguon public.cong_ty; dich public.cong_ty; v_crm uuid; v_buoc uuid; v_thang uuid; v_dt uuid; d public.doi_tac; v_id uuid;
        v_nv uuid; v_trung uuid;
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
  select id into v_buoc from public.module_buoc where module_id = v_crm and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
  select id into v_thang from public.module_buoc where module_id = b.module_id and dang_hoat_dong and loai = 'thang' order by thu_tu limit 1;
  if v_thang is null then raise exception 'Module của thẻ chưa có giai đoạn thắng'; end if;
  v_nv := case when public.la_thanh_vien_dang_lam(p_phu_trach, p_cong_ty) then p_phu_trach end;   -- đã nghỉ / chuyển đi → để trống

  if b.doi_tac_id is not null then
    select * into d from public.doi_tac where id = b.doi_tac_id;
    -- (1) đã có bản chép từ đúng khách nguồn này (cùng người nhắn qua kênh) → dùng lại
    select id into v_dt from public.doi_tac where cong_ty_id = p_cong_ty and nguon_doi_tac_id = d.id order by tao_luc limit 1;
    if v_dt is null and d.sdt is not null then
      -- (2) khách có sẵn cùng SĐT: SĐT lấy từ tin nhắn chưa ai xác minh → KHÔNG tự ghép. Chỉ ghép khi nhân viên nhập SĐT
      --     (nguon = 'nhap_tay') hoặc người chuyển tay xem được khách đó; còn lại tạo bản mới và đánh dấu trùng.
      select x.id into v_trung from public.doi_tac x where x.cong_ty_id = p_cong_ty and x.sdt = d.sdt and x.loai = 'khach'
        and (d.nguon = 'nhap_tay' or not p_chuyen_tay or public.xem_duoc_doi_tac(x.id)) order by x.tao_luc limit 1;
      if v_trung is not null and (d.nguon = 'nhap_tay' or p_chuyen_tay) then v_dt := v_trung; v_trung := null; end if;
      if v_dt is null and v_trung is null then
        select x.id into v_trung from public.doi_tac x where x.cong_ty_id = p_cong_ty and x.sdt = d.sdt and x.loai = 'khach' order by x.tao_luc limit 1;
      end if;
    end if;
    if v_dt is null then
      insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt, email, dia_chi, ghi_chu, nguon, tao_boi, nguon_doi_tac_id, trung_voi_doi_tac_id)
      values (dich.he_sinh_thai_id, p_cong_ty, 'khach', d.ten, d.sdt, d.email, d.dia_chi, d.ghi_chu, d.nguon, public.toi(), d.id, v_trung)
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
end $$;

-- chia lead tay (như 037): thay để truyền p_chuyen_tay = true
create or replace function public.chuyen_lead_cong_ty(p_ban_ghi uuid, p_cong_ty uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh;
begin
  -- như 032 (qua chuyen_buoc): cần cả quyền chuyển giai đoạn lẫn quyền chốt
  if not exists (select 1 from public.ban_ghi where id = p_ban_ghi) or not public.co_quyen_ban_ghi(p_ban_ghi, 'chuyen_buoc')
     or not public.co_quyen_ban_ghi(p_ban_ghi, 'chot') then
    raise exception 'Cần quyền chốt thẻ này' using errcode = '42501';
  end if;
  k := public.ket_noi_cua_the(p_ban_ghi);
  if k.cong_ty_so_huu_id is distinct from p_cong_ty then k.phu_trach_id := null; k.khu_vuc_id := null; end if;
  return public.chuyen_lead_noi_bo(p_ban_ghi, p_cong_ty, k.phu_trach_id, k.khu_vuc_id, true);
end $$;

-- SĐT ở bản khách đã chép sang công ty nhận lead (nhân viên công ty nhập tay) — mới nhất. Chỉ bản chép từ ĐÚNG khách này.
create or replace function public.sdt_ban_chep(p_doi_tac uuid) returns text
language sql stable security definer set search_path = '' as $$
  select d2.sdt from public.ban_ghi b1
  join public.ban_ghi_lien_ket lk on lk.nguon_id = b1.id and lk.canh_id = 'chuyen_cong_ty'
  join public.ban_ghi b2 on b2.id = lk.dich_id join public.doi_tac d2 on d2.id = b2.doi_tac_id
  where b1.doi_tac_id = p_doi_tac and d2.nguon_doi_tac_id = p_doi_tac and d2.sdt is not null order by b2.tao_luc desc limit 1
$$;

-- ═════════════ 4. B7-R ═════════════
-- Nội bộ: khoá hàng thẻ rồi từ chối nếu đã thắng / huỷ. Gọi SAU khi đã kiểm quyền (không lộ trạng thái cho người không có quyền).
create function public.kiem_the_mo(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_kt timestamptz;
begin
  select ket_thuc_luc into v_kt from public.ban_ghi where id = p_id for update;
  if v_kt is not null then
    raise exception 'Thẻ đã kết thúc (thắng / huỷ) — người có quyền "Chốt / thắng" mở lại giai đoạn trước khi sửa';
  end if;
end $$;

-- gan_doi_tac: KHÔNG viết lại ở đây (T-454 ghép PR #29): hàm của pkmax-bit (282 thêm chặn thành viên chéo công ty). Phần B7-R cho gan_doi_tac chờ pkmax-bit (282) thêm perform public.kiem_the_mo(p_ban_ghi) — xem test 580_gan_doi_tac_the_ket_thuc (XFAIL).

-- dat_nguoi_ban_ghi: THÂN GỘP (anh 15/12: bỏ chia dải số; file này chạy SAU 545 nên là bản cuối) = thân bản 545 của pkmax-bit
-- (282: thành viên chéo không đổi danh sách; 545: chỉ người quản lý thẻ mới thêm / bỏ thành viên) + khoá thẻ kết thúc B7-R (kiem_the_mo,
-- như bản 352 cũ) đặt SAU khi đã kiểm quyền (không lộ trạng thái cho người không có quyền). Giữ chữ ký, SECURITY DEFINER, search_path rỗng;
-- create or replace giữ quyền EXECUTE cũ. Test luatChuHamPkmax kiểm dấu bản 545 trong thân.
create or replace function public.dat_nguoi_ban_ghi(p_id uuid, p_nguoi uuid[]) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') or public.vai_thanh_vien_cheo(p_id, public.toi()) is not null then   -- 282: thành viên chéo không đổi danh sách người
    raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501';
  end if;
  -- 545: có quyền sửa thẻ chưa đủ — người chỉ Tham gia / Giám sát / Xem không quản lý thành viên
  if not public.quan_ly_thanh_vien_the(p_id) then
    raise exception 'Chỉ người phụ trách, người Chịu trách nhiệm hoặc quản lý của thẻ mới thêm, bỏ hay đổi vai thành viên' using errcode = '42501';
  end if;
  perform public.kiem_the_mo(p_id);   -- 580 (B7-R): thẻ đã thắng / huỷ không đổi thành viên
  if exists (select 1 from unnest(coalesce(p_nguoi, '{}')) x where not exists (
      select 1 from public.thanh_vien where nhan_vien_id = x and cong_ty_id = b.cong_ty_id
        and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date))) then
    raise exception 'Có người không thuộc công ty này';
  end if;
  delete from public.ban_ghi_nguoi where ban_ghi_id = p_id and vai = 'tham_gia' and nhan_vien_id <> all (coalesce(p_nguoi, '{}'));
  insert into public.ban_ghi_nguoi select p_id, x, 'tham_gia' from unnest(coalesce(p_nguoi, '{}')) x
  on conflict (ban_ghi_id, nhan_vien_id) do update set vai = 'tham_gia';
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_nguoi', p_id::text, 'UPDATE', jsonb_build_object('so_nguoi', coalesce(array_length(p_nguoi, 1), 0)), b.cong_ty_id, b.he_sinh_thai_id);
end $$;

-- ═════════════ 4b. B7-R cho cột khách: trigger (thay cho gan_doi_tac — hàm của pkmax-bit 282, 580 không viết lại) ═════════════
-- Thẻ đã thắng / huỷ không đổi / gỡ khách. Chặn ở TRIGGER trên cột ban_ghi.doi_tac_id (mọi đường ghi), cùng câu lỗi với kiem_the_mo.
-- Mọi đường ghi cột này (rà 029, 071, 244, 282, 298, 597, 549 — client không có quyền UPDATE trực tiếp, chỉ qua hàm DEFINER):
--   · gan_doi_tac (029 / 282)               → BỊ CHẶN khi thẻ đã kết thúc (mục đích của trigger này).
--   · gop_doi_tac (071 / 597, nhóm C)       → MIỄN bằng dấu giao dịch public._cho_doi_khach_the_ket_thuc (597 ghi dấu quanh đúng câu UPDATE ban_ghi).
--   · chuyen_cong_ty_the (244 / 282 / 549)  → MIỄN khi cong_ty_id đổi trong cùng câu UPDATE (khách = bản chép ở công ty nhận; mọi hàm đổi công ty là chuyển thẻ).
--   · 298 dòng 144 (pkmax-bit, UPDATE đơn lẻ lúc chạy migration) → chạy TRƯỚC 580 trên CSDL dựng mới; trên CSDL đã có thì đã chạy xong.
--   · an_danh_khach / an_danh_hoa (584 / 587): không ghi cột này (xoá ten / sdt / ... của doi_tac, tiêu đề thẻ).
--   · FK doi_tac → ban_ghi.doi_tac_id: khách chỉ bị xoá ở gop_doi_tac (sau khi trỏ lại thẻ), không có đường xoá khách khác.
-- Dấu theo giao dịch (kiểu 587): bảng chỉ chủ bảng ghi, khoá = txid_current(); không GUC phiên nào client đặt được.
create table public._cho_doi_khach_the_ket_thuc (txid bigint primary key);
revoke all on public._cho_doi_khach_the_ket_thuc from public, anon, authenticated, service_role;
alter table public._cho_doi_khach_the_ket_thuc enable row level security;   -- không policy: chỉ hàm DEFINER (chủ bảng) ghi / đọc

create function public.chan_doi_khach_the_ket_thuc() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if old.ket_thuc_luc is not null
     and new.cong_ty_id is not distinct from old.cong_ty_id
     and not exists (select 1 from public._cho_doi_khach_the_ket_thuc where txid = pg_catalog.txid_current()) then
    raise exception 'Thẻ đã kết thúc (thắng / huỷ) — người có quyền "Chốt / thắng" mở lại giai đoạn trước khi sửa';
  end if;
  return new;
end $$;
create trigger chan_doi_khach_the_ket_thuc before update of doi_tac_id on public.ban_ghi
  for each row when (old.doi_tac_id is distinct from new.doi_tac_id) execute function public.chan_doi_khach_the_ket_thuc();

-- ═════════════ 5. Quyền thực thi ═════════════
-- nội bộ: client không gọi trực tiếp
revoke execute on function public.duoc_chon_cong_ty_dich(uuid, uuid), public.kiem_the_mo(uuid), public.chan_doi_khach_the_ket_thuc(),
  public.chuyen_lead_noi_bo(uuid, uuid, uuid, uuid, boolean) from public, anon, authenticated;
-- create or replace giữ quyền cũ của hàm người dùng (ket_noi_lua_chon, dat_so_huu_ket_noi, chuyen_lead_cong_ty, dat_nguoi_ban_ghi);
-- sdt_ban_chep vẫn nội bộ (043)

insert into public.schema_migrations (ten) values ('580_kenh_lead_va_the_ket_thuc');
commit;
