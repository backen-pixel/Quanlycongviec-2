-- Hoàn tác 481: trả thân 258 của sua_chung_tu, thân 461 của luu_dot_tt (2 tham số); bỏ trigger tin gấp tiền và tin phát sinh giảm / sự cố
--   có phí. Nhật ký và tin đã gửi giữ nguyên. Không đổi dữ liệu tiền.
begin;

drop trigger if exists bao_tien_phat_sinh on public.ban_ghi_phat_sinh;
drop trigger if exists dat_gap_tien on public.thong_bao;
drop function if exists public.bao_tien_phat_sinh();
drop function if exists public.thong_bao_gap_tien();

CREATE OR REPLACE FUNCTION public.sua_chung_tu(p_id uuid, p_du_lieu jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c public.chung_tu; d jsonb := coalesce(p_du_lieu, '{}'); v jsonb; h public.hang_hoa; v_i int := 0; v_thu numeric; v_tong numeric;
  v_truoc jsonb; r public.chung_tu_dong;
begin
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if;
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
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
    perform public.cap_nhat_tt_hoa_don(p_id);
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'UPDATE', v_truoc,
          jsonb_build_object('han', c.han, 'ngay', c.ngay, 'ghi_chu', c.ghi_chu, 'dieu_khoan', c.dieu_khoan, 'chiet_khau_kieu', c.chiet_khau_kieu,
            'chiet_khau', c.chiet_khau, 'tong_tien', v_tong, 'sua_dong', d ? 'dong'), c.cong_ty_id, c.he_sinh_thai_id);
end $function$;
revoke all on function public.sua_chung_tu(uuid, jsonb) from public, anon;
grant execute on function public.sua_chung_tu(uuid, jsonb) to authenticated;

drop function if exists public.luu_dot_tt(uuid, jsonb, text);
create function public.luu_dot_tt(p_ban_ghi uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v jsonb; v_i int := 0; v_giu uuid[] := '{}'; v_id uuid; v_truoc jsonb; v_sau jsonb;
begin
  b := public.kiem_quyen_tien(p_ban_ghi, 'sua');
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) > 20 then raise exception 'Tối đa 20 đợt thanh toán'; end if;
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'so_tien', so_tien, 'han', han) order by thu_tu), '[]') into v_truoc
  from public.ban_ghi_dot_tt where ban_ghi_id = p_ban_ghi;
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
  if v_sau is distinct from v_truoc then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_dot_tt', p_ban_ghi::text, 'UPDATE', jsonb_build_object('dot', v_truoc), jsonb_build_object('dot', v_sau),
            b.cong_ty_id, b.he_sinh_thai_id);
  end if;
end $$;
revoke execute on function public.luu_dot_tt(uuid, jsonb) from public, anon;
grant execute on function public.luu_dot_tt(uuid, jsonb) to authenticated;

drop function if exists public.bao_nguoi_chot_tien(public.ban_ghi, text, boolean);

delete from public.schema_migrations where ten = '481_sua_tien_bat_ly_do';

commit;
