-- 461: TIỀN — THU KHÔNG VƯỢT DEAL (K2), XOÁ KHOẢN THU GIỮ ĐỦ DẤU VẾT (K3), SỬA LỊCH THANH TOÁN CÓ NHẬT KÝ (K4), CÔNG NỢ CỘNG HOÁ ĐƠN GIẢM.
--   docs/nghien-cuu/thu-vai/bao-cao-tong-hop.md mục 4 hàng 4–6 (phần "làm được ngay": chỉ siết + ghi dấu vết; KHÔNG đổi cách ghi sổ).
--   · K2 ghi_khoan_thu: ngoài "không thu quá số còn nợ của hoá đơn" (086) thêm "không thu quá số còn phải thu của DEAL" = tổng hoá đơn chưa huỷ
--     của thẻ (gồm hoá đơn điều chỉnh giảm ÂM, 425) − đã thu. Trước đây giảm 20 tr rồi thu đủ hoá đơn gốc → khách trả dư, tab Tiền âm.
--     Khoá tư vấn theo thẻ để hai khoản thu cùng lúc trên hai hoá đơn của một deal không cùng lọt.
--   · K3 xoa_khoan_thu: nhật ký DELETE giữ nguyên dòng đã xoá ở "truoc" (số tiền, ngày, hình thức, đợt, hoá đơn, ghi chú, người ghi, lúc ghi);
--     "sau" giữ {hoa_don} như cũ. Vẫn xoá cứng như 086 — "Sale không xoá, kế toán đảo bút" là cách ghi sổ, TRÌNH anh Hùng.
--   · K4 luu_dot_tt: nhật ký UPDATE trên thẻ (bang ban_ghi_dot_tt) với danh sách đợt trước / sau, chỉ khi có đổi. Cảnh báo tổng đợt ≠ tổng
--     hoá đơn và tô đỏ đợt quá hạn làm ở giao diện. "Ai được sửa đợt đã tới hạn" là TRÌNH.
--   · Công nợ (ds_chung_tu, lọc con_no): lấy cả hoá đơn còn chênh khác 0 (hoá đơn giảm âm), để tổng Công nợ = còn phải thu của tab Tiền.
--   Quyền KHÔNG đổi: cùng kiem_quyen_tien(…, 'chot') / ('sua') như 086; nhật ký chỉ người có "nhat_ky.xem" / quản trị HST đọc (RLS 004),
--   như nhật ký sửa chứng từ 254 đã ghi tổng tiền. Thẻ không hiện bảng này ở dòng thời gian.
--   Thay thân: ghi_khoan_thu, xoa_khoan_thu, luu_dot_tt (086), ds_chung_tu (191). Không đụng 5 hàm chung, ghi_phat_sinh, gui_thong_bao.
--   Hoàn tác: 461_khoan_thu_dau_vet_rollback.sql.
begin;

-- Ghi một khoản thu vào hoá đơn (thân 086 + K2). {so_tien, ngay?, hinh_thuc?, dot_id?, ghi_chu?}.
create or replace function public.ghi_khoan_thu(p_hoa_don uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; v_tien numeric; v_con numeric; v_con_the numeric; v_dot uuid; v_id uuid;
begin
  select * into c from public.chung_tu where id = p_hoa_don and loai = 'hoa_don' for update;
  if not found then raise exception 'Không có hoá đơn này'; end if;
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if c.trang_thai = 'huy' then raise exception 'Hoá đơn đã huỷ'; end if;
  v_tien := (p_du_lieu ->> 'so_tien')::numeric;
  if v_tien is null or v_tien <= 0 then raise exception 'Số tiền thu phải lớn hơn 0'; end if;
  perform pg_advisory_xact_lock(hashtext('khoan_thu:' || c.ban_ghi_id::text));
  v_con := c.tong_tien - coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p_hoa_don), 0);
  if v_tien > v_con then raise exception 'Thu vượt số còn nợ của hoá đơn (còn % đ)', to_char(v_con, 'FM999G999G999G999'); end if;
  -- 461: còn phải thu của cả deal (hoá đơn giảm âm trừ vào) — cùng cách tính tien_du_an / ghi_phat_sinh 425
  select coalesce(sum(x.tong_tien), 0) - coalesce(sum((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = x.id)), 0) into v_con_the
  from public.chung_tu x where x.ban_ghi_id = c.ban_ghi_id and x.loai = 'hoa_don' and x.trang_thai <> 'huy';
  if v_tien > v_con_the then
    raise exception 'Thu vượt số còn phải thu của deal (còn % đ, đã trừ hoá đơn giảm)', to_char(greatest(v_con_the, 0), 'FM999G999G999G999');
  end if;
  v_dot := nullif(p_du_lieu ->> 'dot_id', '')::uuid;
  if v_dot is not null and not exists (select 1 from public.ban_ghi_dot_tt where id = v_dot and ban_ghi_id = c.ban_ghi_id) then
    raise exception 'Đợt thanh toán không thuộc thẻ này';
  end if;
  begin
    insert into public.khoan_thu (chung_tu_id, dot_id, so_tien, ngay, hinh_thuc, ghi_chu, nguoi_tao)
    values (p_hoa_don, v_dot, v_tien, coalesce((p_du_lieu ->> 'ngay')::date, (now() at time zone 'Asia/Ho_Chi_Minh')::date),
            coalesce(p_du_lieu ->> 'hinh_thuc', 'chuyen_khoan'), nullif(trim(p_du_lieu ->> 'ghi_chu'), ''), public.toi())
    returning id into v_id;
  exception when check_violation or invalid_datetime_format then raise exception 'Khoản thu không hợp lệ (ngày, hình thức)'; end;
  perform public.cap_nhat_tt_hoa_don(p_hoa_don);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'khoan_thu', v_id::text, 'INSERT', jsonb_build_object('hoa_don', p_hoa_don), c.cong_ty_id, c.he_sinh_thai_id);
  return v_id;
end $$;

-- Xoá khoản thu (thân 086 + K3): nhật ký giữ nguyên dòng đã xoá.
create or replace function public.xoa_khoan_thu(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; k public.khoan_thu;
begin
  select * into k from public.khoan_thu where id = p_id;
  if not found then raise exception 'Không có khoản thu này'; end if;
  select * into c from public.chung_tu where id = k.chung_tu_id for update;
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  delete from public.khoan_thu where id = p_id;
  perform public.cap_nhat_tt_hoa_don(c.id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'khoan_thu', p_id::text, 'DELETE',
          jsonb_build_object('hoa_don', c.id, 'ma_hoa_don', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'the', c.ban_ghi_id,
            'so_tien', k.so_tien, 'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'dot_id', k.dot_id,
            'dot', (select ten from public.ban_ghi_dot_tt where id = k.dot_id), 'ghi_chu', k.ghi_chu, 'nguoi_tao', k.nguoi_tao, 'tao_luc', k.tao_luc),
          jsonb_build_object('hoa_don', c.id), c.cong_ty_id, c.he_sinh_thai_id);
end $$;

-- Đợt thanh toán của thẻ (thân 086 + K4: nhật ký trước / sau khi có đổi).
create or replace function public.luu_dot_tt(p_ban_ghi uuid, p_ds jsonb) returns void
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

-- Danh sách chứng từ (thân 191). 461: lọc con_no lấy hoá đơn còn chênh KHÁC 0 (cả hoá đơn giảm âm) để tổng Công nợ = còn phải thu thật.
CREATE OR REPLACE FUNCTION public.ds_chung_tu(p_cong_ty uuid, p_loai text, p_loc jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_tim text := lower(nullif(trim(p_loc ->> 'tim'), ''));
begin
  if p_loai not in ('bao_gia', 'don_hang', 'hoa_don') then raise exception 'Loại chứng từ không hợp lệ'; end if;
  select coalesce(jsonb_agg(x order by x ->> 'ngay' desc, x ->> 'ma' desc), '[]') into v from (
    select jsonb_build_object('id', c.id, 'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'trang_thai', c.trang_thai, 'ngay', c.ngay, 'han', c.han, 'het_han', public.bao_gia_het_han(c.loai, c.trang_thai, c.han),
        'tong_tien', c.tong_tien, 'da_thu', t.thu, 'con_no', case when c.loai = 'hoa_don' and c.trang_thai <> 'huy' then c.tong_tien - t.thu end,
        'ban_ghi_id', b.id, 'the_so', b.so, 'tieu_de', b.tieu_de, 'module', m.ma, 'khach', d.ten, 'phu_trach', nv.ho_ten) x
    from public.chung_tu c
    join public.ban_ghi b on b.id = c.ban_ghi_id
    join public.module m on m.id = b.module_id
    left join public.doi_tac d on d.id = b.doi_tac_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    cross join lateral (select coalesce(sum(k.so_tien), 0) thu from public.khoan_thu k where k.chung_tu_id = c.id) t
    where c.cong_ty_id = p_cong_ty and c.loai = p_loai
      and (nullif(p_loc ->> 'trang_thai', '') is null or c.trang_thai = p_loc ->> 'trang_thai')
      and (nullif(p_loc ->> 'tu', '') is null or c.ngay >= (p_loc ->> 'tu')::date)
      and (nullif(p_loc ->> 'den', '') is null or c.ngay <= (p_loc ->> 'den')::date)
      and (coalesce((p_loc ->> 'het_han')::boolean, false) = false or public.bao_gia_het_han(c.loai, c.trang_thai, c.han))
      and (coalesce((p_loc ->> 'con_no')::boolean, false) = false or (c.trang_thai <> 'huy' and c.tong_tien <> t.thu))
      and (v_tim is null or lower(public.ma_chung_tu(c.loai, c.so, c.phien_ban)) like '%' || v_tim || '%'
           or lower(b.tieu_de) like '%' || v_tim || '%' or lower(coalesce(d.ten, '')) like '%' || v_tim || '%')
      and public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
    order by c.ngay desc limit 1000) s;
  if jsonb_array_length(v) > 0 then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'chung_tu', 'ds:' || p_loai, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return v;
end $function$;

revoke execute on function public.ghi_khoan_thu(uuid, jsonb), public.xoa_khoan_thu(uuid), public.luu_dot_tt(uuid, jsonb),
  public.ds_chung_tu(uuid, text, jsonb) from public, anon;
grant execute on function public.ghi_khoan_thu(uuid, jsonb), public.xoa_khoan_thu(uuid), public.luu_dot_tt(uuid, jsonb),
  public.ds_chung_tu(uuid, text, jsonb) to authenticated;

insert into public.schema_migrations (ten) values ('461_khoan_thu_dau_vet');

commit;
