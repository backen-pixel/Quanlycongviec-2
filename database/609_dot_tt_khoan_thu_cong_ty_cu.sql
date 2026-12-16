-- DOI-AI
-- 609 (T-500, soát bù PR #29: T-486 — nợ ghi ở 599 dòng 11–12, và NÊN SỬA #12 của Codex miền a): luu_dot_tt kiểm theo công ty của khoản thu.
--   Lỗi: luu_dot_tt (481) kiểm quyền bằng kiem_quyen_tien(thẻ, 'sua') theo công ty ĐANG giữ thẻ. Sau doi_cong_ty_crm A → B, quản trị B xoá được đợt thanh toán
--     mà khoản thu của A đang gắn dot_id (khoá ngoại đặt dot_id về null) hoặc đổi tên / số tiền / hạn đợt đó (nhãn trong sổ thu của A đổi theo). Tiền vẫn đúng, nhưng vết của A bị công ty khác sửa.
--   Sửa: hàm nội bộ mới kiem_dot_tt_cong_ty_cu (quy tắc 599 kiem_quyen_chung_tu: chứng từ công ty cũ chỉ đọc): đợt có khoản thu (kể cả dòng đảo) của chứng từ thuộc công ty khác công ty đang giữ thẻ
--     thì xoá / đổi tên / số tiền / hạn → 42501 (kể cả quản trị HST); luu_dot_tt gọi hàm này ngay sau cổng quyền cũ. Đợt khác, thêm đợt mới, đổi thứ tự: như cũ.
--   Soát vòng 1: hàm cũng từ chối payload có id đợt trùng (so theo uuid): luu_dot_tt UPDATE mọi mục có id nên gửi cùng id hai lần (mục đầu giữ nguyên, mục sau đổi nhãn) qua được cổng. Đây là chặn mới, kể cả thẻ chưa đổi công ty (payload như vậy luôn là dữ liệu sai).
--   luu_dot_tt: thân 481 của pkmax-bit + CHỈ CHÈN một câu perform đánh dấu /* 609 */ (đăng ký GOP_THAN). Không đổi chữ ký / quyền.
--   SIẾT: công ty nhận thẻ không còn xoá / đổi nhãn đợt gắn khoản thu của công ty cũ. Test chéo công ty ở 609 (quản trị B, kế toán A, quản trị C, quản trị HST, thẻ chưa đổi công ty).
--   Lui: 609_dot_tt_khoan_thu_cong_ty_cu_rollback.sql. Test: database/tests/609_dot_tt_khoan_thu_cong_ty_cu.test.sql.
begin;

-- Cổng quyền của đợt thanh toán theo công ty của KHOẢN THU (pháp nhân lập chứng từ), như 599 kiem_quyen_chung_tu: đợt có khoản thu (kể cả dòng đảo) của chứng từ
-- thuộc công ty KHÁC công ty đang giữ thẻ là vết của công ty cũ → xoá / đổi tên / số tiền / hạn đều 42501, kể cả quản trị HST. Đợt khác, thêm đợt mới, đổi thứ tự: như cũ.
-- p_ds là danh sách đợt người dùng gửi (cùng định dạng luu_dot_tt). Dữ liệu sai kiểu: để luu_dot_tt báo lỗi riêng. Hàm nội bộ.
create function public.kiem_dot_tt_cong_ty_cu(p_ban_ghi uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare t public.ban_ghi_dot_tt; v_ct uuid; v_moi jsonb; v_doi boolean; v_x jsonb; v_u uuid; v_thay uuid[] := '{}';
begin
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then return; end if;
  -- soát vòng 1: luu_dot_tt chạy UPDATE cho MỌI mục có id, nên cùng một id gửi hai lần (mục đầu giữ nguyên, mục sau đổi nhãn) vượt được cổng bên dưới.
  -- Từ chối id trùng, so theo kiểu uuid (id viết hoa / có ngoặc vẫn là cùng id). Id sai kiểu: bỏ qua, luu_dot_tt tự báo lỗi cả lần gọi.
  for v_x in select x from jsonb_array_elements(p_ds) x loop
    begin
      v_u := nullif(v_x ->> 'id', '')::uuid;
    exception when invalid_text_representation then return;
    end;
    if v_u is not null then
      if v_u = any (v_thay) then raise exception 'Danh sách đợt có đợt bị gửi trùng (cùng một id hai lần) — mỗi đợt chỉ một mục'; end if;
      v_thay := v_thay || v_u;
    end if;
  end loop;
  select cong_ty_id into v_ct from public.ban_ghi where id = p_ban_ghi;
  for t in select d.* from public.ban_ghi_dot_tt d where d.ban_ghi_id = p_ban_ghi
           and exists (select 1 from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id where k.dot_id = d.id and c.cong_ty_id <> v_ct) loop
    v_moi := null;
    select x into v_moi from jsonb_array_elements(p_ds) x where t.id = any (v_thay) and nullif(x ->> 'id', '')::uuid = t.id limit 1;
    v_doi := v_moi is null;
    if not v_doi then
      begin
        v_doi := trim(v_moi ->> 'ten') is distinct from t.ten or (v_moi ->> 'so_tien')::numeric is distinct from t.so_tien
                 or nullif(v_moi ->> 'han', '')::date is distinct from t.han;
      exception when others then v_doi := false;
      end;
    end if;
    if v_doi then
      raise exception 'Đợt "%" đã có khoản thu của công ty cũ của thẻ (thẻ đã đổi công ty) — giữ làm vết, không xoá / đổi được. Thêm đợt mới cho công ty đang giữ thẻ', t.ten using errcode = '42501';
    end if;
  end loop;
end $$;
revoke all on function public.kiem_dot_tt_cong_ty_cu(uuid, jsonb) from public, anon, authenticated;

-- luu_dot_tt (thân 481 + 609 chỉ chèn khối, đánh dấu /* 609 */)
create or replace function public.luu_dot_tt(p_ban_ghi uuid, p_ds jsonb, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v jsonb; v_i int := 0; v_giu uuid[] := '{}'; v_id uuid; v_truoc jsonb; v_sau jsonb;
        v_ly text := trim(coalesce(p_ly_do, '')); v_moc date; v_doi text;
begin
  b := public.kiem_quyen_tien(p_ban_ghi, 'sua'); /* 609 */ perform public.kiem_dot_tt_cong_ty_cu(p_ban_ghi, p_ds); /* 609 */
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


insert into public.schema_migrations (ten) values ('609_dot_tt_khoan_thu_cong_ty_cu');

commit;
