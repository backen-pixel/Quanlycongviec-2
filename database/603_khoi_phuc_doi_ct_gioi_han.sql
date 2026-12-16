-- DOI-AI
-- 603 (T-454 hậu kiểm PR #29, biên bản .team/kiem-duyet/T-454-hau-kiem-pr29-15-12.md mục A.3): khôi phục đổi công ty có giới hạn.
--   Lỗi: khoi_phuc_doi_cong_ty_crm (578:131) cho NGƯỜI ĐÃ ĐỔI khôi phục bất cứ lúc nào — kể cả khi đã bị công ty nhận gỡ khỏi thẻ, đã rời công ty cũ,
--   sau nhiều tuần, sau khi công ty nhận đã bình luận / tải tệp / lập chứng từ / sửa thẻ (dữ liệu của công ty nhận bị kéo về công ty cũ).
--   Cờ khoi_phuc_duoc của dải (572:259) tính cùng kiểu nên nút Khôi phục cũng hiện sai.
--   Sửa: hàm nội bộ mới chan_khoi_phuc_doi_ct_crm(thẻ) trả null (được) / 'khong_quyen' / 'qua_han' / 'da_lam'. Người quản lý thẻ ở công ty hiện tại
--   và quản trị HST (duoc_doi_cong_ty_crm 572:57) → null như cũ. Người đã đổi phải đủ cả bốn: còn xem được thẻ; còn là thành viên hiệu lực của
--   công ty cũ; trong 7 ngày từ lúc đổi; người khác (công ty nhận, kể cả việc tự động) chưa làm gì trên thẻ sau lúc đổi — đếm: bình luận, tệp,
--   việc cần làm (tạo / đánh xong), chăm sóc, phát sinh (ghi / đóng / gia hạn), dòng hàng (thêm / sửa, kể cả chỉ đổi giá vốn), chứng từ, và nhật ký
--   có người ghi (gồm sửa thẻ, đợt thanh toán — luu_dot_tt có ghi nhật ký; trừ XEM, trừ chính người đổi, trừ dòng INSERT của thẻ, trừ nhật ký hệ
--   thống tự ghi có người = null — soát vòng 1). Dòng hàng không có cột thời điểm / người sửa: so mã giao dịch ghi dòng (xmin) với dòng
--   ban_ghi_chuyen_ct của lần đổi (chỉ ghi lại khi khôi phục) — dòng ghi ở giao dịch sau lần đổi thì age(xmin) nhỏ hơn.
--   Codex vòng 1: không suy lịch sử từ trạng thái hiện tại — sửa việc có sẵn (kết quả, checklist, bắt đầu, mở lại việc đã xong: bỏ tích thì
--   xong_luc bị xoá), sửa ghi chú / nhóm tệp có sẵn không đổi tao_luc, không ghi nhật ký. Thêm DẤU BỀN: bảng ban_ghi_chuyen_ct_da_lam (một dòng
--   cho mỗi lần đổi) do trigger AFTER INSERT / UPDATE (dòng thật sự đổi) / DELETE trên việc, tệp, bình luận, chăm sóc, phát sinh, dòng hàng ghi
--   khi thẻ đang ở công ty nhận của lần đổi chưa khôi phục và người làm KHÁC người đổi (kể cả việc tự động — người null). Có dấu → 'da_lam'.
--   Dấu bắt cả công ty nhận xoá HẾT dòng hàng. Giới hạn đã biết (ghi thân PR): hoạt động trước khi chạy 603 không có dấu (QLCV-2 chưa chạy thật).
--   khoi_phuc_doi_cong_ty_crm (thân 578) và doi_cong_ty_crm_gan_nhat (thân 572) gọi chung hàm này, chỉ CHÈN khối
--   (đăng ký GOP_THAN trong backend/tests/luatChuHamPkmax.test.js); cổng cũ giữ nguyên, câu báo 'khong_quyen' giữ câu cũ (người ngoài không dò được lý do).
--   Không đổi chữ ký, không sửa backend / giao diện (nút HopDoiCongTyCrm.jsx:80 đã theo cờ khoi_phuc_duoc). SIẾT, không NỚI.
--   Lui: 603_khoi_phuc_doi_ct_gioi_han_rollback.sql. Test: database/tests/603_khoi_phuc_doi_ct_gioi_han.test.sql (đỏ trước 603 ở mục (a);
--   trên 2bc580a đỏ ở mục (c4) — việc / tệp có sẵn trước lần đổi bị công ty nhận sửa, mở lại).
begin;

-- Dấu bền "công ty nhận đã làm trên thẻ sau lần đổi" (Codex vòng 1): mỗi lần đổi chưa khôi phục tối đa một dòng. Bảng nội bộ: chỉ trigger
--   (security definer) ghi, chỉ chan_khoi_phuc_doi_ct_crm đọc; client không có quyền (RLS bật, không chính sách, không grant).
create table public.ban_ghi_chuyen_ct_da_lam (
  chuyen_id uuid primary key references public.ban_ghi_chuyen_ct(id) on delete cascade,
  luc timestamptz not null default now(),
  bang text not null,
  nguoi_id uuid
);
alter table public.ban_ghi_chuyen_ct_da_lam enable row level security;
revoke all on table public.ban_ghi_chuyen_ct_da_lam from public, anon, authenticated;

-- Trigger: dòng con của thẻ (việc, tệp, bình luận, chăm sóc, phát sinh, dòng hàng) được thêm / sửa / xoá khi thẻ đang ở công ty nhận của lần đổi
--   gần nhất chưa khôi phục, bởi người KHÁC người đổi (người null = việc tự động cũng tính) → ghi dấu cho lần đổi đó. Không báo lỗi thay thao
--   tác chính (chỉ insert … on conflict do nothing vào bảng nội bộ).
create function public.danh_dau_lam_sau_doi_ct() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_the uuid[];
begin
  if tg_op = 'DELETE' then v_the := array[old.ban_ghi_id];
  elsif tg_op = 'INSERT' then v_the := array[new.ban_ghi_id];
  else v_the := array[old.ban_ghi_id, new.ban_ghi_id];
  end if;
  insert into public.ban_ghi_chuyen_ct_da_lam (chuyen_id, bang, nguoi_id)
  select h.id, tg_table_name, v_toi
  from public.ban_ghi b join lateral (select x.* from public.ban_ghi_chuyen_ct x where x.ban_ghi_id = b.id order by x.luc desc limit 1) h on true
  where b.id = any (v_the) and h.khoi_phuc_luc is null and h.den_cong_ty_id = b.cong_ty_id and h.nguoi_id is distinct from v_toi
  on conflict (chuyen_id) do nothing;
  return null;
end $$;
revoke all on function public.danh_dau_lam_sau_doi_ct() from public, anon, authenticated;
create trigger doi_ct_lam_viec after insert or delete on public.ban_ghi_viec for each row execute function public.danh_dau_lam_sau_doi_ct();
create trigger doi_ct_sua_viec after update on public.ban_ghi_viec for each row when (old.* is distinct from new.*) execute function public.danh_dau_lam_sau_doi_ct();
create trigger doi_ct_lam_tep after insert or delete on public.ban_ghi_tep for each row execute function public.danh_dau_lam_sau_doi_ct();
create trigger doi_ct_sua_tep after update on public.ban_ghi_tep for each row when (old.* is distinct from new.*) execute function public.danh_dau_lam_sau_doi_ct();
create trigger doi_ct_lam_binh_luan after insert or delete on public.ban_ghi_binh_luan for each row execute function public.danh_dau_lam_sau_doi_ct();
create trigger doi_ct_sua_binh_luan after update on public.ban_ghi_binh_luan for each row when (old.* is distinct from new.*) execute function public.danh_dau_lam_sau_doi_ct();
create trigger doi_ct_lam_cham_soc after insert or delete on public.ban_ghi_cham_soc for each row execute function public.danh_dau_lam_sau_doi_ct();
create trigger doi_ct_sua_cham_soc after update on public.ban_ghi_cham_soc for each row when (old.* is distinct from new.*) execute function public.danh_dau_lam_sau_doi_ct();
create trigger doi_ct_lam_phat_sinh after insert or delete on public.ban_ghi_phat_sinh for each row execute function public.danh_dau_lam_sau_doi_ct();
create trigger doi_ct_sua_phat_sinh after update on public.ban_ghi_phat_sinh for each row when (old.* is distinct from new.*) execute function public.danh_dau_lam_sau_doi_ct();
create trigger doi_ct_lam_dong after insert or delete on public.ban_ghi_dong for each row execute function public.danh_dau_lam_sau_doi_ct();
create trigger doi_ct_sua_dong after update on public.ban_ghi_dong for each row when (old.* is distinct from new.*) execute function public.danh_dau_lam_sau_doi_ct();

-- Cổng tự khôi phục của người đã đổi. Hàm nội bộ (chỉ gọi từ khoi_phuc_doi_cong_ty_crm / doi_cong_ty_crm_gan_nhat).
--   7 ngày: mặc định PM chọn theo tứ hợp (T-454) — anh Hùng đổi được, chỉ sửa một hằng ở đây.
create function public.chan_khoi_phuc_doi_ct_crm(p_the uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare h public.ban_ghi_chuyen_ct; v_toi uuid := public.toi(); v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_uid uuid; v_tuoi int;
begin
  if public.duoc_doi_cong_ty_crm(p_the) then return null; end if;   -- người quản lý thẻ ở công ty hiện tại / quản trị HST: như cũ
  select * into h from public.ban_ghi_chuyen_ct where ban_ghi_id = p_the order by luc desc limit 1;
  if h.id is null or v_toi is null or h.nguoi_id is distinct from v_toi or not public.co_quyen_ban_ghi(p_the, 'xem')
     or not exists (select 1 from public.thanh_vien tv where tv.nhan_vien_id = v_toi and tv.cong_ty_id = h.tu_cong_ty_id
                    and tv.tu_ngay <= v_hom and (tv.den_ngay is null or tv.den_ngay >= v_hom)) then
    return 'khong_quyen';
  end if;
  if h.luc < now() - interval '7 days' then return 'qua_han'; end if;
  select auth_user_id into v_uid from public.nhan_vien where id = v_toi;
  -- tuổi (theo mã giao dịch) của dòng lần đổi: dòng ban_ghi_chuyen_ct chỉ được ghi lại khi khôi phục, nên age(xmin) của nó là mốc "giao dịch đổi"
  select age(x.xmin) into v_tuoi from public.ban_ghi_chuyen_ct x where x.id = h.id;
  -- người khác người đổi (công ty nhận, kể cả việc tự động) đã làm trên thẻ sau lúc đổi → đóng khi nghi ngờ
  -- Codex vòng 1: dấu bền do trigger danh_dau_lam_sau_doi_ct ghi (sửa / mở lại việc có sẵn, sửa tệp có sẵn, xoá dòng hàng…)
  if exists (select 1 from public.ban_ghi_chuyen_ct_da_lam where chuyen_id = h.id)
     or exists (select 1 from public.ban_ghi_binh_luan where ban_ghi_id = p_the and tao_luc > h.luc and nguoi_id <> v_toi)
     or exists (select 1 from public.ban_ghi_tep where ban_ghi_id = p_the and tao_luc > h.luc and tao_boi is distinct from v_toi)
     -- soát vòng 1: việc cần làm (tạo / đánh xong), chăm sóc, phát sinh (ghi / đóng / gia hạn) — các bảng này không ghi nhật ký
     or exists (select 1 from public.ban_ghi_viec where ban_ghi_id = p_the
                  and ((tao_luc > h.luc and tao_boi is distinct from v_toi) or (xong_luc > h.luc and xong_boi is distinct from v_toi)))
     or exists (select 1 from public.ban_ghi_cham_soc where ban_ghi_id = p_the and luc > h.luc and nguoi_id is distinct from v_toi)
     or exists (select 1 from public.ban_ghi_phat_sinh where ban_ghi_id = p_the
                  and ((tao_luc > h.luc and nguoi_tao is distinct from v_toi) or dong_luc > h.luc or gia_han_luc > h.luc))
     -- soát vòng 1: dòng hàng (luu_dong_ban_ghi xoá và ghi lại mọi dòng; chỉ ghi nhật ký khi tổng tiền đổi, nên sửa riêng giá vốn không có nhật ký)
     --   — bảng không có cột thời điểm: dòng được ghi ở giao dịch SAU giao dịch đổi thì age(xmin) nhỏ hơn mốc
     or exists (select 1 from public.ban_ghi_dong d where d.ban_ghi_id = p_the and age(d.xmin) < v_tuoi)
     or exists (select 1 from public.chung_tu where ban_ghi_id = p_the and tao_luc > h.luc)
     -- nhật ký có người ghi (sửa thẻ, đợt thanh toán, thành viên…); nhật ký hệ thống tự ghi (người null) không tính (soát vòng 1)
     or exists (select 1 from public.nhat_ky where ban_ghi_id = p_the::text and luc > h.luc and hanh_dong <> 'XEM'
                  and nguoi is not null and nguoi is distinct from v_uid
                  and not (bang = 'ban_ghi' and hanh_dong = 'INSERT')) then
    return 'da_lam';
  end if;
  return null;
end $$;
revoke all on function public.chan_khoi_phuc_doi_ct_crm(uuid) from public, anon, authenticated;

-- doi_cong_ty_crm_gan_nhat (thân 572 + 603 chỉ chèn khối, đánh dấu /* 603 */ hoặc "-- 603"): cờ khoi_phuc_duoc (nút Khôi phục trên dải) tính cùng một hàm với cổng thật của khoi_phuc_doi_cong_ty_crm
create or replace function public.doi_cong_ty_crm_gan_nhat(p_the uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', h.id, 'tu', (select ten from public.cong_ty where id = h.tu_cong_ty_id),
    'den', (select ten from public.cong_ty where id = h.den_cong_ty_id), 'ly_do', h.ly_do, 'luc', h.luc,
    'nguoi', (select ho_ten from public.nhan_vien where id = h.nguoi_id), 'chung_tu_huy', jsonb_array_length(h.chung_tu),
    'khoi_phuc_duoc', /* 603 */ public.chan_khoi_phuc_doi_ct_crm(p_the) is null and (  h.nguoi_id = public.toi() or public.duoc_doi_cong_ty_crm(p_the) /* 603 */ ) )
  from public.ban_ghi b join lateral (select * from public.ban_ghi_chuyen_ct x where x.ban_ghi_id = b.id order by x.luc desc limit 1) h on true
  where b.id = p_the and h.khoi_phuc_luc is null and b.cong_ty_id = h.den_cong_ty_id and public.co_quyen_ban_ghi(p_the, 'xem')
$$;
revoke execute on function public.doi_cong_ty_crm_gan_nhat(uuid) from public, anon;
grant execute on function public.doi_cong_ty_crm_gan_nhat(uuid) to authenticated;

-- khoi_phuc_doi_cong_ty_crm (thân 578 + 603 chỉ chèn khối, đánh dấu /* 603 */ hoặc "-- 603"): người đã đổi chỉ tự khôi phục khi còn xem thẻ, còn làm ở công ty cũ, trong 7 ngày, công ty nhận chưa làm gì (chan_khoi_phuc_doi_ct_crm); người quản lý thẻ / quản trị HST như cũ
CREATE OR REPLACE FUNCTION public.khoi_phuc_doi_cong_ty_crm(p_the uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; h public.ban_ghi_chuyen_ct; cu public.cong_ty; moi public.cong_ty; v_ly text := trim(coalesce(p_ly_do, ''));
  v_toi uuid := public.toi(); v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  v_so int; v_pt uuid; v_pb uuid; v_kv uuid; v_dt uuid; v_buoc uuid; x jsonb; n uuid; v_tra jsonb := '[]'; /* 603 */ v_chan text; 
begin
  select * into b from public.ban_ghi where id = p_the for update;
  select * into h from public.ban_ghi_chuyen_ct where ban_ghi_id = p_the order by luc desc limit 1;
  if b.id is null or h.id is null or not (h.nguoi_id = v_toi or public.duoc_doi_cong_ty_crm(p_the)) then
    raise exception 'Chỉ người đã đổi, người quản lý thẻ hoặc quản trị mới khôi phục' using errcode = '42501';
  end if;
  -- 603: người đã đổi (không phải người quản lý thẻ / quản trị HST) chỉ tự khôi phục khi còn xem được thẻ, còn làm ở công ty cũ,
  --      trong 7 ngày và công ty nhận chưa làm gì trên thẻ sau lúc đổi (chan_khoi_phuc_doi_ct_crm). Không đủ quyền: giữ nguyên câu cũ.
  v_chan := public.chan_khoi_phuc_doi_ct_crm(p_the);
  if v_chan = 'khong_quyen' then
    raise exception 'Chỉ người đã đổi, người quản lý thẻ hoặc quản trị mới khôi phục' using errcode = '42501';
  end if;
  if h.khoi_phuc_luc is not null or b.cong_ty_id <> h.den_cong_ty_id or b.da_xoa_luc is not null then
    raise exception 'Không có lần đổi công ty nào để khôi phục';
  end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do khôi phục'; end if;
  select * into cu from public.cong_ty where id = h.tu_cong_ty_id;
  select * into moi from public.cong_ty where id = h.den_cong_ty_id;
  -- 603: quá hạn / công ty nhận đã làm trên thẻ → nhờ người quản lý thẻ ở công ty nhận (câu báo nêu đúng các loại chan_khoi_phuc_doi_ct_crm đếm)
  if v_chan = 'qua_han' then
    raise exception 'Đã quá 7 ngày từ lúc đổi — nhờ người quản lý thẻ ở công ty "%" khôi phục', moi.ten using errcode = '42501';
  elsif v_chan = 'da_lam' then
    raise exception 'Công ty "%" đã làm trên thẻ (bình luận, tệp, việc cần làm, chăm sóc, dòng hàng, đợt thanh toán, phát sinh, chứng từ, sửa thẻ) — nhờ người quản lý thẻ ở đó khôi phục', moi.ten using errcode = '42501';
  end if;
  if exists (select 1 from public.chung_tu where ban_ghi_id = p_the and cong_ty_id = h.den_cong_ty_id and trang_thai not in ('tu_choi', 'huy')) then
    raise exception 'Công ty "%" đã lập báo giá / đơn / hoá đơn cho thẻ — huỷ trước khi khôi phục', moi.ten;
  end if;
  if public.da_thu_cua_the(p_the) > 0 then raise exception 'Thẻ đã có khoản thu ở công ty "%" — đảo trước khi khôi phục', moi.ten; end if;
  if exists (select 1 from public.luong_cho_duyet where ban_ghi_id = p_the and trang_thai = 'cho') then
    raise exception 'Thẻ đang chờ duyệt quy trình — duyệt hoặc từ chối xong rồi khôi phục';
  end if;

  v_kv := (h.truoc ->> 'khu_vuc_id')::uuid;
  if v_kv is not null and not exists (select 1 from public.khu_vuc where id = v_kv and dang_hoat_dong) then v_kv := null; end if;
  -- phụ trách cũ còn làm ở công ty cũ thì trả lại
  select tv.nhan_vien_id, coalesce((h.truoc ->> 'phong_ban_id')::uuid, tv.phong_ban_id) into v_pt, v_pb from public.thanh_vien tv
  where tv.nhan_vien_id = (h.truoc ->> 'phu_trach_id')::uuid and tv.cong_ty_id = cu.id and tv.tu_ngay <= v_hom and (tv.den_ngay is null or tv.den_ngay >= v_hom)
  order by tv.tu_ngay desc limit 1;
  select id into v_dt from public.doi_tac where id = (h.truoc ->> 'doi_tac_id')::uuid;
  v_buoc := public.buoc_o_pipeline(b.buoc_id, public.pipeline_cua_loai(b.module_id, cu.id, v_kv, null));
  if v_buoc is null then raise exception 'Pipeline CRM của công ty "%" chưa có giai đoạn', cu.ten; end if;
  perform pg_advisory_xact_lock(hashtext(cu.id::text || b.module_id::text));
  v_so := case when not exists (select 1 from public.ban_ghi where cong_ty_id = cu.id and module_id = b.module_id and so = (h.truoc ->> 'so')::int)
               then (h.truoc ->> 'so')::int
               else coalesce((select max(so) from public.ban_ghi where cong_ty_id = cu.id and module_id = b.module_id), 0) + 1 end;

  -- chứng từ về trạng thái cũ (chỉ dòng còn đúng trạng thái 572 đặt); báo giá hết hạn về "Chấp nhận": cờ 515 cho đúng dòng đó
  for x in select * from jsonb_array_elements(h.chung_tu) loop
    perform set_config('app.bg_het_han', x ->> 'id', true);
    update public.chung_tu set trang_thai = x ->> 'trang_thai', cap_nhat_luc = now()
    where id = (x ->> 'id')::uuid and trang_thai = case loai when 'bao_gia' then 'tu_choi' else 'huy' end;
    if found then v_tra := v_tra || jsonb_build_array(x); end if;   -- 578 (M7)
  end loop;
  perform set_config('app.bg_het_han', '', true);
  -- 578 (M7): lý do (tab Lịch sử) kèm từng chứng từ được trả lại
  perform set_config('app.ly_do', left('Khôi phục đổi công ty ' || moi.ten || ' → ' || cu.ten || ': ' || v_ly
    || coalesce(' — chứng từ: ' || public.mo_ta_chung_tu_doi(v_tra, true), ''), 500), true);
  update public.ban_ghi set cong_ty_id = cu.id, so = v_so, khu_vuc_id = v_kv, phong_ban_id = v_pb, phu_trach_id = v_pt,
    buoc_id = v_buoc, doi_tac_id = v_dt, cap_nhat_luc = now()
  where id = p_the;
  -- dòng Theo dõi 572 thêm cho người đổi: bỏ (trigger 282 đã bỏ cờ chéo khi thẻ đổi công ty); 578 (C1): dòng sẵn có trả vai cũ
  if coalesce((h.truoc ->> 'them_cheo')::boolean, false) then
    delete from public.ban_ghi_nguoi where ban_ghi_id = p_the and nhan_vien_id = h.nguoi_id and vai = 'theo_doi';
  elsif h.truoc ->> 'vai_cu' is not null then
    update public.ban_ghi_nguoi set vai = h.truoc ->> 'vai_cu' where ban_ghi_id = p_the and nhan_vien_id = h.nguoi_id and vai = 'theo_doi';
  end if;
  update public.ban_ghi_chuyen_ct set khoi_phuc_luc = now(), khoi_phuc_boi = v_toi, ly_do_khoi_phuc = left(v_ly, 500) where id = h.id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'ban_ghi_chuyen_cong_ty', p_the::text, 'UPDATE',
    jsonb_build_object('cong_ty_id', moi.id, 'so', b.so, 'doi_tac_id', b.doi_tac_id, 'phu_trach_id', b.phu_trach_id),
    jsonb_build_object('cong_ty_id', cu.id, 'so', v_so, 'doi_tac_id', v_dt, 'phu_trach_id', v_pt, 'khoi_phuc', h.id),
    moi.id, b.he_sinh_thai_id, left(v_ly, 500));
  foreach n in array array(select distinct y from unnest(array[h.nguoi_id, v_pt, b.phu_trach_id]) y where y is not null) loop
    continue when n = v_toi;
    perform public.gui_thong_bao(b.he_sinh_thai_id, n, left('Thẻ về lại ' || cu.ten || ' (khôi phục đổi công ty từ ' || moi.ten || '): '
      || b.tieu_de || ' — lý do: ' || v_ly, 500), p_the);
  end loop;
end $$;
revoke execute on function public.khoi_phuc_doi_cong_ty_crm(uuid, text) from public, anon;
grant execute on function public.khoi_phuc_doi_cong_ty_crm(uuid, text) to authenticated;

insert into public.schema_migrations (ten) values ('603_khoi_phuc_doi_ct_gioi_han');

commit;
