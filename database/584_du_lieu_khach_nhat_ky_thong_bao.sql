-- 584: PII-3 + PII-4 + PII-5 (T-447, báo cáo rà soát QLCV-2, miền dữ liệu khách). Không sửa migration cũ; hàm giữ đúng chữ ký.
--   PII-3  Nhật ký kiểm toán (ghi_nhat_ky) của bảng ban_ghi KHÔNG còn chép tieu_de / mo_ta (tên khách, SĐT trong tiêu đề thẻ lead) vào
--          nhat_ky.truoc/sau — ai có nhat_ky.xem cũng đọc được dù không xem được thẻ. Giá trị cũ / mới sang bảng mới nhat_ky_ban_ghi_noi_dung
--          (không cấp SELECT cho client), đọc qua lich_su_ban_ghi(p_ban_ghi) đòi co_quyen_ban_ghi(p_ban_ghi, 'xem'). nhat_ky giữ các cột
--          còn lại + khoá cot_doi_noi_dung = tên cột nội dung đã đổi. Cùng cách 579 làm với 5 cột cá nhân của nhan_vien.
--          DỮ LIỆU CŨ: cuối file, chuyen_nhat_ky_ban_ghi_cu() chép tieu_de / mo_ta của mọi dòng nhat_ky bang = 'ban_ghi' sang bảng mới rồi
--          gỡ khỏi nhat_ky (giá trị được chuyển, không mất; chạy lại được, trả 0).
--          >>> ĐỔI DỮ LIỆU NHẬT KÝ CŨ: chạy trên production phải trình anh. <<<
--   PII-4  Thông báo in-app / realtime (trigger thong_bao_pii4 trên thong_bao; gui_thong_bao: thân gộp 529 + kiểm v_id null): nếu gắn với một thẻ thì (a) người nhận phải còn là thành viên đang làm của công ty
--          của thẻ (hoặc quản trị HST còn đi làm) — không thì BỎ QUA; (b) không còn quyền xem thẻ (co_quyen_ban_ghi_cua, biến thể nhận
--          nhân viên làm tham số) thì nội dung bị thay bằng mã "[Module #số]", không mang tiêu đề / tin khách. Thông báo gửi theo VAI TRÒ
--          (luong_den: duyệt, nút Thông báo gửi vai trò, giao việc theo vai trò; chuyen_lead_noi_bo / tao_the_khach: báo quản lý khi
--          chưa giao ai) chỉ mang mã, giống email. Lựa chọn khi không đủ quyền: gửi bản chỉ-mã cho chính người đó (không chuyển cho
--          quản lý, không bỏ rơi), trừ trường hợp đã nghỉ / không còn ở công ty thì bỏ qua.
--   PII-5  an_danh_khach(p_doi_tac, p_ly_do): chỉ quản trị HST của khách đó. Ẩn danh ten / sdt / email / dia_chi / ghi_chu ở doi_tac và mọi
--          bản chép (nguon_doi_tac_id của 580, thẻ nối 'chuyen_cong_ty'); xoá doi_tac_kenh.ten_hien_thi và THAY doi_tac_kenh.ma (PSID / Zalo ID) bằng mã vô nghĩa (khách nhắn lại = khách mới); xoá nội dung tin nhắn khách
--          (kh_tin_nhan), tin_vao thô; thay tiêu đề thẻ bằng "Khách đã ẩn danh #<số>" (kể cả thẻ nối từ quy trình), xoá mô tả thẻ, bình luận trên thẻ thành "(đã ẩn danh)"; lọc
--          nhat_ky / nhat_ky_ban_ghi_noi_dung / thong_bao / tu_dong_nhat_ky; ghi một dòng nhat_ky AN_DANH_KHACH không chứa dữ liệu cá nhân.
--          KHÔNG HOÀN TÁC. Lý do bắt buộc (không được chứa tên / SĐT khách).
begin;

-- ═════════════ 1. Cột đánh dấu ẩn danh ═════════════
alter table public.doi_tac add column an_danh_luc timestamptz;

-- ═════════════ 2. Tiện ích nội bộ ═════════════
-- Mã thẻ không mang tiêu đề: "[CRM #12]"
create function public.ma_ban_ghi(b public.ban_ghi) returns text
language sql stable security definer set search_path = '' as $$
  select '[' || m.ten || ' #' || b.so || ']' from public.module m where m.id = b.module_id
$$;

-- Như co_quyen_ban_ghi (pham_vi_ban_ghi bản 022) nhưng cho một nhân viên cụ thể, không theo người đang đăng nhập.
-- Nhân viên đã nghỉ / ẩn danh thì không có quyền nào.
create function public.co_quyen_ban_ghi_cua(p_nv uuid, p_id uuid, p_hanh_dong text) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((
    select exists (
      select 1 from public.cong_ty c join public.quan_tri_he_sinh_thai q on q.he_sinh_thai_id = c.he_sinh_thai_id
      where c.id = b.cong_ty_id and q.nhan_vien_id = p_nv
    ) or exists (
      select 1
      from public.thanh_vien tv
      cross join lateral (select public.pham_vi_hieu_luc(tv.he_sinh_thai_id, tv.vai_tro, tv.nhan_vien_id, tv.cong_ty_id, m.ma || '.' || p_hanh_dong) pv) h
      where tv.nhan_vien_id = p_nv and tv.cong_ty_id = b.cong_ty_id
        and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)
        and h.pv is not null
        and (b.phu_trach_id = tv.nhan_vien_id or case h.pv
          when 'cong_ty'   then true
          when 'phong_ban' then b.phong_ban_id = tv.phong_ban_id
          when 'khu_vuc'   then b.khu_vuc_id = tv.khu_vuc_id and (tv.phong_ban_id is null or b.phong_ban_id = tv.phong_ban_id)
          when 'tham_gia'  then exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = b.id and n.nhan_vien_id = tv.nhan_vien_id)
                             or exists (select 1 from public.thanh_vien d
                                        where d.nhan_vien_id = b.phu_trach_id and d.cong_ty_id = b.cong_ty_id and d.quan_ly_id = tv.nhan_vien_id
                                          and d.tu_ngay <= current_date and (d.den_ngay is null or d.den_ngay >= current_date))
          else false end)
    )
    from public.ban_ghi b join public.module m on m.id = b.module_id
    join public.nhan_vien nv on nv.id = p_nv and nv.trang_thai <> 'nghi_viec' and nv.da_an_danh_luc is null
    where b.id = p_id), false)
$$;

-- ═════════════ 3. PII-4: trigger BEFORE INSERT trên thong_bao + thân gộp gui_thong_bao (529 + kiểm v_id null) ═════════════
-- gui_thong_bao là hàm của pkmax-bit (529 sửa thân để gói realtime mang nội dung đã qua trigger); thân gộp ở cuối mục này. PII-4 làm bằng trigger của đội AI:
-- tên 'thong_bao_pii4' xếp SAU dat_gap / dat_gap_tien (440 / 481) để cờ gấp đọc nội dung gốc, rồi mới thay bằng mã thẻ.
-- Chỉ chạm tin có ban_ghi_id: (a) người nhận đã nghỉ / không còn ở công ty của thẻ → bỏ qua (return null); (b) còn đi làm nhưng
-- không xem được thẻ → nội dung chỉ còn mã thẻ. Thẻ không tồn tại → để nguyên.
create function public.thong_bao_pii4() returns trigger
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = new.ban_ghi_id;
  if not found then return new; end if;
  if not (public.la_thanh_vien_dang_lam(new.nhan_vien_id, b.cong_ty_id)
          or exists (select 1 from public.cong_ty c join public.quan_tri_he_sinh_thai q on q.he_sinh_thai_id = c.he_sinh_thai_id
                     join public.nhan_vien nv on nv.id = q.nhan_vien_id
                     where c.id = b.cong_ty_id and q.nhan_vien_id = new.nhan_vien_id and nv.trang_thai <> 'nghi_viec')) then
    -- PM duyệt 16/12 (bản che): người NGOÀI công ty của thẻ nhưng còn đi làm và còn vai trên chính thẻ (phụ trách / ban_ghi_nguoi) hoặc trên deal gốc
    -- (ban_ghi_lien_ket: thẻ này là đích của deal) → nhận ĐÚNG một dòng chỉ mã thẻ (không tiêu đề, tên khách, SĐT). Đã nghỉ việc / ẩn danh / không còn vai → bỏ tin.
    -- Soát vòng 1 (Codex): còn đi làm = hồ sơ chưa nghỉ VÀ còn ít nhất một vị trí hiệu lực trong hệ sinh thái của thẻ (cùng định nghĩa hiệu lực với vai_thanh_vien_cheo, 282:35-36);
    -- hết hạn mọi vị trí mà hồ sơ chưa chuyển nghi_viec vẫn bị bỏ tin.
    if exists (select 1 from public.nhan_vien nv where nv.id = new.nhan_vien_id and nv.trang_thai <> 'nghi_viec' and nv.da_an_danh_luc is null)
       and exists (select 1 from public.thanh_vien t join public.cong_ty c on c.id = t.cong_ty_id
                   where t.nhan_vien_id = new.nhan_vien_id and c.he_sinh_thai_id = b.he_sinh_thai_id
                     and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
       and (b.phu_trach_id = new.nhan_vien_id
            or exists (select 1 from public.ban_ghi_nguoi x where x.ban_ghi_id = b.id and x.nhan_vien_id = new.nhan_vien_id)
            or exists (select 1 from public.ban_ghi_lien_ket k join public.ban_ghi g on g.id = k.nguon_id
                       where k.dich_id = b.id
                         and (g.phu_trach_id = new.nhan_vien_id
                              or exists (select 1 from public.ban_ghi_nguoi y where y.ban_ghi_id = g.id and y.nhan_vien_id = new.nhan_vien_id)))) then
      new.noi_dung := 'Có cập nhật mới ở ' || public.ma_ban_ghi(b);
      return new;
    end if;
    return null;
  end if;
  if not public.co_quyen_ban_ghi_cua(new.nhan_vien_id, new.ban_ghi_id, 'xem') then
    new.noi_dung := 'Có cập nhật mới ở ' || public.ma_ban_ghi(b);
  end if;
  return new;
end $$;
create trigger thong_bao_pii4 before insert on public.thong_bao for each row when (new.ban_ghi_id is not null) execute function public.thong_bao_pii4();

-- gui_thong_bao (thân 023, dải 001–045 — đội AI viết lại được): gói realtime chỉ phát nội dung ĐÃ LƯU (sau mọi trigger BEFORE INSERT:
-- che SĐT 527, che mã thẻ thong_bao_pii4) và KHÔNG phát khi trigger bỏ dòng (returning không ra dòng → v_id null).
-- THÂN GỘP (anh 15/12: bỏ chia dải số; file này chạy SAU 529 nên là bản cuối) = thân bản 529 của pkmax-bit (gói realtime chở nội dung đã lưu)
-- + `if v_id is null then return; end if;` (đóng lỗi gói rỗng kèm mã thẻ / ban_ghi_id cho người đã nghỉ). Giữ chữ ký, SECURITY DEFINER, search_path rỗng;
-- create or replace giữ quyền cũ (đã thu của public / anon / authenticated ở 023). Test luatChuHamPkmax kiểm dấu bản 529 trong thân.
-- Che hai lần không hỏng nội dung: trigger đặt cả câu 'Có cập nhật mới ở <mã>' từ đầu, không ghép thêm vào noi_dung cũ.
create or replace function public.gui_thong_bao(p_hst uuid, p_nv uuid, p_noi_dung text, p_ban_ghi uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_nd text;
begin
  if p_nv is null then return; end if;
  insert into public.thong_bao (he_sinh_thai_id, nhan_vien_id, noi_dung, ban_ghi_id) values (p_hst, p_nv, left(p_noi_dung, 500), p_ban_ghi)
  returning id, noi_dung into v_id, v_nd;
  if v_id is null then return; end if;   -- trigger thong_bao_pii4 bỏ qua người nhận (đã nghỉ / rời công ty)
  begin
    perform realtime.send(jsonb_build_object('id', v_id, 'noi_dung', v_nd, 'ban_ghi_id', p_ban_ghi), 'thong_bao', 'nv:' || p_nv, true);
  exception when others then null; -- realtime lỗi không được chặn bàn giao
  end;
end $$;

-- Thông báo gửi theo vai trò: chỉ mã (luong_den bản 025; chuyen_lead_noi_bo bản 580; tao_the_khach bản 043)
create or replace function public.luong_den(p_bg uuid, p_pb uuid, p_canh jsonb) returns void
language plpgsql security definer set search_path = '' as $$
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
    select id into v_buoc from public.module_buoc where module_id = m.id and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
    v_giao := coalesce(ch ->> 'giao_cho', 'nguoi_phu_trach_nguon');
    v_pt := case when v_giao like 'vai_tro:%' then public.luong_nguoi_it_viec(v_ct, substr(v_giao, 9), m.id) else b.phu_trach_id end;
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    if not found then v_pt := null; end if; -- người nhận không làm ở công ty đích → để "chưa giao"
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
      case when v_giao like 'vai_tro:%'
        then 'Bạn được giao ' || public.ma_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — bàn giao từ ' || public.ma_ban_ghi(b)
        else 'Bạn được giao ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — bàn giao từ ' || public.nhan_ban_ghi(b) end, v_id);
    perform public.luong_ghi(b.id, p_pb, n, 'xong', 'Bàn giao sang ' || m.ten || ' #' || v_so || ', giao '
      || coalesce((select ho_ten from public.nhan_vien where id = v_pt), 'chưa có người'));

  elsif n ->> 'loai' = 'duyet' then
    insert into public.luong_cho_duyet (he_sinh_thai_id, cong_ty_id, ban_ghi_id, luong_phien_ban_id, nut_id, vai_tro)
    values (b.he_sinh_thai_id, b.cong_ty_id, b.id, p_pb, n ->> 'id', nch ->> 'vai_tro')
    on conflict (ban_ghi_id, luong_phien_ban_id, nut_id) do nothing
    returning id into v_id;
    if v_id is not null then
      perform public.gui_thong_bao(b.he_sinh_thai_id, x, 'Cần bạn duyệt: ' || public.ma_ban_ghi(b), b.id)
      from public.nguoi_theo_vai(b.cong_ty_id, nch ->> 'vai_tro') x;
      perform public.luong_ghi(b.id, p_pb, n, 'cho', 'Chờ '
        || coalesce((select ten from public.vai_tro v where v.he_sinh_thai_id = b.he_sinh_thai_id and v.ma = nch ->> 'vai_tro'), nch ->> 'vai_tro') || ' duyệt');
    else
      perform public.luong_ghi(b.id, p_pb, n, 'bo_qua', 'Đã có yêu cầu duyệt từ trước');
    end if;

  elsif n ->> 'loai' = 'thong_bao' then
    v_nd := coalesce(nullif(trim(nch ->> 'noi_dung'), ''), 'Cập nhật quy trình') || ' — '
      || case when nch ->> 'gui_cho' like 'vai_tro:%' then public.ma_ban_ghi(b) else public.nhan_ban_ghi(b) end;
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
        perform public.gui_thong_bao(b.he_sinh_thai_id, v_pt, 'Bạn được giao ' || public.ma_ban_ghi(b) || ' (quy trình tự giao)', b.id);
      end if;
    end if;
    perform public.luong_ghi(b.id, p_pb, n, case when cardinality(v_doi) > 0 then 'xong' else 'bo_qua' end,
      case when cardinality(v_doi) > 0 then 'Đổi ' || array_to_string(v_doi, ', ')
           else 'Không có gì cần đổi (giá trị đã đúng, hoặc không ai giữ vai trò cần giao)' end);
    perform public.luong_di_tiep(b.id, p_pb, n ->> 'id', 'ra');
  end if;
end $$;

create or replace function public.chuyen_lead_noi_bo(p_ban_ghi uuid, p_cong_ty uuid, p_phu_trach uuid, p_khu_vuc uuid, p_chuyen_tay boolean default false) returns uuid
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
  perform public.gui_thong_bao(b.he_sinh_thai_id, x, 'Lead mới từ Marketing: '
    || case when v_nv is not null then left(b.tieu_de, 200) else public.ma_ban_ghi((select z from public.ban_ghi z where z.id = v_id)) end, v_id)
  from (select v_nv x where v_nv is not null union select y from public.nguoi_theo_vai(p_cong_ty, 'quan_tri') y where v_nv is null) s;
  return v_id;
end $$;

create or replace function public.tao_the_khach(k public.ket_noi_kenh, p_hoi_thoai uuid, p_noi_dung text, p_tat boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare h public.kh_hoi_thoai; v_dt uuid; v_buoc uuid; v_bg uuid; v_chuyen boolean := false; v_nv uuid;
begin
  select * into h from public.kh_hoi_thoai where id = p_hoi_thoai for update;
  v_dt := h.doi_tac_id;
  if h.ban_ghi_id is not null and exists (select 1 from public.ban_ghi where id = h.ban_ghi_id and ket_thuc_luc is null) then
    return jsonb_build_object('ban_ghi_id', h.ban_ghi_id, 'moi', false, 'chuyen', false);
  end if;
  select b.id into v_buoc from public.module m join public.module_buoc b on b.module_id = m.id
  where m.id = k.module_id and m.dang_hoat_dong and b.dang_hoat_dong and b.loai = 'bat_dau' order by b.thu_tu limit 1;
  if v_buoc is null then raise exception 'Module nhận thẻ của kết nối "%" đã ngừng dùng', k.ten; end if;
  update public.doi_tac set sdt = public.sdt_ban_chep(id), cap_nhat_luc = now() where id = v_dt and sdt is null and public.sdt_ban_chep(id) is not null;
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
      perform public.gui_thong_bao(k.he_sinh_thai_id, x, 'Lead mới từ ' || initcap(k.kenh) || ': '
        || case when v_nv is not null then left(coalesce(p_noi_dung, '(tệp / ảnh)'), 200)
                else public.ma_ban_ghi((select z from public.ban_ghi z where z.id = v_bg)) end, v_bg)
      from (select v_nv x where v_nv is not null
            union select y from public.nguoi_theo_vai(k.cong_ty_id, 'quan_tri') y where v_nv is null) s;
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'bao_lead', 'xong', null);
    end if;
  end if;
  return jsonb_build_object('ban_ghi_id', v_bg, 'moi', true, 'chuyen', v_chuyen);
end $$;

-- ═════════════ 4. PII-3: nhật ký thẻ ═════════════
create table public.nhat_ky_ban_ghi_noi_dung (
  id bigint generated always as identity primary key,
  nhat_ky_id bigint not null,                 -- dòng nhat_ky tương ứng (bang = 'ban_ghi')
  ban_ghi_id uuid not null,
  doi_tac_id uuid,                            -- khách của thẻ lúc ghi (để lọc khi ẩn danh khách)
  luc timestamptz not null default now(),
  truoc jsonb,                                -- { tieu_de, mo_ta } trước / sau (null khi INSERT)
  sau jsonb
);
create index nhat_ky_ban_ghi_noi_dung_bg_idx on public.nhat_ky_ban_ghi_noi_dung (ban_ghi_id, luc);
create index nhat_ky_ban_ghi_noi_dung_nk_idx on public.nhat_ky_ban_ghi_noi_dung (nhat_ky_id);
alter table public.nhat_ky_ban_ghi_noi_dung enable row level security;   -- không policy: chỉ đọc qua lich_su_ban_ghi
revoke all on public.nhat_ky_ban_ghi_noi_dung from anon, authenticated;

-- ghi_nhat_ky: thân hàm bản 579 + nhánh bảng ban_ghi (đánh dấu 584)
create or replace function public.ghi_nhat_ky() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_moi jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
  v_cu  jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  v_dong jsonb := coalesce(v_moi, v_cu);
  -- 579 (PII-2, nhật ký)
  k_ca text[] := array['dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan'];
  v_nk bigint; v_ca_moi jsonb; v_ca_cu jsonb; v_cot jsonb := '[]'::jsonb; v_ghi boolean := false;
  -- 584 (PII-3): nội dung thẻ do khách / nhân viên gõ
  k_nd text[] := array['tieu_de', 'mo_ta'];
  v_nd_moi jsonb; v_nd_cu jsonb; v_cot_nd jsonb := '[]'::jsonb; v_ghi_nd boolean := false;
begin
  -- 579: bảng nhan_vien — 5 khoá cá nhân KHÔNG vào nhat_ky.truoc/sau (người có nhat_ky.xem đọc được) mà sang nhat_ky_ca_nhan (chỉ quản trị HST);
  -- nhat_ky giữ phần còn lại và (khi UPDATE đổi chúng) khoá cot_doi_ca_nhan = tên các cột đã đổi.
  if tg_table_name = 'nhan_vien' then
    v_ca_moi := (select coalesce(jsonb_object_agg(k, v_moi -> k), '{}'::jsonb) from unnest(k_ca) k where v_moi ? k);
    v_ca_cu  := (select coalesce(jsonb_object_agg(k, v_cu -> k), '{}'::jsonb) from unnest(k_ca) k where v_cu ? k);
    if tg_op = 'UPDATE' then
      v_cot := (select coalesce(jsonb_agg(k), '[]'::jsonb) from unnest(k_ca) k where (v_moi -> k) is distinct from (v_cu -> k));
    end if;
    v_moi := v_moi - k_ca;
    v_cu := v_cu - k_ca;
    if jsonb_array_length(v_cot) > 0 then v_moi := v_moi || jsonb_build_object('cot_doi_ca_nhan', v_cot); end if;
    v_ghi := tg_op <> 'UPDATE' or jsonb_array_length(v_cot) > 0;
  end if;
  -- 584: bảng ban_ghi — tieu_de / mo_ta (tên khách, SĐT… trong tiêu đề thẻ) KHÔNG vào nhat_ky.truoc/sau (ai có nhat_ky.xem đọc được) mà sang
  -- nhat_ky_ban_ghi_noi_dung (chỉ đọc qua lich_su_ban_ghi, đòi quyền xem thẻ); nhat_ky giữ phần còn lại + cot_doi_noi_dung = tên cột đã đổi.
  if tg_table_name = 'ban_ghi' then
    v_nd_moi := (select coalesce(jsonb_object_agg(k, v_moi -> k), '{}'::jsonb) from unnest(k_nd) k where v_moi ? k);
    v_nd_cu  := (select coalesce(jsonb_object_agg(k, v_cu -> k), '{}'::jsonb) from unnest(k_nd) k where v_cu ? k);
    v_cot_nd := (select coalesce(jsonb_agg(k), '[]'::jsonb) from unnest(k_nd) k
                 where case when tg_op = 'UPDATE' then (v_moi -> k) is distinct from (v_cu -> k) else (v_moi ->> k) is not null end);
    v_moi := v_moi - k_nd;
    v_cu := v_cu - k_nd;
    if jsonb_array_length(v_cot_nd) > 0 then v_moi := v_moi || jsonb_build_object('cot_doi_noi_dung', v_cot_nd); end if;
    v_ghi_nd := jsonb_array_length(v_cot_nd) > 0;
  end if;
  if tg_table_name in ('nhan_vien_rieng_tu', 'nguoi_phu_thuoc') then
    v_moi := jsonb_build_object('cot_doi', (
      select coalesce(jsonb_agg(k), '[]'::jsonb) from jsonb_object_keys(v_moi) k
      where k not in ('id', 'nhan_vien_id', 'he_sinh_thai_id', 'tao_luc')
        and (v_moi -> k) is distinct from coalesce(v_cu -> k, 'null'::jsonb)));
    v_cu := null;
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, nhan_vien_id, he_sinh_thai_id, ly_do)
  values (
    auth.uid(), tg_table_name,
    coalesce(v_dong ->> 'id', v_dong ->> 'nhan_vien_id', (v_dong ->> 'vai_tro') || ':' || (v_dong ->> 'quyen'), v_dong ->> 'ma', ''),
    tg_op, v_cu, v_moi,
    case when tg_table_name = 'cong_ty' then (v_dong ->> 'id')::uuid else (v_dong ->> 'cong_ty_id')::uuid end,
    case when tg_table_name = 'nhan_vien' then (v_dong ->> 'id')::uuid else (v_dong ->> 'nhan_vien_id')::uuid end,
    coalesce((v_dong ->> 'he_sinh_thai_id')::uuid,
             (select c.he_sinh_thai_id from public.cong_ty c where c.id = (v_dong ->> 'cong_ty_id')::uuid)),
    nullif(current_setting('app.ly_do', true), '')
  ) returning id into v_nk;
  if v_ghi then
    insert into public.nhat_ky_ca_nhan (nhat_ky_id, nhan_vien_id, he_sinh_thai_id, truoc, sau)
    values (v_nk, (v_dong ->> 'id')::uuid, (v_dong ->> 'he_sinh_thai_id')::uuid, nullif(v_ca_cu, '{}'::jsonb), nullif(v_ca_moi, '{}'::jsonb));
  end if;
  if v_ghi_nd then
    insert into public.nhat_ky_ban_ghi_noi_dung (nhat_ky_id, ban_ghi_id, doi_tac_id, luc, truoc, sau)
    values (v_nk, (v_dong ->> 'id')::uuid, (v_dong ->> 'doi_tac_id')::uuid, now(), nullif(v_nd_cu, '{}'::jsonb), nullif(v_nd_moi, '{}'::jsonb));
  end if;
  return null;
end $$;

-- Lịch sử một thẻ kèm tiêu đề / mô tả cũ, mới: chỉ người xem được thẻ (không cần nhat_ky.xem)
create function public.lich_su_ban_ghi(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then
    raise exception 'Không có quyền xem bản ghi này' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(x order by (x ->> 'luc') desc, (x ->> 'id')::bigint desc) from (
      select jsonb_build_object('id', n.id, 'luc', n.luc,
               'nguoi', case when n.nguoi is null then 'Hệ thống' else coalesce(nv.ho_ten, 'Người dùng khác') end,
               'hanh_dong', n.hanh_dong, 'truoc', n.truoc, 'sau', n.sau, 'ly_do', n.ly_do,
               'noi_dung_truoc', c.truoc, 'noi_dung_sau', c.sau) x
      from public.nhat_ky n
      left join public.nhat_ky_ban_ghi_noi_dung c on c.nhat_ky_id = n.id
      left join public.nhan_vien nv on nv.auth_user_id = n.nguoi
      where n.bang = 'ban_ghi' and n.ban_ghi_id = p_ban_ghi::text
      order by n.luc desc, n.id desc limit 200) s), '[]'::jsonb);
end $$;

-- Dữ liệu CŨ: chép tieu_de / mo_ta của mọi dòng nhat_ky bang = 'ban_ghi' sang nhat_ky_ban_ghi_noi_dung rồi gỡ khỏi nhat_ky
-- (kèm khoá cot_doi_noi_dung). ĐÂY LÀ THAO TÁC ĐỔI DỮ LIỆU NHẬT KÝ CŨ (giá trị được chuyển, không mất). Chạy lại được (dòng đã gỡ thì
-- bỏ qua). Chỉ gỡ dòng đã chép được. Trả số dòng đã chuyển.
create function public.chuyen_nhat_ky_ban_ghi_cu() returns bigint
language plpgsql security definer set search_path = '' as $$
declare
  k_nd text[] := array['tieu_de', 'mo_ta'];
  k_uuid constant text := '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
  v_n bigint;
begin
  insert into public.nhat_ky_ban_ghi_noi_dung (nhat_ky_id, ban_ghi_id, doi_tac_id, luc, truoc, sau)
  select n.id, n.ban_ghi_id::uuid,
         case when coalesce(n.sau ->> 'doi_tac_id', n.truoc ->> 'doi_tac_id') ~ k_uuid
              then coalesce(n.sau ->> 'doi_tac_id', n.truoc ->> 'doi_tac_id')::uuid end,
         n.luc,
         (select jsonb_object_agg(e.key, e.value) from jsonb_each(n.truoc) e where e.key = any (k_nd)),
         (select jsonb_object_agg(e.key, e.value) from jsonb_each(n.sau) e where e.key = any (k_nd))
  from public.nhat_ky n
  where n.bang = 'ban_ghi' and n.ban_ghi_id ~ k_uuid and (n.truoc ?| k_nd or n.sau ?| k_nd)
    and not exists (select 1 from public.nhat_ky_ban_ghi_noi_dung c where c.nhat_ky_id = n.id);
  get diagnostics v_n = row_count;
  update public.nhat_ky n set
    sau = (coalesce(n.sau, '{}'::jsonb) - k_nd) || coalesce((
            select jsonb_build_object('cot_doi_noi_dung', jsonb_agg(k)) from unnest(k_nd) k
            where case when n.truoc is not null then (n.sau -> k) is distinct from (n.truoc -> k) else (n.sau ->> k) is not null end), '{}'::jsonb),
    truoc = n.truoc - k_nd
  where n.bang = 'ban_ghi' and (n.truoc ?| k_nd or n.sau ?| k_nd)
    and exists (select 1 from public.nhat_ky_ban_ghi_noi_dung c where c.nhat_ky_id = n.id);
  return v_n;
end $$;
select public.chuyen_nhat_ky_ban_ghi_cu();

-- ═════════════ 5. PII-5: ẩn danh khách ═════════════
create function public.an_danh_khach(p_doi_tac uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  d public.doi_tac; v_ids uuid[]; v_the uuid[]; v_ly_do text := trim(coalesce(p_ly_do, ''));
  k_nd text[] := array['tieu_de', 'mo_ta'];
begin
  select * into d from public.doi_tac where id = p_doi_tac for update;
  -- không tồn tại và không đủ quyền cho CÙNG một lỗi (không dò được khách có thật hay không)
  if not found or d.he_sinh_thai_id not in (select public.hst_toi_quan_tri()) then
    raise exception 'Chỉ quản trị hệ sinh thái mới ẩn danh được khách' using errcode = '42501';
  end if;
  if length(v_ly_do) not between 5 and 500 then
    raise exception 'Cần ghi căn cứ ẩn danh khách, 5–500 ký tự (ví dụ: đơn yêu cầu xoá dữ liệu ngày …)';
  end if;
  if d.an_danh_luc is not null then raise exception 'Khách này đã được ẩn danh'; end if;

  -- (a) khách + mọi bản chép (nguon_doi_tac_id của 580, thẻ nối chuyen_cong_ty), cùng hệ sinh thái, theo cả hai chiều
  with recursive canh(a, b) as (
    select x.id, x.nguon_doi_tac_id from public.doi_tac x where x.nguon_doi_tac_id is not null
    union all select x.nguon_doi_tac_id, x.id from public.doi_tac x where x.nguon_doi_tac_id is not null
    union all select b1.doi_tac_id, b2.doi_tac_id from public.ban_ghi b1
      join public.ban_ghi_lien_ket lk on lk.nguon_id = b1.id and lk.canh_id = 'chuyen_cong_ty'
      join public.ban_ghi b2 on b2.id = lk.dich_id
      where b1.doi_tac_id is not null and b2.doi_tac_id is not null
    union all select b2.doi_tac_id, b1.doi_tac_id from public.ban_ghi b1
      join public.ban_ghi_lien_ket lk on lk.nguon_id = b1.id and lk.canh_id = 'chuyen_cong_ty'
      join public.ban_ghi b2 on b2.id = lk.dich_id
      where b1.doi_tac_id is not null and b2.doi_tac_id is not null),
  tap(id) as (
    select d.id
    union
    select c.b from tap t join canh c on c.a = t.id)
  select array_agg(t.id) into v_ids from tap t join public.doi_tac x on x.id = t.id where x.he_sinh_thai_id = d.he_sinh_thai_id;

  -- căn cứ không được chứa tên / email / SĐT của khách gốc HOẶC bất kỳ bản chép nào (nhật ký lưu nguyên văn). SĐT so theo 9 số cuối sau khi bỏ
  -- mọi ký tự không phải số (0912 345 678, 0912.345.678, +84 912-345-678 đều trúng).
  if exists (select 1 from public.doi_tac x where x.id = any (v_ids) and (
       (length(trim(x.ten)) >= 2 and position(lower(trim(x.ten)) in lower(v_ly_do)) > 0)
       or (length(trim(coalesce(x.email, ''))) >= 3 and position(lower(trim(x.email)) in lower(v_ly_do)) > 0)
       or (length(regexp_replace(coalesce(x.sdt, ''), '[^0-9]', '', 'g')) >= 9
           and position(right(regexp_replace(x.sdt, '[^0-9]', '', 'g'), 9) in regexp_replace(v_ly_do, '[^0-9]', '', 'g')) > 0))) then
    raise exception 'Căn cứ không được chứa tên, email hoặc SĐT của khách (nhật ký sẽ lưu nguyên văn)';
  end if;

  -- (b) thẻ gắn các khách đó + thẻ nối với chúng qua quy trình (bàn giao chép nguyên tiêu đề, không chép doi_tac_id)
  with recursive the(id) as (
    select b.id from public.ban_ghi b where b.doi_tac_id = any (v_ids)
    union
    select bb.id from the t
      join public.ban_ghi_lien_ket lk on lk.nguon_id = t.id or lk.dich_id = t.id
      join public.ban_ghi bb on bb.id = case when lk.nguon_id = t.id then lk.dich_id else lk.nguon_id end
      where bb.doi_tac_id is null or bb.doi_tac_id = any (v_ids))
  select coalesce(array_agg(id), '{}') into v_the from the;

  -- tin vào thô của khách (payload chứa id người gửi, đôi khi cả tên / nội dung): xoá hẳn
  delete from public.tin_vao t using public.doi_tac_kenh k
  where k.doi_tac_id = any (v_ids) and t.kenh = k.kenh and t.tai_khoan = k.tai_khoan and length(k.ma) >= 6
    and (position(k.ma in t.du_lieu::text) > 0 or position(k.ma in t.ma_su_kien) > 0);

  -- nội dung tin nhắn: xoá (tin chờ gửi đi thì đánh dấu lỗi để thợ gửi không gửi tin rỗng)
  update public.kh_tin_nhan t set noi_dung = null, tep = '[]'::jsonb,
    trang_thai = case when t.trang_thai = 'dang_gui' then 'loi' else t.trang_thai end,
    loi = case when t.trang_thai = 'dang_gui' then 'Khách đã ẩn danh' else null end
  from public.kh_hoi_thoai h where h.id = t.hoi_thoai_id and h.doi_tac_id = any (v_ids);

  -- định danh trên kênh (PSID / Zalo ID) cũng là dữ liệu cá nhân: thay bằng mã vô nghĩa duy nhất (SAU bước xoá tin_vao ở trên, bước đó dùng ma cũ).
  -- Khách nhắn lại sẽ là khách MỚI (ghi_tin_khach tra theo ma), không nối vào hồ sơ đã ẩn danh; hộp thư không gửi ra được cho bản này.
  update public.doi_tac_kenh set ten_hien_thi = null, ma = 'an_danh:' || gen_random_uuid() where doi_tac_id = any (v_ids);

  update public.doi_tac set ten = 'Khách đã ẩn danh #' || left(replace(id::text, '-', ''), 8),
    sdt = null, email = null, dia_chi = null, ghi_chu = null, an_danh_luc = now(), cap_nhat_luc = now()
  where id = any (v_ids);

  -- thẻ: tiêu đề + mô tả. Trigger nhật ký sẽ ghi một dòng (chỉ tên cột) và bản giá trị cũ → xoá bản giá trị ngay dưới.
  perform set_config('app.ly_do', 'Ẩn danh khách', true);
  update public.ban_ghi set tieu_de = 'Khách đã ẩn danh #' || so, mo_ta = null where id = any (v_the);

  -- bình luận trên thẻ (nhân viên hay ghi tên / SĐT khách vào đây): giữ dòng thời gian, thay nội dung
  update public.ban_ghi_binh_luan set noi_dung = '(đã ẩn danh)' where ban_ghi_id = any (v_the);

  delete from public.nhat_ky_ban_ghi_noi_dung where ban_ghi_id = any (v_the) or doi_tac_id = any (v_ids);
  -- nhật ký cũ chưa được chuyển (nếu còn) cũng bỏ hai khoá nội dung
  update public.nhat_ky set truoc = truoc - k_nd, sau = sau - k_nd
  where bang = 'ban_ghi' and ban_ghi_id = any (select x::text from unnest(v_the) x) and (truoc ?| k_nd or sau ?| k_nd);

  update public.thong_bao tb set noi_dung = public.ma_ban_ghi(b) || ' (khách đã ẩn danh)'
  from public.ban_ghi b where tb.ban_ghi_id = b.id and b.id = any (v_the);

  update public.tu_dong_nhat_ky set chi_tiet = null
  where doi_tac_id = any (v_ids) or hoi_thoai_id in (select h.id from public.kh_hoi_thoai h where h.doi_tac_id = any (v_ids));

  -- dấu vết của chính việc ẩn danh (không chứa dữ liệu cá nhân)
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'doi_tac', p_doi_tac::text, 'AN_DANH_KHACH',
          jsonb_build_object('so_khach', cardinality(v_ids), 'so_the', cardinality(v_the)), d.cong_ty_id, d.he_sinh_thai_id, v_ly_do);
end $$;

-- gui_tin_khach (bản 043) + không gửi tin cho hội thoại của khách đã ẩn danh (phòng thủ thêm: ma kênh đã bị thay)
create or replace function public.gui_tin_khach(p_hoi_thoai uuid, p_noi_dung text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare h public.kh_hoi_thoai; k public.ket_noi_kenh; v_id uuid; v_han timestamptz;
begin
  select * into h from public.kh_hoi_thoai where id = p_hoi_thoai for update;
  if not found or not public.quyen_hoi_thoai(h.id, 'sua') then raise exception 'Cần quyền sửa thẻ lead để trả lời' using errcode = '42501'; end if;
  if length(trim(coalesce(p_noi_dung, ''))) not between 1 and 2000 then raise exception 'Tin nhắn 1–2000 ký tự'; end if;
  if exists (select 1 from public.doi_tac d where d.id = h.doi_tac_id and d.an_danh_luc is not null) then
    raise exception 'Khách đã ẩn danh — không gửi tin được';
  end if;
  select * into k from public.ket_noi_kenh where id = h.ket_noi_id;
  if not k.dang_bat or k.trang_thai <> 'tot' then raise exception 'Kết nối "%" đang tắt hoặc cần kết nối lại', k.ten; end if;
  v_han := public.han_tra_loi(k.kenh, h.tin_cuoi_khach);
  if v_han is null or v_han < now() then
    raise exception '%', case k.kenh when 'zalo' then 'Đã quá 7 ngày kể từ tương tác cuối của khách — Zalo không cho OA nhắn tư vấn tiếp. Chờ khách nhắn lại.'
      else 'Đã quá 24 giờ kể từ tin cuối của khách — Facebook không cho Trang nhắn tiếp. Chờ khách nhắn lại.' end;
  end if;
  if exists (select 1 from public.kh_tin_nhan where hoi_thoai_id = h.id and chieu = 'ra' and noi_dung = trim(p_noi_dung)
             and nguoi_gui is not distinct from public.toi() and tao_luc > now() - interval '10 seconds') then
    raise exception 'Tin này vừa gửi — không gửi lại';
  end if;
  insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, luc, nguoi_gui, trang_thai)
  values (h.id, h.ban_ghi_id, 'ra', 'qlcv:' || gen_random_uuid(), trim(p_noi_dung), now(), public.toi(), 'dang_gui')
  returning id into v_id;
  update public.kh_hoi_thoai set tin_cuoi_luc = now(), doc_luc = now() where id = h.id;   -- trả lời = đã đọc
  return v_id;
end $$;

-- ═════════════ 6. Quyền thực thi ═════════════
revoke execute on function public.ma_ban_ghi(public.ban_ghi), public.co_quyen_ban_ghi_cua(uuid, uuid, text), public.thong_bao_pii4(),
  public.chuyen_nhat_ky_ban_ghi_cu() from public, anon, authenticated;
revoke execute on function public.lich_su_ban_ghi(uuid), public.an_danh_khach(uuid, text) from public, anon;
grant execute on function public.lich_su_ban_ghi(uuid), public.an_danh_khach(uuid, text) to authenticated;
-- gui_thong_bao, luong_den, chuyen_lead_noi_bo, tao_the_khach, ghi_nhat_ky: create or replace giữ nguyên quyền cũ

insert into public.schema_migrations (ten) values ('584_du_lieu_khach_nhat_ky_thong_bao');
commit;
