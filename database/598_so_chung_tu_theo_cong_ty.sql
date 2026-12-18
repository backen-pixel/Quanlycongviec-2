-- DOI-AI
-- 598 (T-454 hậu kiểm PR #29, biên bản .team/kiem-duyet/T-454-hau-kiem-pr29-15-12.md mục A.2): số báo giá theo công ty.
--   Lỗi: tao_chung_tu (258:103-104) tìm số / phiên bản báo giá theo THẺ mà không lọc công ty — thẻ đổi A → B, báo giá đầu tiên B lập ra "BG-00047 v2"
--   (mượn số của A), có lúc vướng khoá unique (cong_ty_id, loai, so, phien_ban). Cùng gốc: chuyen_chung_tu (515:53) lập được đơn của B từ báo giá
--   của A (chép cả giá vốn dòng của A).
--   Sửa (gộp thân 258 — bản pkmax-bit mới nhất; chỉ CHÈN, đăng ký GOP_THAN trong backend/tests/luatChuHamPkmax.test.js):
--   (1) tìm số báo giá thêm "and cong_ty_id = b.cong_ty_id"; (2) chứng từ gốc phải cùng thẻ và cùng công ty đang giữ thẻ, không thì 42501.
--   Không đổi chữ ký. Hàm nội bộ: revoke khỏi public, anon, authenticated (như 191:314). Lui: 598_so_chung_tu_theo_cong_ty_rollback.sql.
--   Test: database/tests/598_so_chung_tu_theo_cong_ty.test.sql (đỏ trước 598: "B lập báo giá d1 theo dãy B, được b598:47.2").
begin;

-- tao_chung_tu (thân 258 của pkmax-bit + 598 chỉ chèn khối, đánh dấu /* 598 */ hoặc "-- 598"): số / phiên bản báo giá chỉ nối theo báo giá của công ty đang giữ thẻ; chứng từ gốc phải cùng thẻ và cùng công ty
CREATE OR REPLACE FUNCTION public.tao_chung_tu(b ban_ghi, p_loai text, p_goc uuid, p_tt jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_id uuid; v_so int; v_pb int := 1; v_kieu text; v_ck numeric;
begin
  v_kieu := coalesce(nullif(p_tt ->> 'chiet_khau_kieu', ''), 'tien');
  v_ck := coalesce((p_tt ->> 'chiet_khau')::numeric, 0);
  if v_kieu not in ('tien', 'phan_tram') or v_ck < 0 or (v_kieu = 'phan_tram' and v_ck > 100) or (v_kieu = 'tien' and v_ck <> round(v_ck)) then
    raise exception 'Chiết khấu tổng không hợp lệ (số tiền ≥ 0 hoặc 0–100%%)';
  end if;
  if length(p_tt ->> 'ghi_chu') > 2000 or length(p_tt ->> 'dieu_khoan') > 2000 then raise exception 'Ghi chú / điều khoản tối đa 2000 ký tự'; end if;
  -- 598: chứng từ gốc phải cùng thẻ và cùng công ty đang giữ thẻ (thẻ đổi công ty: chứng từ cũ ở lại công ty cũ, không làm gốc cho công ty mới)
  if p_goc is not null and not exists (select 1 from public.chung_tu where id = p_goc and ban_ghi_id = b.id and cong_ty_id = b.cong_ty_id) then
    raise exception 'Chứng từ gốc thuộc công ty khác — công ty đang giữ thẻ lập chứng từ mới của mình' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtext('chung_tu:' || b.cong_ty_id::text || p_loai));
  if p_loai = 'bao_gia' then
    select so, max(phien_ban) + 1 into v_so, v_pb from public.chung_tu
      where ban_ghi_id = b.id /* 598 */ and cong_ty_id = b.cong_ty_id  and loai = 'bao_gia' group by so order by so limit 1;
  end if;
  if v_so is null then
    v_so := coalesce((select max(so) from public.chung_tu where cong_ty_id = b.cong_ty_id and loai = p_loai), 0) + 1;
    v_pb := 1;
  end if;
  insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, phien_ban, goc_id, trang_thai, han, ghi_chu, nguoi_tao,
                               dieu_khoan, chiet_khau_kieu, chiet_khau)
  values (b.he_sinh_thai_id, b.cong_ty_id, b.id, p_loai, v_so, v_pb, p_goc,
          case p_loai when 'bao_gia' then 'nhap' when 'don_hang' then 'moi' else 'chua_thu' end,
          (p_tt ->> 'han')::date, nullif(trim(p_tt ->> 'ghi_chu'), ''), public.toi(), nullif(trim(p_tt ->> 'dieu_khoan'), ''), v_kieu, v_ck)
  returning id into v_id;
  if p_goc is null then
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von)
    select v_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von from public.ban_ghi_dong where ban_ghi_id = b.id;
  else
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von)
    select v_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, thanh_tien_khoa, gia_von from public.chung_tu_dong where chung_tu_id = p_goc;
  end if;
  if not found then raise exception 'Thẻ chưa có dòng hàng — thêm dòng hàng trước khi lập báo giá'; end if;
  perform public.tinh_tong_chung_tu(v_id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', v_id::text, 'INSERT', jsonb_build_object('loai', p_loai, 'ma', public.ma_chung_tu(p_loai, v_so, v_pb), 'the', b.id),
          b.cong_ty_id, b.he_sinh_thai_id);
  return v_id;
end $function$;
revoke execute on function public.tao_chung_tu(public.ban_ghi, text, uuid, jsonb) from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('598_so_chung_tu_theo_cong_ty');

commit;
