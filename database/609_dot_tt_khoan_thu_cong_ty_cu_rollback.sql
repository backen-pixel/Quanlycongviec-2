-- DOI-AI
-- Lui 609: trả luu_dot_tt về đúng thân 481_sua_tien_bat_ly_do.sql, bỏ hàm nội bộ kiem_dot_tt_cong_ty_cu, xoá dòng schema_migrations. Quyền không đổi.
begin;

-- luu_dot_tt: thân 481_sua_tien_bat_ly_do.sql
create or replace function public.luu_dot_tt(p_ban_ghi uuid, p_ds jsonb, p_ly_do text default null) returns void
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

drop function public.kiem_dot_tt_cong_ty_cu(uuid, jsonb);

delete from public.schema_migrations where ten = '609_dot_tt_khoan_thu_cong_ty_cu';

commit;
