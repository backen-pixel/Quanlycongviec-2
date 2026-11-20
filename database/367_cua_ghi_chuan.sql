-- 367 — Cửa ghi chuẩn (khuôn chung cho thao tác ghi nghiệp vụ) + hồi tố nhóm LƯƠNG.
-- Bước 1 — Móng — ADR-QLCV2-02 §5.1, K7; mặc định T-453b (đặc tả QLCV2-B1-cua-ghi-chuan.md mục 12).
--
-- Khuôn (thứ tự trong mỗi cửa ghi; không khối EXCEPTION nuốt lỗi, không raise 40001 / 40P01):
--   1. người = public.toi_hoac_chan() (toi() null → 42501 CHUA_DANG_NHAP); không nhận tham số người.
--   2. khoá dòng (FOR UPDATE) hoặc khoá advisory khi đối tượng có thể chưa có; không thấy → 42501 (không lộ tồn tại).
--   3. quyền + công ty trên dòng đã khoá → 42501.
--   4. chống trùng: public.yeu_cau_bat_dau(request_id, tên hàm, công ty, đầu vào) — SAU kiểm quyền (replay vẫn kiểm quyền).
--      Đã có cùng tên hàm + công ty + băm đầu vào → trả NGUYÊN kết quả cũ, lap_lai = true, không ghi lần hai.
--      Khác → 55000 REQUEST_DA_DUNG.
--   5. phiên bản: p_version khác version hiện tại → public.nem_lech_phien_ban() (PT409 LECH_PHIEN_BAN; một chỗ ném).
--   6. luật nghiệp vụ (giữ nguyên luật cũ của hàm) → ghi, version = version + 1.
--   7. nhật ký trong CÙNG giao dịch (nhat_ky.request_id, version_truoc, version_sau; nguoi = auth.uid() như mọi dòng cũ).
--   8. public.yeu_cau_xong(request_id, {id, version, trang_thai}) → trả {id, version, trang_thai, lap_lai:false}.
--   Lỗi ở bất kỳ bước nào → cả giao dịch lui, kể cả dòng yeu_cau_ghi (gửi lại cùng request_id được xử lý như lần đầu).
--
-- Hồi tố có chủ đích (ADR §5.1 "hàm ghi lương: chốt kỳ, phiếu lương"): 4 cửa, đổi chữ ký (drop + create), thân = bản SAU CÙNG
--   tinh_ky_luong (050:429), sua_phieu_luong (050:259), chot_ky_luong (050:470), mo_chot_ky_luong (011:393) + các bước khuôn.
--   Luật cũ giữ nguyên từng dòng (đánh dấu "050" / "011" như bản gốc). Hàm nội bộ kiem_ky_mo / tinh_lai_phieu không đổi.
-- Nhóm ma trận quyền (luu_vai_tro, dat_quyen_vai_tro, xoa_vai_tro, dat_quyen_rieng — bản 366) = K7b, phiếu sau.
--
-- Quyết định nhỏ:
--   • yeu_cau_ghi: RLS bật, KHÔNG FORCE (theo kết quả K6: FORCE không thêm lớp chặn khi chủ có BYPASSRLS, và làm hàm DEFINER
--     ghi 0 dòng khi không có). Không khoá ngoại (dọn / ẩn danh không bị chặn). Giữ tối thiểu 30 ngày: hàm dọn
--     don_yeu_cau_ghi() chỉ cho chủ CSDL / service, KHÔNG tự chạy (mặc định đặc tả mục 9 câu 4: không xoá tự động).
--   • version: ky_luong, phieu_luong. Trigger giu_version chặn sửa version ngoài +1. Sửa phiếu tăng cả version kỳ
--     (chốt dựa trên bảng lương đã cũ → PT409); Tính kỳ tăng version kỳ và mọi phiếu đã có.
--   • nhat_ky thêm 3 cột (không đụng dòng cũ). Lý do mở chốt vẫn là chữ (đã chặn SĐT / email / CCCD bằng trigger 364) — nợ chặng 2.
begin;

-- ═════════════ 1. Nhật ký: mã yêu cầu + phiên bản trước / sau ═════════════
alter table public.nhat_ky
  add column request_id uuid,
  add column version_truoc int,
  add column version_sau int;

-- ═════════════ 2. Bảng yeu_cau_ghi ═════════════
create table public.yeu_cau_ghi (
  nhan_vien_id uuid not null,                      -- = toi() ở server
  request_id uuid not null,                        -- client sinh cho MỖI ý định ghi, gửi lại khi thử lại
  cong_ty_id uuid not null,                        -- lấy từ dòng đã khoá / tham số đã kiểm quyền
  ten_ham text not null check (ten_ham ~ '^[a-z][a-z0-9_]{1,59}$'),
  bang_hash text not null check (bang_hash ~ '^[0-9a-f]{64}$'),   -- sha256 của đầu vào (bỏ khoá request_id)
  ket_qua jsonb check (ket_qua is null or octet_length(ket_qua::text) <= 2048),
  tao_luc timestamptz not null default now(),
  xong_luc timestamptz,
  primary key (nhan_vien_id, request_id)
);
create index yeu_cau_ghi_nv_luc_idx on public.yeu_cau_ghi (nhan_vien_id, tao_luc desc, request_id desc);
create index yeu_cau_ghi_luc_idx on public.yeu_cau_ghi (tao_luc);
alter table public.yeu_cau_ghi enable row level security;
create policy doc on public.yeu_cau_ghi for select to authenticated
  using (nhan_vien_id = (select public.toi()) and cong_ty_id in (select public.cong_ty_cua_toi()));
revoke all on public.yeu_cau_ghi from public, anon, authenticated;
grant select on public.yeu_cau_ghi to authenticated;   -- ghi chỉ qua hàm

-- ═════════════ 3. Hàm tiện ích của khuôn (nội bộ) ═════════════
create function public.toi_hoac_chan() returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare v uuid := public.toi();
begin
  if v is null then
    raise exception 'Bạn chưa đăng nhập hoặc tài khoản không còn hiệu lực' using errcode = '42501', hint = 'CHUA_DANG_NHAP';
  end if;
  return v;
end $$;

-- Một chỗ ném lệch phiên bản. Đổi sang TB409 (ADR-0032 §4.1) = sửa hằng ở đây.
create function public.nem_lech_phien_ban() returns void
language plpgsql set search_path = '' as $$
begin
  raise exception 'Dữ liệu đã được người khác sửa — tải lại rồi lưu lại' using errcode = 'PT409', hint = 'LECH_PHIEN_BAN';
end $$;

-- Giữ yêu cầu: null = lần đầu (đã chèn dòng, giữ tới hết giao dịch); jsonb = kết quả cũ kèm lap_lai = true.
create function public.yeu_cau_bat_dau(p_request_id uuid, p_ten_ham text, p_cong_ty uuid, p_dau_vao jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_nv uuid := public.toi_hoac_chan(); v_bam text; r public.yeu_cau_ghi;
begin
  if p_request_id is null then
    raise exception 'Thiếu mã yêu cầu — tải lại trang rồi thử lại' using errcode = 'P0001', hint = 'THIEU_REQUEST_ID';
  end if;
  if octet_length(coalesce(p_dau_vao, 'null'::jsonb)::text) > 16384 then
    raise exception 'Dữ liệu gửi lên quá lớn' using errcode = 'P0001', hint = 'DU_LIEU_QUA_LON';
  end if;
  v_bam := encode(sha256(convert_to(coalesce(p_dau_vao - 'request_id', 'null'::jsonb)::text, 'UTF8')), 'hex');
  insert into public.yeu_cau_ghi (nhan_vien_id, request_id, cong_ty_id, ten_ham, bang_hash)
  values (v_nv, p_request_id, p_cong_ty, p_ten_ham, v_bam)
  on conflict (nhan_vien_id, request_id) do nothing;
  if found then return null; end if;
  select * into r from public.yeu_cau_ghi where nhan_vien_id = v_nv and request_id = p_request_id;
  if r.ten_ham is distinct from p_ten_ham or r.cong_ty_id is distinct from p_cong_ty or r.bang_hash is distinct from v_bam
     or r.ket_qua is null then
    raise exception 'Mã yêu cầu này đã dùng cho một thao tác khác — tải lại rồi thử lại' using errcode = '55000', hint = 'REQUEST_DA_DUNG';
  end if;
  return r.ket_qua || jsonb_build_object('lap_lai', true);
end $$;

-- Chốt yêu cầu: kết quả chỉ {id, version, trang_thai} (danh sách trắng, kiểu chặt, <= 2048 byte, không PII).
create function public.yeu_cau_xong(p_request_id uuid, p_ket_qua jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_nv uuid := public.toi_hoac_chan();
begin
  if jsonb_typeof(p_ket_qua) is distinct from 'object'
     or exists (select 1 from jsonb_object_keys(p_ket_qua) k where k not in ('id', 'version', 'trang_thai'))
     or jsonb_typeof(p_ket_qua -> 'id') is distinct from 'string'
     or (p_ket_qua ->> 'id') !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
     or jsonb_typeof(p_ket_qua -> 'version') is distinct from 'number'
     or (p_ket_qua ? 'trang_thai' and coalesce(p_ket_qua ->> 'trang_thai', '') !~ '^[a-z_]{1,30}$')
     or octet_length(p_ket_qua::text) > 2048 then
    raise exception 'Kết quả cửa ghi sai khuôn' using errcode = 'XX000';
  end if;
  update public.yeu_cau_ghi set ket_qua = p_ket_qua, xong_luc = now()
  where nhan_vien_id = v_nv and request_id = p_request_id and ket_qua is null;
  if not found then raise exception 'Yêu cầu ghi chưa được giữ' using errcode = 'XX000'; end if;
  return p_ket_qua || jsonb_build_object('lap_lai', false);
end $$;

-- Cột version chỉ tăng đúng 1 (hoặc giữ nguyên) mỗi lần UPDATE. Không đọc dữ liệu → INVOKER.
create function public.giu_version() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.version < old.version or new.version > old.version + 1 then
    raise exception 'Phiên bản chỉ tăng một mỗi lần ghi' using errcode = '42501', hint = 'CHI_GHI_VERSION';
  end if;
  return new;
end $$;

-- Dọn yêu cầu cũ (giữ tối thiểu 30 ngày). Không lịch tự chạy; chỉ chủ CSDL / service gọi tay khi cần.
create function public.don_yeu_cau_ghi(p_giu interval default interval '30 days') returns int
language plpgsql security definer set search_path = '' as $$
declare v int;
begin
  delete from public.yeu_cau_ghi where tao_luc < now() - greatest(coalesce(p_giu, interval '30 days'), interval '30 days');
  get diagnostics v = row_count;
  return v;
end $$;

-- ═════════════ 4. Cửa đọc: yêu cầu của tôi (có trần 25 / tối đa 100, con trỏ next) ═════════════
create function public.yeu_cau_cua_toi(p_gioi_han int default 25, p_sau_luc timestamptz default null, p_sau_id uuid default null)
returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_nv uuid := public.toi_hoac_chan(); v_n int := least(greatest(coalesce(p_gioi_han, 25), 1), 100); v jsonb; v_cuoi jsonb;
begin
  select coalesce(jsonb_agg(to_jsonb(d) order by d.tao_luc desc, d.request_id desc), '[]') into v from (
    select y.request_id, y.ten_ham, case when y.ket_qua is null then 'dang_xu_ly' else 'xong' end as trang_thai,
           y.tao_luc, y.xong_luc, y.ket_qua
    from public.yeu_cau_ghi y
    where y.nhan_vien_id = v_nv and y.cong_ty_id in (select public.cong_ty_cua_toi())
      and (p_sau_luc is null or (y.tao_luc, y.request_id) < (p_sau_luc, coalesce(p_sau_id, 'ffffffff-ffff-ffff-ffff-ffffffffffff'::uuid)))
    order by y.tao_luc desc, y.request_id desc
    limit v_n + 1) d;
  if jsonb_array_length(v) > v_n then
    v := v - v_n;                                   -- bỏ dòng thừa (dòng thứ n + 1)
    v_cuoi := v -> (v_n - 1);
    return jsonb_build_object('du_lieu', v, 'con_nua', true,
      'next', jsonb_build_object('sau_luc', v_cuoi -> 'tao_luc', 'sau_id', v_cuoi -> 'request_id'));
  end if;
  return jsonb_build_object('du_lieu', v, 'con_nua', false, 'next', null);
end $$;

-- ═════════════ 5. Cột version cho bảng lương ═════════════
alter table public.ky_luong add column version int not null default 1;
alter table public.phieu_luong add column version int not null default 1;
create trigger giu_version before update on public.ky_luong for each row execute function public.giu_version();
create trigger giu_version before update on public.phieu_luong for each row execute function public.giu_version();

-- ═════════════ 6. Hồi tố: 4 cửa ghi lương ═════════════
drop function public.tinh_ky_luong(uuid, date, boolean);
drop function public.sua_phieu_luong(uuid, jsonb);
drop function public.chot_ky_luong(uuid);
drop function public.mo_chot_ky_luong(uuid, text);

-- Tính / tính lại cả kỳ. Thân = bản 050 + khuôn K7. p_version = version kỳ client đang thấy (null khi kỳ chưa có).
create function public.tinh_ky_luong(p_request_id uuid, p_cong_ty uuid, p_thang date, p_version int, p_lay_lai_ho_so boolean default false)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_toi uuid := public.toi_hoac_chan();
  v_thang date := date_trunc('month', p_thang)::date; v_cuoi date; v_cc numeric; v_id uuid; v_nv uuid; k public.ky_luong;
  v_cu jsonb; v_truoc int; v_sau int;
begin
  if not public.co_quyen(p_cong_ty, 'luong.tinh') then raise exception 'Không có quyền tính lương' using errcode = '42501'; end if;
  if v_thang is null then raise exception 'Thiếu tháng tính lương' using errcode = 'P0001', hint = 'KHONG_HOP_LE'; end if;
  -- K7: hai lần tính cùng kỳ chạy lần lượt, kể cả khi kỳ chưa có dòng
  perform pg_advisory_xact_lock(hashtextextended('ky_luong:' || p_cong_ty::text || ':' || v_thang::text, 0));
  v_cu := public.yeu_cau_bat_dau(p_request_id, 'tinh_ky_luong', p_cong_ty, jsonb_build_object(
    'cong_ty', p_cong_ty, 'thang', v_thang, 'version', p_version, 'lay_lai_ho_so', coalesce(p_lay_lai_ho_so, false)));
  if v_cu is not null then return v_cu; end if;
  select * into k from public.ky_luong where cong_ty_id = p_cong_ty and thang = v_thang for update;
  if p_version is distinct from k.version then perform public.nem_lech_phien_ban(); end if;

  v_cuoi := (v_thang + interval '1 month - 1 day')::date;
  v_cc := public.cong_trong_khoang(p_cong_ty, v_thang, v_cuoi, false);
  if v_cc <= 0 then raise exception 'Lịch làm việc không có ngày công nào trong tháng'; end if;

  v_id := k.id;
  if v_id is null then
    insert into public.ky_luong (cong_ty_id, thang, cong_chuan) values (p_cong_ty, v_thang, v_cc) returning id, version into v_id, v_sau;
  else
    v_truoc := k.version;
    k := public.kiem_ky_mo(v_id);
    -- 050: kỳ đã từng chốt → lấy lại hồ sơ mới chỉ do quản trị HST, có nhật ký; kỳ chưa từng chốt: cờ không cần (đã luôn lấy hồ sơ mới)
    if p_lay_lai_ho_so and k.lan_chot_dau_luc is not null then
      if not exists (select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
        raise exception 'Kỳ này đã từng chốt: chỉ quản trị hệ sinh thái mới được tính lại theo hồ sơ mới' using errcode = '42501';
      end if;
      insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, nhan_vien_id, request_id)
      select auth.uid(), 'ky_luong', v_id::text, 'TINH_LAI_HO_SO', jsonb_build_object('thang', v_thang), p_cong_ty, c.he_sinh_thai_id, v_toi,
             p_request_id
      from public.cong_ty c where c.id = p_cong_ty;
    end if;
    update public.ky_luong set cong_chuan = v_cc, tinh_luc = now(), version = version + 1 where id = v_id returning version into v_sau;
    update public.phieu_luong set version = version + 1 where ky_luong_id = v_id;   -- K7: phiếu được tính lại → phiên bản mới
  end if;

  delete from public.phieu_luong pl where pl.ky_luong_id = v_id and not exists (
    select 1 from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
    where tv.nhan_vien_id = pl.nhan_vien_id and tv.cong_ty_id = p_cong_ty and tv.tu_ngay <= v_cuoi
      and (tv.den_ngay is null or tv.den_ngay >= v_thang) and n.ngay_vao <= v_cuoi and (n.ngay_nghi is null or n.ngay_nghi >= v_thang));
  for v_nv in
    select distinct tv.nhan_vien_id from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
    where tv.cong_ty_id = p_cong_ty and tv.tu_ngay <= v_cuoi and (tv.den_ngay is null or tv.den_ngay >= v_thang)
      and n.ngay_vao <= v_cuoi and (n.ngay_nghi is null or n.ngay_nghi >= v_thang)
  loop
    perform public.tinh_lai_phieu(v_id, v_nv, p_lay_lai_ho_so);
  end loop;

  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, request_id, version_truoc, version_sau)
  select auth.uid(), 'ky_luong', v_id::text, 'TINH', jsonb_build_object('thang', v_thang), p_cong_ty, c.he_sinh_thai_id,
         p_request_id, v_truoc, v_sau
  from public.cong_ty c where c.id = p_cong_ty;
  return public.yeu_cau_xong(p_request_id, jsonb_build_object('id', v_id, 'version', v_sau, 'trang_thai', 'nhap'));
end $$;

-- Sửa phần nhân sự nhập của một phiếu. Thân = bản 050 (012 + khối 050) + khuôn K7. p_version = version phiếu.
create function public.sua_phieu_luong(p_request_id uuid, p_id uuid, p_version int, p_du_lieu jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_toi uuid := public.toi_hoac_chan();
  p public.phieu_luong; k public.ky_luong; r public.phieu_luong; v_ky uuid; v_cu jsonb; v_sau int;
  -- khoá client không được gán (bị bỏ im lặng, 048:107)
  v_du jsonb := case when jsonb_typeof(p_du_lieu) = 'object'
                     then p_du_lieu - array['nguoi', 'nhan_vien_id', 'cong_ty_id', 'he_sinh_thai_id', 'version', 'trang_thai'] end;
begin
  if v_du is null then raise exception 'Dữ liệu phiếu lương không hợp lệ' using errcode = 'P0001', hint = 'KHONG_HOP_LE'; end if;
  select ky_luong_id into v_ky from public.phieu_luong where id = p_id;
  if not found then raise exception 'Không có quyền với kỳ lương này' using errcode = '42501'; end if;
  -- K7: khoá kỳ rồi phiếu (cùng thứ tự với tinh_ky_luong), kiểm quyền trên dòng đã khoá
  select * into k from public.ky_luong where id = v_ky for update;
  if not found or not public.co_quyen(k.cong_ty_id, 'luong.tinh') then
    raise exception 'Không có quyền với kỳ lương này' using errcode = '42501';
  end if;
  select * into p from public.phieu_luong where id = p_id for update;
  if not found then raise exception 'Không có quyền với kỳ lương này' using errcode = '42501'; end if;
  if p.nhan_vien_id = v_toi and not public.la_quan_tri_hst_cua_nv(p.nhan_vien_id) then   -- 050
    raise exception 'Không tự sửa phiếu lương của chính mình' using errcode = '42501';
  end if;
  v_cu := public.yeu_cau_bat_dau(p_request_id, 'sua_phieu_luong', k.cong_ty_id,
    jsonb_build_object('id', p_id, 'version', p_version, 'du_lieu', p_du_lieu));
  if v_cu is not null then return v_cu; end if;
  if p_version is distinct from p.version then perform public.nem_lech_phien_ban(); end if;

  k := public.kiem_ky_mo(p.ky_luong_id);
  r := jsonb_populate_record(p, v_du);
  update public.phieu_luong set phu_cap_chiu_thue = coalesce(r.phu_cap_chiu_thue, 0), phu_cap_khong_chiu_thue = coalesce(r.phu_cap_khong_chiu_thue, 0),
    thuong = coalesce(r.thuong, 0), khau_tru_khac = coalesce(r.khau_tru_khac, 0), ghi_chu = r.ghi_chu,
    tien_an_giua_ca = coalesce(r.tien_an_giua_ca, 0), huu_tri_tu_nguyen = coalesce(r.huu_tri_tu_nguyen, 0),
    version = version + 1
  where id = p_id returning version into v_sau;
  update public.ky_luong set version = version + 1 where id = k.id;   -- K7: bảng lương của kỳ đã đổi → chốt theo bản cũ bị PT409
  perform public.tinh_lai_phieu(p.ky_luong_id, p.nhan_vien_id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, nhan_vien_id, he_sinh_thai_id, request_id, version_truoc, version_sau)
  select auth.uid(), 'phieu_luong', p_id::text, 'UPDATE',
    jsonb_build_object('cot_doi', (select coalesce(jsonb_agg(key), '[]') from jsonb_object_keys(v_du) key
      where key in ('phu_cap_chiu_thue', 'phu_cap_khong_chiu_thue', 'thuong', 'khau_tru_khac', 'ghi_chu', 'tien_an_giua_ca', 'huu_tri_tu_nguyen'))),
    k.cong_ty_id, p.nhan_vien_id, c.he_sinh_thai_id, p_request_id, p.version, v_sau from public.cong_ty c where c.id = k.cong_ty_id;
  return public.yeu_cau_xong(p_request_id, jsonb_build_object('id', p_id, 'version', v_sau, 'trang_thai', k.trang_thai));
end $$;

-- Chốt kỳ. Thân = bản 050 (tách nhiệm + kiểm nguồn đổi) + khuôn K7. p_version = version kỳ.
create function public.chot_ky_luong(p_request_id uuid, p_ky uuid, p_version int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  k public.ky_luong; v_toi uuid := public.toi_hoac_chan(); v_cuoi date; v_tu timestamptz; v_cu jsonb; v_sau int;
begin
  select * into k from public.ky_luong where id = p_ky for update;
  if not found or not public.co_quyen(k.cong_ty_id, 'luong.tinh') then
    raise exception 'Không có quyền với kỳ lương này' using errcode = '42501';
  end if;
  v_cu := public.yeu_cau_bat_dau(p_request_id, 'chot_ky_luong', k.cong_ty_id, jsonb_build_object('ky', p_ky, 'version', p_version));
  if v_cu is not null then return v_cu; end if;
  if p_version is distinct from k.version then perform public.nem_lech_phien_ban(); end if;

  k := public.kiem_ky_mo(p_ky);   -- khoá hàng ky_luong (FOR UPDATE) + kiểm quyền + kỳ chưa chốt
  v_cuoi := (k.thang + interval '1 month - 1 day')::date;

  -- 050 tách nhiệm: quản trị HST của công ty này được miễn
  if not exists (select 1 from public.cong_ty c where c.id = k.cong_ty_id and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
    if exists (select 1 from public.phieu_luong where ky_luong_id = p_ky and nhan_vien_id = v_toi) then
      raise exception 'Không tự chốt kỳ có phiếu lương của chính mình' using errcode = '42501';
    end if;
    -- cửa sổ: từ lúc chốt kỳ liền trước của công ty (không có thì đầu tháng trước kỳ); KHÔNG đặt lại khi mở chốt
    v_tu := coalesce(
      (select coalesce(x.chot_luc, x.lan_chot_dau_luc) from public.ky_luong x
       where x.cong_ty_id = k.cong_ty_id and x.thang = (k.thang - interval '1 month')::date),
      (k.thang - interval '1 month')::timestamptz);
    if exists (select 1 from public.nhat_ky_tien t
               where t.nguoi_nv = v_toi and t.luc >= v_tu
                 and t.nhan_vien_id in (select nhan_vien_id from public.phieu_luong where ky_luong_id = p_ky)) then
      raise exception 'Người chốt phải khác người đã sửa lương / phiếu trong kỳ' using errcode = '42501';
    end if;
  end if;

  -- 050 dữ liệu nguồn đổi sau lần tính gần nhất → phải Tính lại (áp cho cả quản trị HST)
  if exists (select 1 from public.don_nghi d
             where d.cong_ty_id = k.cong_ty_id and d.tu_ngay <= v_cuoi and d.den_ngay >= k.thang
               and ((d.trang_thai = 'da_duyet' and d.duyet_luc > k.tinh_luc) or d.huy_luc > k.tinh_luc))
     or exists (select 1 from public.nhat_ky_tien t
                where t.luc > k.tinh_luc and t.bang <> 'phieu_luong'
                  and t.nhan_vien_id in (select nhan_vien_id from public.phieu_luong where ky_luong_id = p_ky))
     or exists (select 1 from public.nhat_ky nk
                where nk.bang = 'thanh_vien' and nk.cong_ty_id = k.cong_ty_id and nk.luc > k.tinh_luc) then
    if k.lan_chot_dau_luc is not null then
      raise exception 'Dữ liệu đã đổi sau lần tính (%) — kỳ này đã từng chốt nên Tính giữ số cũ; quản trị hệ sinh thái tính lại có lấy hồ sơ mới nếu cần',
        to_char(k.tinh_luc at time zone 'Asia/Ho_Chi_Minh', 'DD/MM/YYYY HH24:MI');
    end if;
    raise exception 'Dữ liệu đã đổi sau lần tính (%) — bấm Tính lại trước khi chốt',
      to_char(k.tinh_luc at time zone 'Asia/Ho_Chi_Minh', 'DD/MM/YYYY HH24:MI');
  end if;

  update public.ky_luong set trang_thai = 'da_chot', chot_luc = now(), nguoi_chot = v_toi,
    lan_chot_dau_luc = coalesce(lan_chot_dau_luc, now()), version = version + 1 where id = p_ky returning version into v_sau;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, request_id, version_truoc, version_sau)
  select auth.uid(), 'ky_luong', p_ky::text, 'CHOT', jsonb_build_object('thang', k.thang), k.cong_ty_id, c.he_sinh_thai_id,
         p_request_id, k.version, v_sau
  from public.cong_ty c where c.id = k.cong_ty_id;
  return public.yeu_cau_xong(p_request_id, jsonb_build_object('id', p_ky, 'version', v_sau, 'trang_thai', 'da_chot'));
end $$;

-- Mở khoá kỳ đã chốt: chỉ quản trị hệ sinh thái, bắt buộc lý do. Thân = bản 011 + khuôn K7. p_version = version kỳ.
create function public.mo_chot_ky_luong(p_request_id uuid, p_ky uuid, p_version int, p_ly_do text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare k public.ky_luong; v_hst uuid; v_cu jsonb; v_sau int;
begin
  perform public.toi_hoac_chan();
  select * into k from public.ky_luong where id = p_ky for update;
  select he_sinh_thai_id into v_hst from public.cong_ty where id = k.cong_ty_id;
  if not found or v_hst is null or v_hst not in (select public.hst_toi_quan_tri()) then
    raise exception 'Chỉ quản trị hệ sinh thái mới mở khoá được kỳ lương' using errcode = '42501';
  end if;
  v_cu := public.yeu_cau_bat_dau(p_request_id, 'mo_chot_ky_luong', k.cong_ty_id,
    jsonb_build_object('ky', p_ky, 'version', p_version, 'ly_do', p_ly_do));
  if v_cu is not null then return v_cu; end if;
  if p_version is distinct from k.version then perform public.nem_lech_phien_ban(); end if;

  if coalesce(trim(p_ly_do), '') = '' then raise exception 'Cần ghi lý do mở khoá'; end if;
  update public.ky_luong set trang_thai = 'nhap', chot_luc = null, nguoi_chot = null, version = version + 1
  where id = p_ky returning version into v_sau;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, ly_do, request_id, version_truoc, version_sau)
  values (auth.uid(), 'ky_luong', p_ky::text, 'MO_CHOT', jsonb_build_object('thang', k.thang), k.cong_ty_id, v_hst, p_ly_do,
          p_request_id, k.version, v_sau);
  return public.yeu_cau_xong(p_request_id, jsonb_build_object('id', p_ky, 'version', v_sau, 'trang_thai', 'nhap'));
end $$;

-- ═════════════ 7. Quyền thực thi ═════════════
-- nội bộ (12.1 b): client không gọi trực tiếp
revoke execute on function public.toi_hoac_chan(), public.nem_lech_phien_ban(), public.yeu_cau_bat_dau(uuid, text, uuid, jsonb),
  public.yeu_cau_xong(uuid, jsonb), public.giu_version(), public.don_yeu_cau_ghi(interval)
  from public, anon, authenticated;
-- bánh cóc 12.1: hàm trigger INVOKER cũ còn mở cho PUBLIC (049 chỉ thu hàm DEFINER). Trigger chạy không cần EXECUTE của người gọi.
revoke execute on function public.kiem_vai_tro_vi_tri(), public.thanh_vien_dien_hst() from public, anon, authenticated;
-- cửa (12.1 a): route gọi bằng token người dùng
revoke execute on function public.tinh_ky_luong(uuid, uuid, date, int, boolean), public.sua_phieu_luong(uuid, uuid, int, jsonb),
  public.chot_ky_luong(uuid, uuid, int), public.mo_chot_ky_luong(uuid, uuid, int, text), public.yeu_cau_cua_toi(int, timestamptz, uuid)
  from public, anon;
grant execute on function public.tinh_ky_luong(uuid, uuid, date, int, boolean), public.sua_phieu_luong(uuid, uuid, int, jsonb),
  public.chot_ky_luong(uuid, uuid, int), public.mo_chot_ky_luong(uuid, uuid, int, text), public.yeu_cau_cua_toi(int, timestamptz, uuid)
  to authenticated;

insert into public.schema_migrations (ten) values ('367_cua_ghi_chuan');
commit;
