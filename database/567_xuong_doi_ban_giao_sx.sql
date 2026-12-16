-- 567: XƯỞNG ĐÃ TIẾP NHẬN MÀ SALE / PM GIAO NHẦM XƯỞNG HAY PHÂN LOẠI — XƯỞNG TỰ ĐỔI ĐƯỢC, VẬT TƯ / VIỆC / NGƯỜI NHẬN ĐI THEO.
--   Lỗi (thử PGlite 10/12/2026, vòng 11 thử vai "làm nhầm"):
--     · Sau tiếp nhận, doi_ban_giao_sx (522) chặn Sale và bảo "nhờ xưởng chuyển công ty", nhưng quản đốc xưởng gọi chuyen_cong_ty_the bị chặn
--       (không có quyền sửa ở công ty xưởng đích). Chỉ quản trị HST chuyển được, và chuyen_cong_ty_the để yêu cầu vật tư ở xưởng cũ (lỗi 522
--       quay lại), thẻ vẫn ghi "đã tiếp nhận" dù xưởng mới chưa nhận, việc không sinh lại, Sale không được báo.
--     · Xưởng sửa "Phân loại" bằng dat_truong_ban_ghi: thẻ Lắp đặt không nhận loại mới, Sale không được báo, không ghi lý do.
--   Sửa:
--     1. doi_ban_giao_sx (thân 522): thêm người được đổi = người quản lý thẻ Sản xuất (quan_ly_thanh_vien_the 545: phụ trách,
--        Chịu trách nhiệm, quản lý của phụ trách), được đổi cả sau tiếp nhận. Sale (quyền "Bàn giao" của deal) giữ như cũ: chỉ trước tiếp nhận.
--        Sau tiếp nhận: việc đã xong giữ lại (lịch sử), chỉ bỏ việc chưa xong rồi sinh bộ theo chỗ + loại mới;
--        đổi xưởng → bỏ dấu tiếp nhận, thẻ về cột bắt đầu ở xưởng mới (xưởng mới phải tiếp nhận lại);
--        chỉ đổi loại → giữ tiếp nhận và cột cùng mã (dung_pipeline 292 dời sang pipeline của loại), giữ hạn.
--        Báo thêm người phụ trách deal (Sale). Tin ghi "Xưởng đổi…" khi xưởng làm.
--     2. doi_xuong_the_sx(thẻ SX, …): gọi (1) theo mã thẻ Sản xuất — người xưởng thường không xem được deal ở công ty bán.
--        lua_chon_doi_xuong(thẻ SX): danh sách xưởng cùng HST đang dùng Sản xuất + lựa chọn "Phân loại", cho nút trên thẻ.
--     3. Trigger: thẻ Sản xuất nối với deal không đổi công ty ngoài (1) — chuyen_cong_ty_the (kể cả quản trị HST) bị chặn,
--        chỉ về nút "Đổi xưởng / loại" để vật tư, việc, tiếp nhận, người nhận tin đi đúng. Thẻ Sản xuất không nối deal chuyển như cũ.
--   NỚI: người quản lý thẻ Sản xuất (phụ trách / Chịu trách nhiệm / quản lý) đổi được xưởng sang công ty khác cùng HST và đổi phân loại,
--     kể cả sau tiếp nhận; thấy tên các công ty cùng HST đang dùng Sản xuất. Dữ liệu sang xưởng mới như Sale đổi (522): khách khác công ty bán
--     không gắn hồ sơ, không SĐT; yêu cầu vật tư của chính thẻ. Không đọc được gì của xưởng đích. Người Tham gia / Xem / thành viên chéo: không.
--   SIẾT: quản trị HST không còn chuyen_cong_ty_the thẻ Sản xuất nối deal (dùng nút đổi xưởng thay).
--   Không sửa 5 hàm chung, gop_doi_tac, chuyen_cong_ty_the. Hoàn tác: 567_xuong_doi_ban_giao_sx_rollback.sql.
begin;

-- 1. doi_ban_giao_sx: thân 522; 567 thêm các khối ghi "567"
CREATE OR REPLACE FUNCTION public.doi_ban_giao_sx(p_deal uuid, p_cong_ty uuid, p_phan_loai text, p_ly_do text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare d public.ban_ghi; s public.ban_ghi; v_sx uuid; v_ly text := trim(coalesce(p_ly_do, '')); v_pl text := nullif(trim(p_phan_loai), '');
  v_ct uuid; v_f uuid; v_truong jsonb; v_buoc uuid; v_so_ngay int; v_pt uuid; v_pb uuid; v_nguoi uuid[]; v_cu uuid[]; v_ld uuid; v_fld uuid;
  v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_tin text; n uuid; v_yc int := 0;
  v_sale boolean; v_xuong boolean; v_giu_cot boolean;
begin
  select * into d from public.ban_ghi where id = p_deal for update;
  -- 567: Sale (quyền Bàn giao của deal) hoặc người quản lý thẻ Sản xuất của deal
  v_sx := case when d.id is not null then public.the_sx_cua_deal(p_deal) end;
  v_sale := d.id is not null and public.co_quyen_ban_ghi(p_deal, 'ban_giao');
  v_xuong := v_sx is not null and public.quan_ly_thanh_vien_the(v_sx);
  if not (v_sale or v_xuong) then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal, hoặc là phụ trách / quản lý thẻ Sản xuất' using errcode = '42501';
  end if;
  if v_sx is null then raise exception 'Deal chưa bàn giao Sản xuất'; end if;
  select * into s from public.ban_ghi where id = v_sx for update;
  if s.tiep_nhan_luc is not null and not v_xuong then
    raise exception 'Xưởng đã tiếp nhận lệnh — nhờ phụ trách / quản lý xưởng bấm "Đổi xưởng / loại" trên thẻ Sản xuất';
  end if;
  if s.ket_thuc_luc is not null then raise exception 'Thẻ Sản xuất đã kết thúc'; end if;
  -- 567: trước tiếp nhận vẫn không cho khi đã có việc xong; sau tiếp nhận (xưởng đổi) việc xong giữ lại làm lịch sử
  if s.tiep_nhan_luc is null and exists (select 1 from public.ban_ghi_viec where ban_ghi_id = v_sx and xong_luc is not null) then
    raise exception 'Thẻ Sản xuất đã có việc xong — nhờ phụ trách / quản lý xưởng đổi trên thẻ Sản xuất';
  end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do đổi'; end if;
  v_ct := coalesce(p_cong_ty, s.cong_ty_id);
  if not exists (select 1 from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = s.module_id
                 where c.id = v_ct and c.he_sinh_thai_id = s.he_sinh_thai_id) then
    raise exception 'Công ty này chưa dùng module Sản xuất';
  end if;
  select id into v_f from public.module_truong where module_id = s.module_id and ten = 'Phân loại' order by thu_tu limit 1;
  if v_pl is not null and not exists (select 1 from public.module_truong where id = v_f and lua_chon ? v_pl) then
    raise exception 'Phân loại không có trong trường "Phân loại"';
  end if;
  v_truong := coalesce(s.truong, '{}') || case when v_pl is not null then jsonb_build_object(v_f::text, v_pl) else '{}' end;
  if v_ct = s.cong_ty_id and v_truong = coalesce(s.truong, '{}') then raise exception 'Chưa đổi xưởng hay phân loại'; end if;
  -- 522: xưởng cũ đã đặt / nhận / đưa vào đơn mua vật tư của thẻ → không tự chuyển (hàng, kho, đơn mua thuộc xưởng cũ)
  if v_ct <> s.cong_ty_id and exists (select 1 from public.yeu_cau_vat_tu y where y.ban_ghi_id = v_sx
       and (y.trang_thai in ('da_dat', 'da_ve') or exists (select 1 from public.don_mua_dong l join public.don_mua m on m.id = l.don_mua_id
                                                           where l.yeu_cau_id = y.id and m.trang_thai <> 'huy'))) then
    raise exception 'Xưởng cũ đã đặt mua / nhận vật tư cho thẻ này — nhờ xưởng cũ huỷ đơn mua (hoặc bỏ dòng khỏi đơn nháp) trước khi đổi xưởng';
  end if;
  -- 567: đã tiếp nhận, chỉ đổi loại → giữ cột (cùng mã ở pipeline loại mới) và hạn
  v_giu_cot := s.tiep_nhan_luc is not null and v_ct = s.cong_ty_id;

  -- cột bắt đầu ở chỗ mới (công ty + loại, 292) và người mặc định của cột đó
  select id, so_ngay_truoc_lap into v_buoc, v_so_ngay from public.module_buoc
  where pipeline_id = public.pipeline_cua_loai(s.module_id, v_ct, null, public.phan_loai_cua(s.module_id, v_truong))
    and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
  if v_buoc is null then raise exception 'Pipeline Sản xuất của công ty này chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = v_ct and t.tu_ngay <= v_hom and (t.den_ngay is null or t.den_ngay >= v_hom));
  v_pt := case when v_ct = s.cong_ty_id then s.phu_trach_id else v_nguoi[1] end;
  select phong_ban_id into v_pb from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
    and tu_ngay <= v_hom and (den_ngay is null or den_ngay >= v_hom) order by tu_ngay desc limit 1;
  v_cu := array(select distinct x from unnest(array[s.phu_trach_id] || array(select nhan_vien_id from public.ban_ghi_nguoi where ban_ghi_id = v_sx)) x
                where x is not null);

  perform set_config('app.ly_do', left('Đổi bàn giao Sản xuất: ' || v_ly, 200), true);
  -- 567: cờ cho trigger chan_doi_cong_ty_the_sx — chỉ hàm này đổi công ty thẻ Sản xuất của deal
  perform set_config('app.doi_ban_giao_sx', v_sx::text, true);
  -- việc chưa xong + bộ đã gắn bỏ trước khi cập nhật; sau cập nhật sinh bộ tự động theo chỗ + loại mới (291). 567: việc đã xong giữ
  delete from public.ban_ghi_viec where ban_ghi_id = v_sx and xong_luc is null;
  delete from public.ban_ghi_viec_bo where ban_ghi_id = v_sx;
  if v_ct <> s.cong_ty_id then
    delete from public.ban_ghi_nguoi where ban_ghi_id = v_sx;
    perform pg_advisory_xact_lock(hashtext(v_ct::text || s.module_id::text));
  end if;
  update public.ban_ghi set
    cong_ty_id = v_ct,
    so = case when v_ct = s.cong_ty_id then s.so
              else coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = s.module_id), 0) + 1 end,
    khu_vuc_id = case when v_ct = s.cong_ty_id then s.khu_vuc_id end,
    phong_ban_id = case when v_ct = s.cong_ty_id then s.phong_ban_id else v_pb end,
    phu_trach_id = v_pt,
    -- như tao_the_san_xuat: khách thuộc công ty bán — xưởng khác công ty không gắn hồ sơ khách, chỉ ghi tên + địa chỉ lắp (không SĐT)
    doi_tac_id = case when v_ct = d.cong_ty_id then d.doi_tac_id end,
    mo_ta = case when v_ct = s.cong_ty_id then s.mo_ta when v_ct = d.cong_ty_id then d.mo_ta else nullif(concat_ws(E'\n\n',
      (select nullif(concat_ws(' — ', 'Khách: ' || k.ten, 'Địa chỉ lắp: ' || nullif(k.dia_chi, '')), '') from public.doi_tac k where k.id = d.doi_tac_id),
      d.mo_ta), '') end,
    truong = v_truong,
    buoc_id = case when v_giu_cot then s.buoc_id else v_buoc end,   -- 567
    han_chot = case when v_giu_cot then s.han_chot else coalesce(s.ngay_lap - v_so_ngay, s.han_chot) end,
    -- 567: sang xưởng khác thì xưởng mới phải tiếp nhận lại
    tiep_nhan_luc = case when v_ct = s.cong_ty_id then s.tiep_nhan_luc end,
    tiep_nhan_boi = case when v_ct = s.cong_ty_id then s.tiep_nhan_boi end,
    cap_nhat_luc = now()
  where id = v_sx;
  perform set_config('app.doi_ban_giao_sx', '', true);
  perform public.sinh_viec_tu_mau(v_sx);   -- cột không đổi (chỉ đổi loại) thì sinh_viec_mau không chạy; gọi lại không sinh trùng (on conflict)
  if v_ct <> s.cong_ty_id then
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select v_sx, x, 'tham_gia' from unnest(coalesce(v_nguoi, '{}')) x where x is distinct from v_pt on conflict do nothing;
    -- 522: yêu cầu vật tư thuộc công ty của thẻ (268 / 299) → đi theo thẻ; hàng hoá riêng của xưởng cũ bỏ liên kết (giữ tên)
    update public.yeu_cau_vat_tu set cong_ty_id = v_ct, cap_nhat_luc = now(),
      hang_hoa_id = case when hang_hoa_id is not null and public.hang_cua_ct(hang_hoa_id, v_ct) then hang_hoa_id end
    where ban_ghi_id = v_sx;
    get diagnostics v_yc = row_count;
  end if;

  -- thẻ Lắp đặt (nếu có) nhận phân loại mới — dung_pipeline (292) dời pipeline theo
  v_ld := public.the_ldvc_cua(v_sx);
  if v_ld is not null and v_pl is not null then
    select t.id into v_fld from public.module_truong t join public.ban_ghi l on l.module_id = t.module_id
    where l.id = v_ld and t.ten = 'Phân loại' and t.lua_chon ? v_pl order by t.thu_tu limit 1;
    if v_fld is not null then
      update public.ban_ghi set truong = coalesce(truong, '{}') || jsonb_build_object(v_fld::text, v_pl), cap_nhat_luc = now() where id = v_ld;
    end if;
  end if;

  -- báo: người xưởng cũ (lệnh chuyển đi / đổi loại), người xưởng mới (nhận lệnh). 567: ai đổi (Sale / Xưởng), báo cả Sale của deal
  select concat_ws(' — ', case when s.tiep_nhan_luc is null and v_sale then 'Sale' else 'Xưởng' end || ' đổi bàn giao Sản xuất',
    (select ten from public.cong_ty where id = s.cong_ty_id) || ' → ' || (select ten from public.cong_ty where id = v_ct),
    case when v_pl is not null then 'phân loại ' || v_pl end, 'lý do: ' || v_ly, public.nhan_ban_ghi(b),
    case when v_yc > 0 then v_yc || ' yêu cầu vật tư chuyển theo thẻ' end,
    case when v_ct <> s.cong_ty_id and s.tiep_nhan_luc is not null then 'xưởng mới cần tiếp nhận lại' end) into v_tin
  from public.ban_ghi b where b.id = v_sx;
  -- 522: thẻ không phụ trách → quản lý Sản xuất xưởng mới; xưởng cũ chưa ai trên thẻ → quản lý Sản xuất xưởng cũ (466)
  foreach n in array array(select distinct x from unnest(v_cu || array[v_pt, d.phu_trach_id] || coalesce(v_nguoi, '{}')
      || case when v_pt is null then array(select public.nguoi_quan_ly_module(v_ct, 'san_xuat')) else '{}'::uuid[] end
      || case when v_ct <> s.cong_ty_id and cardinality(v_cu) = 0 then array(select public.nguoi_quan_ly_module(s.cong_ty_id, 'san_xuat')) else '{}'::uuid[] end) x
      where x is not null) loop
    continue when n is null or n = public.toi();
    perform public.gui_thong_bao(s.he_sinh_thai_id, n, left(v_tin, 500), v_sx);
  end loop;
  return v_sx;
end $$;
revoke all on function public.doi_ban_giao_sx(uuid, uuid, text, text) from public, anon;
grant execute on function public.doi_ban_giao_sx(uuid, uuid, text, text) to authenticated;

-- 2. Đổi theo mã thẻ Sản xuất (người xưởng không cần xem deal) + lựa chọn cho nút trên thẻ
create function public.doi_xuong_the_sx(p_the uuid, p_cong_ty uuid, p_phan_loai text, p_ly_do text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_deal uuid;
begin
  -- quyền trước, rồi mới tìm deal: người ngoài không dò được thẻ nối deal nào
  if not public.quan_ly_thanh_vien_the(p_the) then
    raise exception 'Chỉ người phụ trách, người Chịu trách nhiệm hoặc quản lý của thẻ Sản xuất mới đổi xưởng / loại' using errcode = '42501';
  end if;
  select x.id into v_deal from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.nguon_id join public.module m on m.id = x.module_id
  where lk.dich_id = p_the and m.ma = 'crm' and public.the_sx_cua_deal(x.id) = p_the order by lk.tao_luc limit 1;
  if v_deal is null then raise exception 'Thẻ Sản xuất này không nối với deal — dùng "Chuyển công ty" như thẻ thường'; end if;
  return public.doi_ban_giao_sx(v_deal, p_cong_ty, p_phan_loai, p_ly_do);
end $$;
revoke all on function public.doi_xuong_the_sx(uuid, uuid, text, text) from public, anon;
grant execute on function public.doi_xuong_the_sx(uuid, uuid, text, text) to authenticated;

create function public.lua_chon_doi_xuong(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_the;
  if b.id is null or not public.quan_ly_thanh_vien_the(p_the) then
    raise exception 'Chỉ người phụ trách, người Chịu trách nhiệm hoặc quản lý của thẻ Sản xuất mới đổi xưởng / loại' using errcode = '42501';
  end if;
  -- chỉ thẻ Sản xuất chính của deal (đơn con / thẻ tạo tay: không có nút)
  if not exists (select 1 from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.nguon_id join public.module m on m.id = x.module_id
                 where lk.dich_id = p_the and m.ma = 'crm' and public.the_sx_cua_deal(x.id) = p_the) then
    raise exception 'Thẻ Sản xuất này không nối với deal';
  end if;
  return jsonb_build_object(
    'cong_ty_id', b.cong_ty_id,
    'cong_ty_ten', (select ten from public.cong_ty where id = b.cong_ty_id),
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.ten), '[]')
                from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = b.module_id
                where c.he_sinh_thai_id = b.he_sinh_thai_id and c.dang_hoat_dong),
    'truong', (select coalesce(jsonb_agg(jsonb_build_object('ten', t.ten, 'lua_chon', t.lua_chon) order by t.thu_tu), '[]')
               from public.module_truong t where t.module_id = b.module_id and t.ten = 'Phân loại'));
end $$;
revoke all on function public.lua_chon_doi_xuong(uuid) from public, anon;
grant execute on function public.lua_chon_doi_xuong(uuid) to authenticated;

-- 3. Thẻ Sản xuất nối deal chỉ đổi công ty qua doi_ban_giao_sx (cờ phiên app.doi_ban_giao_sx = mã thẻ, như app.ldvc_tu_deal 271)
create function public.chan_doi_cong_ty_the_sx() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if coalesce(current_setting('app.doi_ban_giao_sx', true) = new.id::text, false) then return new; end if;
  if (select ma from public.module where id = new.module_id) = 'san_xuat' and exists (
       select 1 from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.nguon_id join public.module m on m.id = x.module_id
       where lk.dich_id = new.id and m.ma = 'crm') then
    raise exception 'Thẻ Sản xuất của deal — đổi xưởng bằng nút "Đổi xưởng / loại" trên thẻ để vật tư, việc và người nhận đi theo';
  end if;
  return new;
end $$;
revoke execute on function public.chan_doi_cong_ty_the_sx() from public, anon, authenticated;
create trigger chan_doi_cong_ty_the_sx before update of cong_ty_id on public.ban_ghi
  for each row when (new.cong_ty_id is distinct from old.cong_ty_id) execute function public.chan_doi_cong_ty_the_sx();

insert into public.schema_migrations (ten) values ('567_xuong_doi_ban_giao_sx');
commit;
