-- 481: SỬA TIỀN PHẢI CÓ LÝ DO VÀ CÓ BÁO (bai-hoc.md 5.1 #16; bai-hoc-2.md 5.1 #3, #12; ca 10, 17, 19, 22, 28).
--   Người nhận tin tiền = "người chốt tiền" của công ty BÁN: người có quyền "crm.chot" phạm vi cả công ty (nguoi_quan_ly_module 466)
--   [mặc định: chưa có vai Kế toán — TRÌNH anh Hùng mục D]. Mọi tin ở đây KHÔNG có số tiền, không báo chính người làm.
--   1. #16 sua_chung_tu (thân 258 = 254 + giá vốn dòng): hoá đơn đã có khoản thu mà tổng mới NHỎ HƠN tổng cũ → bắt lý do (p_du_lieu.ly_do, ≥ 10 ký tự như ghi đè
--      cổng), nhật ký ghi lý do, báo người chốt tiền + Sale phụ trách thẻ. Hạ tổng xuống dưới số đã thu vẫn chặn như 254.
--   2. bai-hoc-2 #3 luu_dot_tt (thân 461) thêm p_ly_do: đợt ĐÃ TỚI HẠN (hạn ≤ max(hôm nay, ngày giao lớn nhất của thẻ con) — cùng mốc
--      cổng giao hàng 460) mà bị dời qua mốc, bỏ hạn hoặc xoá → cổng sẽ mở mà không ai ghi đè. Nay tính như ghi đè: bắt lý do ≥ 10 ký tự,
--      ghi nhật ký (sau.ly_do), dòng vào dòng thời gian deal, báo người chốt tiền + Sale. Deal đã thu đủ phần tới hạn thì cổng vốn mở: không
--      bắt lý do. KHÔNG đổi ai được sửa đợt (vẫn quyền sửa thẻ):
--      "ai được dời" là TRÌNH (bai-hoc-2 5.2 I). Đổi SỐ TIỀN đợt tới hạn: chỉ nhật ký như 461 (không thuộc việc này).
--   3. #12 tin gấp: trigger RIÊNG dat_gap_tien trên thong_bao (không sửa thong_bao_dat_gap 440) bật gap cho tin 467 "Xưởng gia hạn … sau
--      ngày lắp" và các tin tiền của 481–482. Trigger sau khi thêm phát sinh: phát sinh GIẢM (so_tien < 0) ghi trên chính deal → "Điều chỉnh giảm"; sự cố CÓ PHÍ
--      (su_co, 471/476) → "Sự cố ảnh hưởng tiền". Tin gửi người chốt tiền công ty của deal gốc, gắn deal; chỉ tên deal + tên loại.
--   SIẾT + báo. Không ai thấy thêm số tiền. Không sửa 5 hàm chung, gop_doi_tac, gui_thong_bao, ghi_phat_sinh, su_co_truoc_them.
--   Hoàn tác: 481_sua_tien_bat_ly_do_rollback.sql.
begin;

-- Báo người chốt tiền công ty của thẻ d (+ Sale phụ trách khi p_sale), trừ chính người làm. Nội bộ.
create function public.bao_nguoi_chot_tien(d public.ban_ghi, p_tin text, p_sale boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare n uuid;
begin
  for n in
    select x from public.nguoi_quan_ly_module(d.cong_ty_id, 'crm') x
    union select d.phu_trach_id where p_sale
  loop
    if n is not null and n is distinct from public.toi() then perform public.gui_thong_bao(d.he_sinh_thai_id, n, left(p_tin, 500), d.id); end if;
  end loop;
end $$;
revoke execute on function public.bao_nguoi_chot_tien(public.ban_ghi, text, boolean) from public, anon, authenticated;

-- ── 1. Sửa đơn / hoá đơn (thân 258 + lý do khi hạ tổng hoá đơn đã có khoản thu) ──
create or replace function public.sua_chung_tu(p_id uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; d jsonb := coalesce(p_du_lieu, '{}'); v jsonb; h public.hang_hoa; v_i int := 0; v_thu numeric; v_tong numeric;
  v_truoc jsonb; r public.chung_tu_dong; v_ly text := trim(coalesce(p_du_lieu ->> 'ly_do', '')); v_ha boolean := false; b public.ban_ghi;
begin
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if;
  b := public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if c.loai = 'bao_gia' then raise exception 'Báo giá không sửa trực tiếp — sửa dòng hàng của thẻ rồi tạo báo giá phiên bản mới'; end if;
  if c.trang_thai = 'huy' then raise exception 'Chứng từ đã huỷ — không sửa được'; end if;
  if c.loai = 'don_hang' and c.trang_thai = 'hoan_thanh' then raise exception 'Đơn đã hoàn thành — chuyển về "Đang làm" rồi mới sửa'; end if;
  if c.loai = 'don_hang' and (d ? 'dong' or d ? 'chiet_khau' or d ? 'chiet_khau_kieu')
     and exists (select 1 from public.chung_tu x where x.goc_id = p_id and x.trang_thai <> 'huy') then
    raise exception 'Đơn đã lập hoá đơn — sửa dòng hàng ở hoá đơn, hoặc huỷ hoá đơn trước';
  end if;
  v_truoc := jsonb_build_object('han', c.han, 'ngay', c.ngay, 'ghi_chu', c.ghi_chu, 'dieu_khoan', c.dieu_khoan,
    'chiet_khau_kieu', c.chiet_khau_kieu, 'chiet_khau', c.chiet_khau, 'tong_tien', c.tong_tien);

  if d ? 'han' then c.han := nullif(d ->> 'han', '')::date; end if;
  if d ? 'ngay' then c.ngay := coalesce(nullif(d ->> 'ngay', '')::date, c.ngay); end if;
  if d ? 'ghi_chu' then c.ghi_chu := nullif(trim(d ->> 'ghi_chu'), ''); end if;
  if d ? 'dieu_khoan' then c.dieu_khoan := nullif(trim(d ->> 'dieu_khoan'), ''); end if;
  if length(c.ghi_chu) > 2000 or length(c.dieu_khoan) > 2000 then raise exception 'Ghi chú / điều khoản tối đa 2000 ký tự'; end if;
  if d ? 'chiet_khau_kieu' then c.chiet_khau_kieu := coalesce(nullif(d ->> 'chiet_khau_kieu', ''), 'tien'); end if;
  if d ? 'chiet_khau' then c.chiet_khau := coalesce((d ->> 'chiet_khau')::numeric, 0); end if;
  if c.chiet_khau_kieu not in ('tien', 'phan_tram') or c.chiet_khau < 0 or (c.chiet_khau_kieu = 'phan_tram' and c.chiet_khau > 100)
     or (c.chiet_khau_kieu = 'tien' and c.chiet_khau <> round(c.chiet_khau)) then
    raise exception 'Chiết khấu tổng không hợp lệ (số tiền ≥ 0 hoặc 0–100%%)';
  end if;
  update public.chung_tu set han = c.han, ngay = c.ngay, ghi_chu = c.ghi_chu, dieu_khoan = c.dieu_khoan,
    chiet_khau_kieu = c.chiet_khau_kieu, chiet_khau = c.chiet_khau, cap_nhat_luc = now() where id = p_id;

  if d ? 'dong' then
    if jsonb_typeof(d -> 'dong') <> 'array' then raise exception 'Danh sách dòng hàng không hợp lệ'; end if;
    if jsonb_array_length(d -> 'dong') = 0 then raise exception 'Chứng từ phải có ít nhất một dòng hàng'; end if;
    if jsonb_array_length(d -> 'dong') > 200 then raise exception 'Mỗi chứng từ tối đa 200 dòng hàng'; end if;
    delete from public.chung_tu_dong where chung_tu_id = p_id;
    for v in select * from jsonb_array_elements(d -> 'dong') loop
      v_i := v_i + 1;
      h := null;
      if nullif(v ->> 'hang_hoa_id', '') is not null then
        select * into h from public.hang_hoa where id = (v ->> 'hang_hoa_id')::uuid
          and he_sinh_thai_id = c.he_sinh_thai_id and (cong_ty_id is null or cong_ty_id = c.cong_ty_id);
        if not found then raise exception 'Dòng %: hàng không có trong danh mục của công ty này', v_i; end if;
      end if;
      begin
        -- chung_tu_dong chỉ có vài ràng buộc (dòng vốn chép từ ban_ghi_dong đã kiểm) → kiểm ở đây đủ như ban_ghi_dong
        r.ten := coalesce(nullif(trim(v ->> 'ten'), ''), h.ten);
        r.don_vi := coalesce(nullif(trim(v ->> 'don_vi'), ''), h.don_vi, 'cái');
        r.so_luong := (v ->> 'so_luong')::numeric;
        r.don_gia := coalesce((v ->> 'don_gia')::numeric, h.gia_ban, 0);
        r.chiet_khau := coalesce((v ->> 'chiet_khau')::numeric, 0);
        r.thue := coalesce((v ->> 'thue')::numeric, 0);
        r.mo_ta := nullif(trim(v ->> 'mo_ta'), '');
        if coalesce(length(r.ten), 0) not between 1 and 255 or length(r.don_vi) > 30 or not coalesce(r.so_luong > 0, false) or r.don_gia < 0
           or r.chiet_khau not between 0 and 100 or r.thue not between 0 and 100 or length(r.mo_ta) > 1000 then
          raise check_violation;
        end if;
        insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta,
                                          nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von)
        values (p_id, v_i, h.id, r.ten, r.don_vi, r.so_luong, r.don_gia, r.chiet_khau, r.thue, r.mo_ta,
          nullif(trim(v ->> 'nhom'), ''), nullif(trim(v ->> 'quy_cach'), ''), coalesce((v ->> 'he_so')::numeric, 1),
          coalesce((v ->> 'tang')::boolean, false), (v ->> 'thanh_tien_khoa')::numeric,
          case when v ? 'gia_von' then nullif((v ->> 'gia_von'), '')::numeric else h.gia_von end);   -- 258
      exception when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range or invalid_parameter_value then
        raise exception 'Dòng %: dữ liệu không hợp lệ (cần tên, số lượng > 0, đơn giá ≥ 0, chiết khấu / thuế 0–100%%, diễn giải ≤ 1000 ký tự, nhóm / quy cách ≤ 200 ký tự, hệ số > 0, thành tiền khoá ≥ 0)', v_i;
      end;
    end loop;
  end if;

  perform public.tinh_tong_chung_tu(p_id);
  select tong_tien into v_tong from public.chung_tu where id = p_id;
  if c.loai = 'hoa_don' then
    select coalesce(sum(so_tien), 0) into v_thu from public.khoan_thu where chung_tu_id = p_id;
    if v_thu > v_tong then
      raise exception 'Tổng mới (% đ) nhỏ hơn số đã thu (% đ) — xoá bớt khoản thu trước', to_char(v_tong, 'FM999G999G999G999'), to_char(v_thu, 'FM999G999G999G999');
    end if;
    -- 481: hạ tổng hoá đơn đã thu tiền = viết lại doanh thu → bắt lý do, báo người chốt tiền
    v_ha := v_thu > 0 and v_tong < c.tong_tien;
    if v_ha and length(v_ly) < 10 then
      raise exception 'Cần lý do — hoá đơn đã có khoản thu mà tổng mới nhỏ hơn tổng cũ: ghi lý do ít nhất 10 ký tự';
    end if;
    perform public.cap_nhat_tt_hoa_don(p_id);
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'UPDATE', v_truoc,
          jsonb_build_object('han', c.han, 'ngay', c.ngay, 'ghi_chu', c.ghi_chu, 'dieu_khoan', c.dieu_khoan, 'chiet_khau_kieu', c.chiet_khau_kieu,
            'chiet_khau', c.chiet_khau, 'tong_tien', v_tong, 'sua_dong', d ? 'dong')
            || case when v_ha then jsonb_build_object('ly_do', left(v_ly, 500)) else '{}' end, c.cong_ty_id, c.he_sinh_thai_id);
  if v_ha then
    perform public.bao_nguoi_chot_tien(b, 'Sửa giảm hoá đơn ' || public.ma_chung_tu(c.loai, c.so, c.phien_ban) || ' của ' || public.nhan_ban_ghi(b)
      || ' sau khi đã thu tiền. Lý do: ' || left(v_ly, 300), true);
  end if;
end $$;
revoke all on function public.sua_chung_tu(uuid, jsonb) from public, anon;
grant execute on function public.sua_chung_tu(uuid, jsonb) to authenticated;

-- ── 2. Đợt thanh toán (thân 461 + p_ly_do khi dời / bỏ hạn / xoá đợt đã tới hạn) ──
drop function public.luu_dot_tt(uuid, jsonb);
create function public.luu_dot_tt(p_ban_ghi uuid, p_ds jsonb, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v jsonb; v_i int := 0; v_giu uuid[] := '{}'; v_id uuid; v_truoc jsonb; v_sau jsonb;
        v_ly text := trim(coalesce(p_ly_do, '')); v_moc date; v_doi text;
begin
  b := public.kiem_quyen_tien(p_ban_ghi, 'sua');
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) > 20 then raise exception 'Tối đa 20 đợt thanh toán'; end if;
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'so_tien', so_tien, 'han', han) order by thu_tu), '[]') into v_truoc
  from public.ban_ghi_dot_tt where ban_ghi_id = p_ban_ghi;
  -- 481: mốc "đã tới hạn" như cổng giao hàng (460): max(hôm nay, ngày giao lớn nhất của thẻ con còn sống)
  with recursive c(id, sau) as (
    select p_ban_ghi, 0
    union all
    select lk.dich_id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id where c.sau < 4)
  select greatest((now() at time zone 'Asia/Ho_Chi_Minh')::date, max(x.ngay_giao)) into v_moc
  from c join public.ban_ghi x on x.id = c.id and x.da_xoa_luc is null where c.sau > 0;
  v_moc := coalesce(v_moc, (now() at time zone 'Asia/Ho_Chi_Minh')::date);
  for v in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1;
    begin
      if nullif(v ->> 'id', '') is not null then
        update public.ban_ghi_dot_tt set thu_tu = v_i, ten = trim(v ->> 'ten'), so_tien = (v ->> 'so_tien')::numeric, han = (v ->> 'han')::date
          where id = (v ->> 'id')::uuid and ban_ghi_id = p_ban_ghi returning id into v_id;
        if v_id is null then raise exception 'Đợt % không thuộc thẻ này', v_i; end if;
      else
        insert into public.ban_ghi_dot_tt (ban_ghi_id, thu_tu, ten, so_tien, han)
        values (p_ban_ghi, v_i, trim(v ->> 'ten'), (v ->> 'so_tien')::numeric, (v ->> 'han')::date) returning id into v_id;
      end if;
    exception when check_violation or not_null_violation or invalid_text_representation or invalid_datetime_format or numeric_value_out_of_range then
      raise exception 'Đợt %: cần tên và số tiền > 0', v_i;
    end;
    v_giu := v_giu || v_id; v_id := null;
  end loop;
  delete from public.ban_ghi_dot_tt where ban_ghi_id = p_ban_ghi and id <> all (v_giu);
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'so_tien', so_tien, 'han', han) order by thu_tu), '[]') into v_sau
  from public.ban_ghi_dot_tt where ban_ghi_id = p_ban_ghi;
  -- đợt cũ đã tới hạn mà nay không còn tới hạn (dời qua mốc / bỏ hạn / xoá)
  select string_agg('"' || (o ->> 'ten') || '" ' || to_char((o ->> 'han')::date, 'DD/MM') || ' → '
           || coalesce(to_char((n ->> 'han')::date, 'DD/MM'), case when n is null then 'xoá đợt' else 'bỏ hạn' end), ', ')
    into v_doi
  from jsonb_array_elements(v_truoc) o left join lateral (select x from jsonb_array_elements(v_sau) x where x ->> 'id' = o ->> 'id') s(n) on true
  where (o ->> 'han')::date <= v_moc and (n is null or n ->> 'han' is null or (n ->> 'han')::date > v_moc);
  -- đã thu đủ phần tới hạn trước khi sửa thì cổng vốn mở — dời không vượt cổng, không cần lý do
  if v_doi is not null and (select coalesce(sum((o ->> 'so_tien')::numeric), 0) from jsonb_array_elements(v_truoc) o where (o ->> 'han')::date <= v_moc)
       <= (select coalesce(sum(k.so_tien), 0) from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id
           where c.ban_ghi_id = p_ban_ghi and c.trang_thai <> 'huy') then
    v_doi := null;
  end if;
  if v_doi is not null and length(v_ly) < 10 then
    raise exception 'Cần lý do — dời hạn đợt đã tới hạn (%) mở cổng giao hàng như ghi đè: ghi lý do ít nhất 10 ký tự', v_doi;
  end if;
  if v_sau is distinct from v_truoc then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_dot_tt', p_ban_ghi::text, 'UPDATE', jsonb_build_object('dot', v_truoc),
            jsonb_build_object('dot', v_sau) || case when v_doi is not null then jsonb_build_object('ly_do', left(v_ly, 500)) else '{}' end,
            b.cong_ty_id, b.he_sinh_thai_id);
  end if;
  if v_doi is not null then
    v_doi := 'Dời hạn đợt đã tới hạn của ' || public.nhan_ban_ghi(b) || ': ' || v_doi || '. Lý do: ' || left(v_ly, 300);
    perform public.bao_nguoi_chot_tien(b, v_doi, true);
    insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung) values (b.id, public.toi(), left(v_doi, 5000));
  end if;
end $$;
revoke execute on function public.luu_dot_tt(uuid, jsonb, text) from public, anon;
grant execute on function public.luu_dot_tt(uuid, jsonb, text) to authenticated;

-- ── 3. Tin gấp + tin tiền cho người chốt tiền ──
create function public.thong_bao_gap_tien() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.gap := new.gap or new.noi_dung ~ '^(Xưởng gia hạn .* sau ngày lắp|Dời hạn đợt đã tới hạn|Sửa giảm hoá đơn|Điều chỉnh giảm|Sự cố ảnh hưởng tiền)';
  return new;
end $$;
create trigger dat_gap_tien before insert on public.thong_bao for each row execute function public.thong_bao_gap_tien();

create function public.bao_tien_phat_sinh() returns trigger
language plpgsql security definer set search_path = '' as $$
declare x public.ban_ghi; d public.ban_ghi;
begin
  select * into x from public.ban_ghi where id = new.ban_ghi_id;
  select * into d from public.ban_ghi where id = public.the_deal_goc(x.id);
  if not found then d := x; end if;
  -- giảm ghi ở thẻ khác (xưởng / lắp, có thể công ty khác) là chi phí của bên đó — không báo bên bán
  if new.so_tien < 0 and d.id <> x.id then return null; end if;
  perform public.bao_nguoi_chot_tien(d, case when new.so_tien < 0
      then 'Điều chỉnh giảm: ' || public.nhan_ban_ghi(d) || ' có phát sinh giảm "' || new.loai_ten || '". Mở deal xem lý do.'
      else 'Sự cố ảnh hưởng tiền ở phần lắp đặt của ' || public.nhan_ban_ghi(d) || '. Mở deal xem chi tiết.' end, false);
  return null;
end $$;
create trigger bao_tien_phat_sinh after insert on public.ban_ghi_phat_sinh
  for each row when (new.so_tien < 0 or (new.su_co is not null and new.co_phi)) execute function public.bao_tien_phat_sinh();
-- hàm trigger: client không gọi trực tiếp (049 DEF-4)
revoke execute on function public.thong_bao_gap_tien(), public.bao_tien_phat_sinh() from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('481_sua_tien_bat_ly_do');

commit;
