-- Lui 595 (T-454 K7 — cửa ghi chuẩn). Không phải migration (runner bỏ qua *_rollback.sql). Chạy tay khi cần lui, rồi lui backend cùng lúc
-- (route lương gửi request_id / version theo chữ ký mới).
-- Trả 4 cửa lương về bản SAU CÙNG trước 595 (050: sua_phieu_luong — 350 không đổi; 350: tinh_ky_luong, chot_ky_luong — thân chép từ 350_sua_luong_codex.sql; 011: mo_chot_ky_luong) + quyền như cũ,
-- 4 cửa ma trận (K7b) về bản 594; bỏ cột version + trigger giu_version, bỏ yeu_cau_ghi + hàm tiện ích. KHÔNG trả lại EXECUTE của 2 hàm trigger INVOKER (an toàn hơn, không gãy gì).
-- GIỮ có chủ ý: 3 cột nhat_ky.request_id / version_truoc / version_sau (sổ chỉ ghi thêm — K5; bỏ cột = mất dữ liệu nhật ký đã ghi).
-- Không mở thêm đường ghi nào: các hàm cũ chỉ grant authenticated như trước 595.
begin;

drop function public.tinh_ky_luong(uuid, uuid, date, int, boolean);
drop function public.sua_phieu_luong(uuid, uuid, int, jsonb);
drop function public.chot_ky_luong(uuid, uuid, int);
drop function public.mo_chot_ky_luong(uuid, uuid, int, text);
drop function public.yeu_cau_cua_toi(int, timestamptz, uuid);
drop function public.yeu_cau_xong(uuid, jsonb);
drop function public.yeu_cau_bat_dau(uuid, text, uuid, jsonb, uuid);
drop function public.don_yeu_cau_ghi(interval);
drop function public.nem_lech_phien_ban();
drop function public.toi_hoac_chan();
drop trigger giu_version on public.ky_luong;
drop trigger giu_version on public.phieu_luong;
drop function public.giu_version();
alter table public.ky_luong drop column version;
alter table public.phieu_luong drop column version;
drop table public.yeu_cau_ghi;

-- bản 050
create function public.sua_phieu_luong(p_id uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare p public.phieu_luong; k public.ky_luong; r public.phieu_luong;
begin
  select * into p from public.phieu_luong where id = p_id;
  if not found then raise exception 'Không có quyền với kỳ lương này' using errcode = '42501'; end if;
  k := public.kiem_ky_mo(p.ky_luong_id);
  if p.nhan_vien_id = public.toi() and not public.la_quan_tri_hst_cua_nv(p.nhan_vien_id) then   -- 050
    raise exception 'Không tự sửa phiếu lương của chính mình' using errcode = '42501';
  end if;
  r := jsonb_populate_record(p, p_du_lieu);
  update public.phieu_luong set phu_cap_chiu_thue = coalesce(r.phu_cap_chiu_thue, 0), phu_cap_khong_chiu_thue = coalesce(r.phu_cap_khong_chiu_thue, 0),
    thuong = coalesce(r.thuong, 0), khau_tru_khac = coalesce(r.khau_tru_khac, 0), ghi_chu = r.ghi_chu,
    tien_an_giua_ca = coalesce(r.tien_an_giua_ca, 0), huu_tri_tu_nguyen = coalesce(r.huu_tri_tu_nguyen, 0)
  where id = p_id;
  perform public.tinh_lai_phieu(p.ky_luong_id, p.nhan_vien_id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, nhan_vien_id, he_sinh_thai_id)
  select auth.uid(), 'phieu_luong', p_id::text, 'UPDATE',
    jsonb_build_object('cot_doi', (select coalesce(jsonb_agg(key), '[]') from jsonb_object_keys(p_du_lieu) key
      where key in ('phu_cap_chiu_thue', 'phu_cap_khong_chiu_thue', 'thuong', 'khau_tru_khac', 'ghi_chu', 'tien_an_giua_ca', 'huu_tri_tu_nguyen'))),
    k.cong_ty_id, p.nhan_vien_id, c.he_sinh_thai_id from public.cong_ty c where c.id = k.cong_ty_id;
end $$;

-- bản 350 (thân trong 350_sua_luong_codex.sql: C3)
create function public.tinh_ky_luong(p_cong_ty uuid, p_thang date, p_lay_lai_ho_so boolean default false) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_thang date := date_trunc('month', p_thang)::date; v_cuoi date; v_cc numeric; v_id uuid; v_nv uuid; k public.ky_luong;
begin
  p_lay_lai_ho_so := coalesce(p_lay_lai_ho_so, false);   -- 350 (C3): NULL = false, không lách được cổng quyền / nhật ký TINH_LAI_HO_SO
  if not public.co_quyen(p_cong_ty, 'luong.tinh') then raise exception 'Không có quyền tính lương' using errcode = '42501'; end if;
  v_cuoi := (v_thang + interval '1 month - 1 day')::date;
  v_cc := public.cong_trong_khoang(p_cong_ty, v_thang, v_cuoi, false);
  if v_cc <= 0 then raise exception 'Lịch làm việc không có ngày công nào trong tháng'; end if;

  select id into v_id from public.ky_luong where cong_ty_id = p_cong_ty and thang = v_thang;
  if v_id is null then
    insert into public.ky_luong (cong_ty_id, thang, cong_chuan) values (p_cong_ty, v_thang, v_cc) returning id into v_id;
  else
    k := public.kiem_ky_mo(v_id);
    -- 050: kỳ đã từng chốt → lấy lại hồ sơ mới chỉ do quản trị HST, có nhật ký; kỳ chưa từng chốt: cờ không cần (đã luôn lấy hồ sơ mới)
    if p_lay_lai_ho_so and k.lan_chot_dau_luc is not null then
      if not exists (select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
        raise exception 'Kỳ này đã từng chốt: chỉ quản trị hệ sinh thái mới được tính lại theo hồ sơ mới' using errcode = '42501';
      end if;
      insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, nhan_vien_id)
      select auth.uid(), 'ky_luong', v_id::text, 'TINH_LAI_HO_SO', jsonb_build_object('thang', v_thang), p_cong_ty, c.he_sinh_thai_id, public.toi()
      from public.cong_ty c where c.id = p_cong_ty;
    end if;
    update public.ky_luong set cong_chuan = v_cc, tinh_luc = now() where id = v_id;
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
  return v_id;
end $$;

-- bản 350 (C4, C5, C6, T-473 3, N3)
create function public.chot_ky_luong(p_ky uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  k public.ky_luong; v_toi uuid := public.toi(); v_cuoi date;
begin
  k := public.kiem_ky_mo(p_ky);   -- khoá hàng ky_luong (FOR UPDATE) + kiểm quyền + kỳ chưa chốt
  v_cuoi := (k.thang + interval '1 month - 1 day')::date;

  -- 050 tách nhiệm: quản trị HST của công ty này được miễn
  if not exists (select 1 from public.cong_ty c where c.id = k.cong_ty_id and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
    if exists (select 1 from public.phieu_luong where ky_luong_id = p_ky and nhan_vien_id = v_toi) then
      raise exception 'Không tự chốt kỳ có phiếu lương của chính mình' using errcode = '42501';
    end if;
    -- 350 (C6): mốc tính THEO TỪNG NGƯỜI có phiếu = lần chốt gần nhất, do người KHÁC, của một kỳ trước (cùng công ty) mà người đó có phiếu;
    -- chưa có lần nào thì xét toàn bộ lịch sử. (050 lấy chot_luc của kỳ liền trước: người sửa tự chốt kỳ trước không có phiếu của người
    -- bị sửa là dời được mốc qua lần sửa.) Mở chốt không đặt lại mốc: lần chốt lấy từ nhật ký CHOT, không phải ky_luong.chot_luc.
    if exists (select 1 from public.nhat_ky_tien t
               where t.nguoi_nv = v_toi
                 and t.nhan_vien_id in (select nhan_vien_id from public.phieu_luong where ky_luong_id = p_ky)
                 and t.luc > coalesce(   -- lần sửa PHẢI sau lần chốt của người khác mới tính; bằng nhau chỉ xảy ra khi cùng một giao dịch (now() không đổi)
                   (select max(n.luc) from public.nhat_ky n join public.ky_luong x on x.id::text = n.ban_ghi_id
                    where n.bang = 'ky_luong' and n.hanh_dong = 'CHOT' and x.cong_ty_id = k.cong_ty_id and x.thang < k.thang
                      and n.nguoi is distinct from auth.uid()
                      and exists (select 1 from public.phieu_luong pl where pl.ky_luong_id = x.id and pl.nhan_vien_id = t.nhan_vien_id)),
                   '-infinity'::timestamptz)) then
      raise exception 'Người chốt phải khác người đã sửa lương / phiếu trong kỳ' using errcode = '42501';
    end if;
  end if;

  -- 050 dữ liệu nguồn đổi sau lần tính gần nhất → phải Tính lại (áp cho cả quản trị HST)
  if exists (select 1 from public.don_nghi d
             where d.cong_ty_id = k.cong_ty_id and d.tu_ngay <= v_cuoi and d.den_ngay >= k.thang
               and ((d.trang_thai = 'da_duyet' and d.duyet_luc > k.tinh_luc) or d.huy_luc > k.tinh_luc))
     -- 350 (N3): công chuẩn đã lưu của kỳ lệch lịch hiện tại (đổi lịch theo đường không ghi nhật ký, hoặc kỳ mở lúc áp 050) → phải Tính lại cả kỳ
     or k.cong_chuan is distinct from public.cong_trong_khoang(k.cong_ty_id, k.thang, v_cuoi, false)
     or exists (select 1 from public.nhat_ky_tien t
                where t.luc > k.tinh_luc and t.bang <> 'phieu_luong'
                  and (t.nhan_vien_id in (select nhan_vien_id from public.phieu_luong where ky_luong_id = p_ky)
                       -- 350 (C4): cả người có vị trí ở công ty trong tháng nhưng chưa có phiếu (vd. ngày vào nhập nhầm sau cuối tháng, sửa lại sau lần Tính)
                       or t.nhan_vien_id in (select tv.nhan_vien_id from public.thanh_vien tv where tv.cong_ty_id = k.cong_ty_id
                                             and tv.tu_ngay <= v_cuoi and (tv.den_ngay is null or tv.den_ngay >= k.thang))))
     -- 350 (C4): tập người đủ điều kiện nhận lương (cùng điều kiện với tinh_ky_luong) khác tập phiếu → phải Tính lại
     or exists (select 1 from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
                where tv.cong_ty_id = k.cong_ty_id and tv.tu_ngay <= v_cuoi and (tv.den_ngay is null or tv.den_ngay >= k.thang)
                  and n.ngay_vao <= v_cuoi and (n.ngay_nghi is null or n.ngay_nghi >= k.thang)
                  and not exists (select 1 from public.phieu_luong pl where pl.ky_luong_id = p_ky and pl.nhan_vien_id = tv.nhan_vien_id))
     or exists (select 1 from public.phieu_luong pl where pl.ky_luong_id = p_ky and not exists (
                  select 1 from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
                  where tv.nhan_vien_id = pl.nhan_vien_id and tv.cong_ty_id = k.cong_ty_id and tv.tu_ngay <= v_cuoi
                    and (tv.den_ngay is null or tv.den_ngay >= k.thang) and n.ngay_vao <= v_cuoi and (n.ngay_nghi is null or n.ngay_nghi >= k.thang)))
     or exists (select 1 from public.nhat_ky nk
                where nk.luc > k.tinh_luc
                  and (-- 050: vị trí thanh_vien của công ty
                       (nk.bang = 'thanh_vien' and nk.cong_ty_id = k.cong_ty_id)
                       -- 350 (T-473 3): vị trí ở công ty KHÁC cùng HST của người có dòng ở công ty này (chuỗi chuyển công ty: v_chuyen_di / v_chuyen_den)
                    or (nk.bang = 'thanh_vien' and nk.he_sinh_thai_id = (select c.he_sinh_thai_id from public.cong_ty c where c.id = k.cong_ty_id)
                        and nk.nhan_vien_id in (select tv.nhan_vien_id from public.thanh_vien tv where tv.cong_ty_id = k.cong_ty_id
                                                and tv.tu_ngay <= v_cuoi and (tv.den_ngay is null or tv.den_ngay >= k.thang)))
                       -- 350 (C5): cấu hình tiền của công ty dùng khi tính: tỷ lệ TNLĐ, vùng lương (công ty và khu vực)
                    or (nk.bang = 'cong_ty' and nk.cong_ty_id = k.cong_ty_id and nk.hanh_dong = 'UPDATE'
                        and ((nk.truoc -> 'ty_le_tnld') is distinct from (nk.sau -> 'ty_le_tnld')
                          or (nk.truoc -> 'vung_luong') is distinct from (nk.sau -> 'vung_luong')))
                    or (nk.bang = 'khu_vuc' and nk.cong_ty_id = k.cong_ty_id and nk.hanh_dong = 'UPDATE'
                        and (nk.truoc -> 'vung_luong') is distinct from (nk.sau -> 'vung_luong'))
                       -- 350 (T-473 3): lịch làm việc; ngày lễ nằm trong tháng của kỳ
                    or (nk.bang = 'lich_lam_viec' and nk.cong_ty_id = k.cong_ty_id)
                    or (nk.bang = 'ngay_le' and nk.cong_ty_id = k.cong_ty_id
                        and (coalesce(nk.sau, nk.truoc) ->> 'ngay')::date between k.thang and v_cuoi))) then
    if k.lan_chot_dau_luc is not null then
      raise exception 'Dữ liệu đã đổi sau lần tính (%) — kỳ này đã từng chốt nên Tính giữ số cũ; quản trị hệ sinh thái tính lại có lấy hồ sơ mới nếu cần',
        to_char(k.tinh_luc at time zone 'Asia/Ho_Chi_Minh', 'DD/MM/YYYY HH24:MI');
    end if;
    raise exception 'Dữ liệu đã đổi sau lần tính (%) — bấm Tính lại trước khi chốt',
      to_char(k.tinh_luc at time zone 'Asia/Ho_Chi_Minh', 'DD/MM/YYYY HH24:MI');
  end if;

  update public.ky_luong set trang_thai = 'da_chot', chot_luc = now(), nguoi_chot = v_toi,
    lan_chot_dau_luc = coalesce(lan_chot_dau_luc, now()) where id = p_ky;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  select auth.uid(), 'ky_luong', p_ky::text, 'CHOT', jsonb_build_object('thang', k.thang), k.cong_ty_id, c.he_sinh_thai_id
  from public.cong_ty c where c.id = k.cong_ty_id;
end $$;

-- bản 011
create function public.mo_chot_ky_luong(p_ky uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.ky_luong; v_hst uuid;
begin
  select * into k from public.ky_luong where id = p_ky for update;
  select he_sinh_thai_id into v_hst from public.cong_ty where id = k.cong_ty_id;
  if not found or v_hst is null or v_hst not in (select public.hst_toi_quan_tri()) then
    raise exception 'Chỉ quản trị hệ sinh thái mới mở khoá được kỳ lương' using errcode = '42501';
  end if;
  if coalesce(trim(p_ly_do), '') = '' then raise exception 'Cần ghi lý do mở khoá'; end if;
  update public.ky_luong set trang_thai = 'nhap', chot_luc = null, nguoi_chot = null where id = p_ky;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'ky_luong', p_ky::text, 'MO_CHOT', jsonb_build_object('thang', k.thang), k.cong_ty_id, v_hst, p_ly_do);
end $$;

revoke execute on function public.tinh_ky_luong(uuid, date, boolean), public.sua_phieu_luong(uuid, jsonb), public.chot_ky_luong(uuid),
  public.mo_chot_ky_luong(uuid, text) from public, anon;
grant execute on function public.tinh_ky_luong(uuid, date, boolean), public.sua_phieu_luong(uuid, jsonb), public.chot_ky_luong(uuid),
  public.mo_chot_ky_luong(uuid, text) to authenticated;

-- ═════ K7b: ma trận quyền về bản 594 (sau soát vòng 1 b9fb4ff) ═════
drop function public.luu_vai_tro(uuid, uuid, int, text, text, text, text, boolean);
drop function public.dat_quyen_vai_tro(uuid, uuid, int, text, jsonb, text);
drop function public.xoa_vai_tro(uuid, uuid, int, text, text);
drop function public.dat_quyen_rieng(uuid, uuid, uuid, int, jsonb, text);
drop function public.ma_tran_xong(uuid, text, uuid, uuid, uuid, int, text);
drop function public.ma_tran_bat_dau(uuid, text, uuid, uuid, int, jsonb);
drop function public.phien_ban_ma_tran(uuid);

create function public.luu_vai_tro(p_hst uuid, p_ma text, p_ten text, p_mo_ta text default null, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare v_truoc jsonb;
begin
  perform public.kiem_quan_tri_hst(p_hst);
  v_truoc := public.chup_ma_tran(p_hst);
  insert into public.vai_tro (he_sinh_thai_id, ma, ten, mo_ta) values (p_hst, p_ma, p_ten, p_mo_ta)
  on conflict (he_sinh_thai_id, ma) do update set ten = excluded.ten, mo_ta = excluded.mo_ta;
  perform public.ghi_ma_tran_phien_ban(p_hst, v_truoc, p_ly_do);
end $$;

create function public.dat_quyen_vai_tro(p_hst uuid, p_ma text, p_quyen jsonb, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare v_truoc jsonb;
begin
  perform public.kiem_quan_tri_hst(p_hst);
  -- vai toàn quyền (cột toan_quyen, 588; mặc định chỉ quan_tri) không chỉnh được
  if exists (select 1 from public.vai_tro where he_sinh_thai_id = p_hst and ma = p_ma and toan_quyen) then
    raise exception 'Vai trò Quản trị luôn có toàn quyền, không chỉnh được';
  end if;
  if not exists (select 1 from public.vai_tro where he_sinh_thai_id = p_hst and ma = p_ma) then
    raise exception 'Không có vai trò này';
  end if;
  if jsonb_typeof(coalesce(p_quyen, '{}')) <> 'object' then raise exception 'Dữ liệu quyền không hợp lệ'; end if;
  if exists (
    select 1 from jsonb_each_text(coalesce(p_quyen, '{}')) e
    left join public.quyen q on q.ma = e.key
    where q.ma is null
       or e.value not in ('ca_nhan', 'tham_gia', 'phong_ban', 'khu_vuc', 'cong_ty')
       or (not q.ap_pham_vi and e.value <> 'cong_ty')
  ) then
    raise exception 'Quyền hoặc phạm vi không hợp lệ';
  end if;
  v_truoc := public.chup_ma_tran(p_hst);
  delete from public.vai_tro_quyen where he_sinh_thai_id = p_hst and vai_tro = p_ma and not (coalesce(p_quyen, '{}') ? quyen);
  insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
    select p_hst, p_ma, key, value from jsonb_each_text(coalesce(p_quyen, '{}'))
  on conflict (he_sinh_thai_id, vai_tro, quyen) do update set pham_vi = excluded.pham_vi
    where public.vai_tro_quyen.pham_vi is distinct from excluded.pham_vi;
  perform public.ghi_ma_tran_phien_ban(p_hst, v_truoc, p_ly_do);
end $$;

create function public.xoa_vai_tro(p_hst uuid, p_ma text, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare v_truoc jsonb;
begin
  perform public.kiem_quan_tri_hst(p_hst);
  if exists (select 1 from public.vai_tro where he_sinh_thai_id = p_hst and ma = p_ma and he_thong) then
    raise exception 'Vai trò mặc định không xoá được';
  end if;
  if exists (select 1 from public.thanh_vien where he_sinh_thai_id = p_hst and vai_tro = p_ma) then
    raise exception 'Vai trò đang được gán cho nhân viên — đổi vai trò của họ trước khi xoá';
  end if;
  v_truoc := public.chup_ma_tran(p_hst);
  delete from public.vai_tro where he_sinh_thai_id = p_hst and ma = p_ma;
  perform public.ghi_ma_tran_phien_ban(p_hst, v_truoc, p_ly_do);
end $$;

create function public.dat_quyen_rieng(p_nv uuid, p_cong_ty uuid, p_quyen jsonb, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_q jsonb := coalesce(p_quyen, '{}'); v_truoc jsonb;
begin
  select he_sinh_thai_id into v_hst from public.cong_ty where id = p_cong_ty;
  perform public.kiem_quan_tri_hst(v_hst);
  if jsonb_typeof(v_q) <> 'object' then raise exception 'Dữ liệu quyền không hợp lệ'; end if;
  if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty) then
    raise exception 'Người này không thuộc công ty này';
  end if;
  if exists (
    select 1 from jsonb_each(v_q) e left join public.quyen q on q.ma = e.key
    where q.ma is null
       or (jsonb_typeof(e.value) <> 'null' and (e.value #>> '{}') not in ('ca_nhan', 'tham_gia', 'phong_ban', 'khu_vuc', 'cong_ty'))
       or (jsonb_typeof(e.value) <> 'null' and not q.ap_pham_vi and (e.value #>> '{}') <> 'cong_ty')
  ) then
    raise exception 'Quyền hoặc phạm vi không hợp lệ';
  end if;
  v_truoc := public.chup_ma_tran(v_hst);
  delete from public.quyen_rieng where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty and not (v_q ? quyen);
  insert into public.quyen_rieng (he_sinh_thai_id, nhan_vien_id, cong_ty_id, quyen, pham_vi)
    select v_hst, p_nv, p_cong_ty, e.key, e.value #>> '{}' from jsonb_each(v_q) e
  on conflict (nhan_vien_id, cong_ty_id, quyen) do update set pham_vi = excluded.pham_vi
    where public.quyen_rieng.pham_vi is distinct from excluded.pham_vi;
  perform public.ghi_ma_tran_phien_ban(v_hst, v_truoc, p_ly_do);
end $$;

revoke execute on function public.luu_vai_tro(uuid, text, text, text, text), public.dat_quyen_vai_tro(uuid, text, jsonb, text),
  public.xoa_vai_tro(uuid, text, text), public.dat_quyen_rieng(uuid, uuid, jsonb, text) from public, anon;
grant execute on function public.luu_vai_tro(uuid, text, text, text, text), public.dat_quyen_vai_tro(uuid, text, jsonb, text),
  public.xoa_vai_tro(uuid, text, text), public.dat_quyen_rieng(uuid, uuid, jsonb, text) to authenticated;

delete from public.schema_migrations where ten = '595_cua_ghi_chuan';
commit;
