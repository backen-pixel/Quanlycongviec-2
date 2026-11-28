-- 359 — Nhật ký không xoá / sửa / làm rỗng được.
-- Bước 1 — Móng — ADR-QLCV2-02 §5.1, K5 (T-454; đối chiếu T-451 T4-01; luật "sổ / nhật ký" T-452).
--
-- 1. Sáu bảng nhật ký: nhat_ky, luong_nhat_ky, tu_dong_nhat_ky, nhat_ky_tien, nhat_ky_ca_nhan, nhat_ky_ban_ghi_noi_dung.
--    Trigger BEFORE UPDATE / DELETE (từng dòng) và BEFORE TRUNCATE (cả câu) báo lỗi "Nhật ký không được sửa / xoá".
--    Chặn MỌI role, kể cả service_role và chủ bảng (RLS / grant không chặn được service_role; trigger thì chặn).
--    NGOẠI LỆ có kiểm soát: chỉ các hàm SECURITY DEFINER ghi DẤU THEO GIAO DỊCH vào bảng public._cho_sua_nhat_ky (khoá = txid_current()) NGAY TRƯỚC câu sửa / xoá nhật ký
--    và xoá dấu NGAY SAU: an_danh_hoa (354), an_danh_khach (356), chuyen_nhat_ky_ca_nhan_cu (351), chuyen_nhat_ky_ban_ghi_cu (356), và gop_doi_tac (369, nhóm C).
--    Bảng dấu: thu hết quyền của public / anon / authenticated / service_role, BẬT RLS, KHÔNG có policy — client không đọc / ghi được (kể cả service_role).
--    Trước đây dùng cờ phiên app.cho_sua_nhat_ky: thao tác khoá ngoại (SET NULL / CASCADE) chạy dưới quyền chủ bảng nên một phiên tự đặt cờ rồi XOÁ bản ghi cha là vượt được
--    kiểm current_user (Codex tái hiện) → bỏ hẳn cờ; trigger chặn là SECURITY DEFINER và chỉ tin dấu giao dịch.
--    Hệ quả của việc chặn từng dòng: xoá cha có ON DELETE CASCADE / SET NULL tới nhật ký (cong_ty, ket_noi_kenh, kh_hoi_thoai,
--    ban_ghi, doi_tac) sẽ lỗi khi còn dòng nhật ký — đúng ý "nhật ký không mất"; không đổi khoá ngoại ở đây.
-- 2. nhat_ky.cong_ty_id: KHÔNG đặt NOT NULL — bảng cấp hệ sinh thái (khu_vuc, vai_tro, module, khoi…) và đăng nhập sai
--    (email lạ, không gắn người) hợp lệ không có công ty. Thay vào đó trigger BEFORE INSERT: nếu bảng nguồn (cột bang) CÓ cột
--    cong_ty_id mà dòng nhật ký thiếu cong_ty_id → lỗi, khi cột nguồn NOT NULL hoặc bản ghi nguồn có giá trị. Chỉ áp cho dòng MỚI.
--    Làm lại phần dòng cũ thiếu cong_ty_id (nếu bản ghi cũ còn giữ cong_ty_id trong truoc / sau) trước khi bật trigger.
-- 3. Bỏ việc xoá nhật ký tự động sau 30 ngày: ghi_nk_tu_dong (bản 042) bỏ câu delete ... interval '30 days'.
--    Ranh giới: bảng dữ liệu TẠM không phải nhật ký (tin_vao, hàng đợi…) không đụng tới ở migration này.
-- 4. Tắt việc xoá 30 ngày trên CSDL thật là hành động của anh (ngoài mã) — xem .team/phat-trien/T-454-K5.md.
begin;

-- ═════════════ 1. Dòng cũ thiếu cong_ty_id → điền từ bản ghi nguồn (trigger chưa bật nên sửa được) ═════════════
-- ép kiểu chỉ trong CASE sau khi khớp regex (SQL không bảo đảm thứ tự AND; soát K5-1)
with ung_vien as materialized (
  select n.id, coalesce(n.sau, n.truoc) ->> 'cong_ty_id' as ct
  from public.nhat_ky n where n.cong_ty_id is null
), hop_le as materialized (
  select id, case when ct ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then ct::uuid end as ct
  from ung_vien
)
update public.nhat_ky n set cong_ty_id = h.ct
from hop_le h
where n.id = h.id and h.ct is not null
  and exists (select 1 from public.cong_ty c where c.id = h.ct);

-- ═════════════ 2. Hàm chặn sửa / xoá / làm rỗng ═════════════
-- SECURITY INVOKER có chủ đích: current_user phải là role đang chạy (trong hàm definer = chủ hàm; client = role client).
create table public._cho_sua_nhat_ky (txid bigint primary key);
revoke all on public._cho_sua_nhat_ky from public, anon, authenticated, service_role;
alter table public._cho_sua_nhat_ky enable row level security;   -- không policy: chỉ chủ bảng (hàm DEFINER) ghi / đọc

-- SECURITY DEFINER có chủ đích: đọc bảng dấu (client không có quyền). Quyền ngoại lệ do DẤU giao dịch quyết, không do current_user.
create function public.chan_sua_nhat_ky() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current()) then
    return case when tg_op = 'DELETE' then old else new end;   -- chỉ lối ngoại lệ (hàm ẩn danh / chuyển nhật ký cũ / gộp khách)
  end if;
  raise exception 'Nhật ký không được sửa / xoá' using errcode = '42501';
end $$;

-- Dòng nhật ký mới của bảng có cong_ty_id phải mang cong_ty_id.
create function public.bat_cong_ty_nhat_ky() returns trigger
language plpgsql set search_path = '' as $$
declare v_cot pg_catalog.pg_attribute; v_dong jsonb := coalesce(new.sau, new.truoc);
begin
  if new.cong_ty_id is not null then return new; end if;
  select a.* into v_cot from pg_catalog.pg_attribute a
  where a.attrelid = to_regclass('public.' || quote_ident(new.bang)) and a.attname = 'cong_ty_id' and not a.attisdropped;
  if found and (v_cot.attnotnull or (v_dong ->> 'cong_ty_id') is not null) then
    raise exception 'Dòng nhật ký của bảng % phải có cong_ty_id', new.bang using errcode = '23502';
  end if;
  return new;
end $$;

revoke execute on function public.chan_sua_nhat_ky(), public.bat_cong_ty_nhat_ky() from public, anon, authenticated;

create trigger chan_sua_xoa before update or delete on public.nhat_ky for each row execute function public.chan_sua_nhat_ky();
create trigger chan_rong before truncate on public.nhat_ky for each statement execute function public.chan_sua_nhat_ky();
create trigger chan_sua_xoa before update or delete on public.luong_nhat_ky for each row execute function public.chan_sua_nhat_ky();
create trigger chan_rong before truncate on public.luong_nhat_ky for each statement execute function public.chan_sua_nhat_ky();
create trigger chan_sua_xoa before update or delete on public.tu_dong_nhat_ky for each row execute function public.chan_sua_nhat_ky();
create trigger chan_rong before truncate on public.tu_dong_nhat_ky for each statement execute function public.chan_sua_nhat_ky();
create trigger chan_sua_xoa before update or delete on public.nhat_ky_tien for each row execute function public.chan_sua_nhat_ky();
create trigger chan_rong before truncate on public.nhat_ky_tien for each statement execute function public.chan_sua_nhat_ky();
create trigger chan_sua_xoa before update or delete on public.nhat_ky_ca_nhan for each row execute function public.chan_sua_nhat_ky();
create trigger chan_rong before truncate on public.nhat_ky_ca_nhan for each statement execute function public.chan_sua_nhat_ky();
create trigger chan_sua_xoa before update or delete on public.nhat_ky_ban_ghi_noi_dung for each row execute function public.chan_sua_nhat_ky();
create trigger chan_rong before truncate on public.nhat_ky_ban_ghi_noi_dung for each statement execute function public.chan_sua_nhat_ky();

create trigger bat_cong_ty before insert on public.nhat_ky for each row execute function public.bat_cong_ty_nhat_ky();

-- ═════════════ 3. Bốn hàm ngoại lệ: thân hàm bản SAU CÙNG + cờ phiên quanh câu sửa / xoá nhật ký ═════════════
-- an_danh_hoa: bản 354
create or replace function public.an_danh_hoa(p_nv uuid, p_ly_do text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_dau boolean := false; v public.nhan_vien; v_auth uuid;
  -- khoá chứa dữ liệu định danh trong nhật ký cũ (truoc/sau của bảng nhan_vien, đăng nhập sai)
  k_ho_so text[] := array['ho_ten', 'email', 'so_dien_thoai', 'email_ca_nhan', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'dan_toc', 'auth_user_id'];
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.an_danh') then
    raise exception 'Không có quyền ẩn danh hoá hồ sơ này' using errcode = '42501';
  end if;
  -- ISO-1: người đích là quản trị HST → chỉ quản trị chính HST đó
  if exists (select 1 from public.quan_tri_he_sinh_thai q
             where q.nhan_vien_id = p_nv and q.he_sinh_thai_id not in (select public.hst_toi_quan_tri())) then
    raise exception 'Không có quyền ẩn danh hoá hồ sơ này' using errcode = '42501';
  end if;
  -- ISO-1: không hoàn tác → quản trị HST của người đó, hoặc có quyền ẩn danh ở MỌI công ty người đó từng thuộc
  if not exists (select 1 from public.nhan_vien n where n.id = p_nv and n.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
     and exists (select 1 from (select distinct cong_ty_id from public.thanh_vien where nhan_vien_id = p_nv) ct
                 where not public.co_quyen_tren_nv_tai(p_nv, ct.cong_ty_id, 'nhan_vien.an_danh')) then
    raise exception 'Người này từng thuộc công ty mà bạn không có quyền — cần quản trị hệ sinh thái ẩn danh hoá' using errcode = '42501';
  end if;
  select * into v from public.nhan_vien where id = p_nv for update;
  if v.trang_thai <> 'nghi_viec' then raise exception 'Chỉ ẩn danh hoá được người đã nghỉ việc'; end if;
  if v.da_an_danh_luc is not null then raise exception 'Hồ sơ này đã được ẩn danh hoá'; end if;
  if coalesce(trim(p_ly_do), '') = '' then raise exception 'Cần ghi căn cứ ẩn danh hoá (ví dụ: đơn yêu cầu xoá dữ liệu ngày …)'; end if;
  v_auth := v.auth_user_id;

  -- 354: cờ phiên (chỉ trong giao dịch) cho trigger chan_doi_email: đặt email = null ở đây không bị chặn
  perform set_config('app.dang_an_danh', '1', true);
  update public.nhan_vien set
    ho_ten = 'Nhân viên đã ẩn danh ' || ma_nv, email = null, so_dien_thoai = null, email_ca_nhan = null,
    ngay_sinh = null, gioi_tinh = null, quoc_tich = null, dan_toc = null, auth_user_id = null,
    da_an_danh_luc = now()
  where id = p_nv;
  perform set_config('app.dang_an_danh', '', true);

  -- giữ lương / loại hợp đồng / BHXH (số tiền) để đối chiếu sổ sách; xoá mọi thứ trỏ về một con người cụ thể
  update public.nhan_vien_rieng_tu set
    cccd = null, ngay_cap_cccd = null, noi_cap_cccd = null, ma_so_thue = null, so_so_bhxh = null,
    ngan_hang = null, so_tai_khoan = null, dia_chi = null, lien_he_khan_cap = null
  where nhan_vien_id = p_nv;

  -- lọc nhật ký cũ (ngoại lệ hợp pháp duy nhất cho "nhật ký không sửa"): bỏ các khoá định danh
  v_dau := not exists (select 1 from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current());   -- chỉ xoá dấu nếu CHÍNH lần gọi này tạo dấu (gọi lồng không xoá dấu của hàm ngoài)
  insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;   -- 359: dấu giao dịch — chỉ hàm DEFINER này ghi, xoá ngay sau câu sửa / xoá nhật ký
  update public.nhat_ky set truoc = truoc - k_ho_so, sau = sau - k_ho_so
  where nhan_vien_id = p_nv and bang = 'nhan_vien';
  update public.nhat_ky set ban_ghi_id = p_nv::text, sau = sau - array['email', 'ip', 'thiet_bi']
  where nhan_vien_id = p_nv and hanh_dong in ('DANG_NHAP_SAI', 'DANG_NHAP');

  -- 351: bản chép 5 khoá cá nhân trong nhat_ky_ca_nhan cũng xoá luôn
  delete from public.nhat_ky_ca_nhan where nhan_vien_id = p_nv;
  if v_dau then delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current(); end if;

  -- dấu vết của chính việc ẩn danh (không chứa dữ liệu cá nhân)
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, nhan_vien_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'nhan_vien', p_nv::text, 'AN_DANH', p_nv, v.he_sinh_thai_id, p_ly_do);
  return v_auth; -- backend xoá tài khoản Supabase Auth này
end $$;

-- an_danh_khach: bản 356
create or replace function public.an_danh_khach(p_doi_tac uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare v_dau boolean := false;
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

  -- (a) khách + mọi bản chép (nguon_doi_tac_id của 352, thẻ nối chuyen_cong_ty), cùng hệ sinh thái, theo cả hai chiều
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

  -- thông báo của thẻ (không phải nhật ký): làm TRƯỚC vùng dấu — vùng dấu chỉ bao đúng các câu sửa / xoá nhật ký
  update public.thong_bao tb set noi_dung = public.ma_ban_ghi(b) || ' (khách đã ẩn danh)'
  from public.ban_ghi b where tb.ban_ghi_id = b.id and b.id = any (v_the);

  v_dau := not exists (select 1 from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current());   -- chỉ xoá dấu nếu CHÍNH lần gọi này tạo dấu (gọi lồng không xoá dấu của hàm ngoài)
  insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;   -- 359: dấu giao dịch — chỉ hàm DEFINER này ghi, xoá ngay sau câu sửa / xoá nhật ký
  delete from public.nhat_ky_ban_ghi_noi_dung where ban_ghi_id = any (v_the) or doi_tac_id = any (v_ids);
  -- nhật ký cũ chưa được chuyển (nếu còn) cũng bỏ hai khoá nội dung
  update public.nhat_ky set truoc = truoc - k_nd, sau = sau - k_nd
  where bang = 'ban_ghi' and ban_ghi_id = any (select x::text from unnest(v_the) x) and (truoc ?| k_nd or sau ?| k_nd);

  update public.tu_dong_nhat_ky set chi_tiet = null
  where doi_tac_id = any (v_ids) or hoi_thoai_id in (select h.id from public.kh_hoi_thoai h where h.doi_tac_id = any (v_ids));
  if v_dau then delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current(); end if;

  -- dấu vết của chính việc ẩn danh (không chứa dữ liệu cá nhân)
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'doi_tac', p_doi_tac::text, 'AN_DANH_KHACH',
          jsonb_build_object('so_khach', cardinality(v_ids), 'so_the', cardinality(v_the)), d.cong_ty_id, d.he_sinh_thai_id, v_ly_do);
end $$;

-- chuyen_nhat_ky_ca_nhan_cu: bản 351 (gọi lại được; không còn dòng để chuyển thì trả 0)
create or replace function public.chuyen_nhat_ky_ca_nhan_cu() returns bigint
language plpgsql security definer set search_path = '' as $$
declare v_dau boolean := false;
  k_ca text[] := array['dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan'];
  v_n bigint;
begin
  insert into public.nhat_ky_ca_nhan (nhat_ky_id, nhan_vien_id, he_sinh_thai_id, luc, truoc, sau)
  select n.id, n.nhan_vien_id,
         coalesce(n.he_sinh_thai_id, (select v.he_sinh_thai_id from public.nhan_vien v where v.id = n.nhan_vien_id)),
         n.luc,
         (select jsonb_object_agg(e.key, e.value) from jsonb_each(n.truoc) e where e.key = any (k_ca)),
         (select jsonb_object_agg(e.key, e.value) from jsonb_each(n.sau) e where e.key = any (k_ca))
  from public.nhat_ky n
  where n.bang = 'nhan_vien' and n.nhan_vien_id is not null and (n.truoc ?| k_ca or n.sau ?| k_ca);
  get diagnostics v_n = row_count;
  v_dau := not exists (select 1 from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current());   -- chỉ xoá dấu nếu CHÍNH lần gọi này tạo dấu (gọi lồng không xoá dấu của hàm ngoài)
  insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;   -- 359: dấu giao dịch — chỉ hàm DEFINER này ghi, xoá ngay sau câu sửa / xoá nhật ký
  update public.nhat_ky set truoc = truoc - k_ca, sau = sau - k_ca
  where bang = 'nhan_vien' and (truoc ?| k_ca or sau ?| k_ca);
  if v_dau then delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current(); end if;
  return v_n;
end $$;

-- chuyen_nhat_ky_ban_ghi_cu: bản 356
create or replace function public.chuyen_nhat_ky_ban_ghi_cu() returns bigint
language plpgsql security definer set search_path = '' as $$
declare v_dau boolean := false;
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
  v_dau := not exists (select 1 from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current());   -- chỉ xoá dấu nếu CHÍNH lần gọi này tạo dấu (gọi lồng không xoá dấu của hàm ngoài)
  insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;   -- 359: dấu giao dịch — chỉ hàm DEFINER này ghi, xoá ngay sau câu sửa / xoá nhật ký
  update public.nhat_ky n set
    sau = (coalesce(n.sau, '{}'::jsonb) - k_nd) || coalesce((
            select jsonb_build_object('cot_doi_noi_dung', jsonb_agg(k)) from unnest(k_nd) k
            where case when n.truoc is not null then (n.sau -> k) is distinct from (n.truoc -> k) else (n.sau ->> k) is not null end), '{}'::jsonb),
    truoc = n.truoc - k_nd
  where n.bang = 'ban_ghi' and (n.truoc ?| k_nd or n.sau ?| k_nd)
    and exists (select 1 from public.nhat_ky_ban_ghi_noi_dung c where c.nhat_ky_id = n.id);
  if v_dau then delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current(); end if;
  return v_n;
end $$;

-- ═════════════ 4. Bỏ xoá nhật ký tự động 30 ngày ═════════════
-- ghi_nk_tu_dong: bản 042 bỏ câu delete ... interval '30 days'
create or replace function public.ghi_nk_tu_dong(k public.ket_noi_kenh, p_hoi_thoai uuid, p_doi_tac uuid, p_viec text, p_kq text, p_chi_tiet text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  insert into public.tu_dong_nhat_ky (he_sinh_thai_id, cong_ty_id, ket_noi_id, hoi_thoai_id, doi_tac_id, viec, ket_qua, chi_tiet)
  values (k.he_sinh_thai_id, k.cong_ty_id, k.id, p_hoi_thoai, p_doi_tac, p_viec, p_kq,
          left(case when p_viec = 'tim_sdt' then public.che_sdt(p_chi_tiet) else p_chi_tiet end, 300));   -- không lưu số đầy đủ
end $$;

insert into public.schema_migrations (ten) values ('359_nhat_ky_khong_xoa');
commit;
