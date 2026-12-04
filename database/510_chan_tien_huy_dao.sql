-- 510: VÁ 3 CHẶN NHÓM TIỀN (docs/soat/tien.md #1–#3, soát 04/12/2026 trên 13e116d). Chỉ SIẾT, không nới quyền ai.
--   #1 cong_tren_duong (thân 460): đi ra từ cột HUỶ coi như chưa qua cột nào → kéo Lắp đặt sang Huỷ rồi sang cột sau cổng vẫn bị cổng giao hàng
--      kiểm (trước: cột huỷ đứng sau cột cổng nên không còn cổng "trên đường" → lọt, không ghi đè, không báo). Không sửa chuyen_buoc.
--   #2 ghi_phat_sinh_dao (thân 493): không đảo phát sinh đang chờ khách (chưa có hoá đơn — đảo thì hoá đơn giảm trừ vào nợ thật).
--      dong_y_phat_sinh (thân 483): chặn đồng ý phát sinh đã bị đảo (dữ liệu cũ trước 510).
--   #3 xoa_phat_sinh (thân 130): chặn xoá phát sinh tăng đã bị đảo (xoá thì hoá đơn tăng huỷ, hoá đơn giảm còn → trừ hai lần).
--      Muốn bỏ cả hai: xoá phát sinh giảm trước (huỷ hoá đơn giảm), rồi xoá phát sinh tăng.
--   Không đụng 5 hàm chung, gop_doi_tac, ghi_phat_sinh, file 130. Hoàn tác: 510_chan_tien_huy_dao_rollback.sql.
begin;

-- #1: cột cũ là huỷ → như chưa ở cột nào (mọi cột cổng tới cột mới đều tính).
create or replace function public.cong_tren_duong(p_cu uuid, p_moi uuid) returns text
language sql stable security definer set search_path = '' as $$
  select g.ten from public.module_buoc d
  left join public.module_buoc c on c.id = p_cu and c.pipeline_id = d.pipeline_id and c.loai <> 'huy'
  join public.module_buoc g on g.pipeline_id = d.pipeline_id and g.cong_giao_hang and g.dang_hoat_dong
   and g.thu_tu <= d.thu_tu and (c.id is null or g.thu_tu > c.thu_tu)
  where d.id = p_moi and d.loai <> 'huy' and p_cu is distinct from p_moi
  order by g.thu_tu limit 1
$$;

-- #2: không đảo phát sinh đang chờ khách.
create or replace function public.ghi_phat_sinh_dao(p_ban_ghi uuid, p_du_lieu jsonb, p_dao uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare t public.ban_ghi_phat_sinh; v_id uuid; v_tien numeric;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Cần quyền sửa thẻ để ghi phát sinh' using errcode = '42501'; end if;
  select * into t from public.ban_ghi_phat_sinh where id = p_dao for update;
  if not found or t.ban_ghi_id <> p_ban_ghi then raise exception 'Phát sinh cần đảo không thuộc thẻ này'; end if;
  if not t.co_phi or t.so_tien <= 0 then raise exception 'Chỉ đảo được phát sinh có phí (tăng)'; end if;
  if t.cho_khach then raise exception 'Phát sinh đang chờ khách đồng ý (chưa lập hoá đơn) — khách không đồng ý thì xoá phát sinh, không đảo'; end if;
  if exists (select 1 from public.chung_tu c where c.id = t.hoa_don_id and c.trang_thai = 'huy') then raise exception 'Hoá đơn của phát sinh này đã huỷ — không cần đảo'; end if;
  if exists (select 1 from public.ban_ghi_phat_sinh where dao_id = p_dao) then raise exception 'Phát sinh này đã được đảo'; end if;
  begin
    v_tien := (p_du_lieu ->> 'so_tien')::numeric;
  exception when invalid_text_representation or numeric_value_out_of_range then raise exception 'Số tiền không hợp lệ';
  end;
  if v_tien > t.so_tien then raise exception 'Số giảm vượt số của phát sinh cần đảo'; end if;
  v_id := public.ghi_phat_sinh(p_ban_ghi, coalesce(p_du_lieu, '{}') || '{"giam": true}');
  update public.ban_ghi_phat_sinh set dao_id = p_dao where id = v_id;
  return v_id;
end $$;

-- #2: không đồng ý phát sinh đã bị đảo.
create or replace function public.dong_y_phat_sinh(p_id uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; b public.ban_ghi; v_so int; v_hd uuid; v_ngay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_id;
  if not found then raise exception 'Không có phát sinh này'; end if;
  select * into b from public.ban_ghi where id = p.ban_ghi_id for update;
  if not public.co_quyen_ban_ghi(b.id, 'sua') then raise exception 'Cần quyền sửa thẻ để ghi phát sinh' using errcode = '42501'; end if;
  perform public.kiem_quyen_tien(b.id, 'chot');
  select * into p from public.ban_ghi_phat_sinh where id = p_id for update;
  if not p.cho_khach then raise exception 'Phát sinh này không ở trạng thái chờ khách đồng ý'; end if;
  if exists (select 1 from public.ban_ghi_phat_sinh where dao_id = p_id) then raise exception 'Phát sinh này đã bị đảo bằng phát sinh giảm — xoá phát sinh giảm trước'; end if;
  perform pg_advisory_xact_lock(hashtext('chung_tu:' || b.cong_ty_id::text || 'hoa_don'));
  v_so := coalesce((select max(so) from public.chung_tu where cong_ty_id = b.cong_ty_id and loai = 'hoa_don'), 0) + 1;
  insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, ngay, ghi_chu,
                               tong_truoc_thue, tien_thue, tong_tien, nguoi_tao)
  values (b.he_sinh_thai_id, b.cong_ty_id, b.id, 'hoa_don', v_so, 'chua_thu', v_ngay,
          left('Phát sinh: ' || p.loai_ten || coalesce(' — ' || p.ghi_chu, ''), 2000), p.so_tien, 0, p.so_tien, public.toi())
  returning id into v_hd;
  insert into public.chung_tu_dong (chung_tu_id, thu_tu, ten, don_vi, so_luong, don_gia, chiet_khau, thue)
  values (v_hd, 1, 'Phát sinh: ' || p.loai_ten, 'lần', 1, p.so_tien, 0, 0);
  update public.ban_ghi_phat_sinh set cho_khach = false, hoa_don_id = v_hd where id = p_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', v_hd::text, 'INSERT', jsonb_build_object('loai', 'hoa_don', 'ma', public.ma_chung_tu('hoa_don', v_so, 1), 'the', b.id,
            'tu', 'phat_sinh_khach_dong_y'), b.cong_ty_id, b.he_sinh_thai_id),
         (auth.uid(), 'ban_ghi_phat_sinh', b.id::text, 'UPDATE', jsonb_build_object('id', p_id, 'loai', p.loai_ten, 'khach_dong_y', true),
            b.cong_ty_id, b.he_sinh_thai_id);
  return v_hd;
end $$;

-- #3: không xoá phát sinh tăng đã bị đảo.
create or replace function public.xoa_phat_sinh(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; b public.ban_ghi;
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_id;
  if not found then raise exception 'Không có phát sinh này'; end if;
  select * into b from public.ban_ghi where id = p.ban_ghi_id for update;
  if not public.co_quyen_ban_ghi(b.id, 'sua') then raise exception 'Cần quyền sửa thẻ để xoá phát sinh' using errcode = '42501'; end if;
  if p.co_phi then perform public.kiem_quyen_tien(b.id, 'chot'); end if;
  if exists (select 1 from public.ban_ghi_phat_sinh where dao_id = p_id) then
    raise exception 'Phát sinh này đã bị đảo bằng phát sinh giảm — xoá phát sinh giảm đảo nó trước';
  end if;
  if p.hoa_don_id is not null then
    if exists (select 1 from public.khoan_thu where chung_tu_id = p.hoa_don_id) then
      raise exception 'Hoá đơn của phát sinh này đã có khoản thu — xoá khoản thu trước';
    end if;
    update public.chung_tu set trang_thai = 'huy', cap_nhat_luc = now() where id = p.hoa_don_id and trang_thai <> 'huy';
  end if;
  delete from public.ban_ghi_phat_sinh where id = p_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_phat_sinh', b.id::text, 'DELETE', jsonb_build_object('id', p_id, 'loai', p.loai_ten, 'co_phi', p.co_phi),
          b.cong_ty_id, b.he_sinh_thai_id);
end $$;

revoke execute on function public.cong_tren_duong(uuid, uuid) from public, anon, authenticated;
revoke execute on function public.ghi_phat_sinh_dao(uuid, jsonb, uuid), public.dong_y_phat_sinh(uuid), public.xoa_phat_sinh(uuid) from public, anon;
grant execute on function public.ghi_phat_sinh_dao(uuid, jsonb, uuid), public.dong_y_phat_sinh(uuid), public.xoa_phat_sinh(uuid) to authenticated;

commit;
