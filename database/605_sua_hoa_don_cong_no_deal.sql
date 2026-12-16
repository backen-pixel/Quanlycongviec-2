-- DOI-AI
-- 605 (T-500, soát bù PR #29: SB29-a1, SB29-a2; .team/kiem-duyet/T-soat-bu-29-tong.md mục 2.1): sua_chung_tu.
--   a1 (công nợ cả deal): sửa hoá đơn chỉ kiểm từng hoá đơn (tổng mới ≥ đã thu của hoá đơn đó). Deal có phát sinh giảm (hoá đơn âm) mà hạ hoá đơn gốc xuống thì
--     tổng hoá đơn còn hiệu lực của DEAL nhỏ hơn tổng đã thu → công nợ deal âm (khách trả dư, chưa có luồng hoàn). Nay: khi hạ tổng hoá đơn, chặn nếu
--     (tổng hoá đơn chưa huỷ của deal) < (tổng khoản thu của các hoá đơn đó, đã trừ dòng đảo) — cùng quy tắc ghi_khoan_thu (461 / 599); giữ kiểm từng hoá đơn.
--     Lấy khoá tư vấn 'khoan_thu:<deal>' như ghi_khoan_thu / dao_khoan_thu để không chạy đua với khoản thu ghi cùng lúc (thứ tự khoá: dòng chứng từ rồi khoá tư vấn, như hai hàm đó).
--   a2 (hoá đơn sinh từ phát sinh): hoá đơn có ban_ghi_phat_sinh.hoa_don_id trỏ tới (phát sinh tăng, giảm, kể cả đã đảo) hoặc có tổng âm không sửa tiền qua sua_chung_tu:
--     chặn khi gửi 'dong' hoặc đổi chiết khấu (sửa tiền lệch phiếu phát sinh, hoá đơn và bút đảo; đổi dòng âm thành dương đảo dấu hoá đơn giảm). Ghi chú / hạn / ngày / điều khoản vẫn sửa.
--     Đổi số tiền: đảo bằng phát sinh giảm (493) hoặc xoá phát sinh rồi ghi lại (510/560).
--   Thân = bản 599 (thân 481 của pkmax-bit + khối cổng 599) + CHỈ CHÈN 3 khối đánh dấu /* 605 */ (đăng ký GOP_THAN, thay mục '599_...:sua_chung_tu'). Không đổi chữ ký / quyền.
--   SIẾT, không NỚI: không ai làm thêm được gì. Lui: 605_sua_hoa_don_cong_no_deal_rollback.sql. Test: database/tests/605_sua_hoa_don_cong_no_deal.test.sql.
begin;

-- sua_chung_tu (thân 599 + 605 chỉ chèn khối, đánh dấu /* 605 */)
create or replace function public.sua_chung_tu(p_id uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; d jsonb := coalesce(p_du_lieu, '{}'); v jsonb; h public.hang_hoa; v_i int := 0; v_thu numeric; v_tong numeric;
  v_truoc jsonb; r public.chung_tu_dong; v_ly text := trim(coalesce(p_du_lieu ->> 'ly_do', '')); v_ha boolean := false; b public.ban_ghi; /* 605 */ v_ps boolean; v_the_thu numeric; v_the_tong numeric; /* 605 */
begin
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if; /* 599 */ perform public.kiem_quyen_chung_tu(c, 'chot'); 
  b := public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if c.loai = 'bao_gia' then raise exception 'Báo giá không sửa trực tiếp — sửa dòng hàng của thẻ rồi tạo báo giá phiên bản mới'; end if;
  if c.trang_thai = 'huy' then raise exception 'Chứng từ đã huỷ — không sửa được'; end if; /* 605 */ if c.loai = 'hoa_don' then v_ps := exists (select 1 from public.ban_ghi_phat_sinh p where p.hoa_don_id = p_id) or c.tong_tien < 0; if v_ps and (d ? 'dong' or (d ? 'chiet_khau' and coalesce(nullif(d ->> 'chiet_khau', '')::numeric, 0) <> c.chiet_khau) or (d ? 'chiet_khau_kieu' and coalesce(nullif(d ->> 'chiet_khau_kieu', ''), 'tien') <> c.chiet_khau_kieu)) then raise exception 'Hoá đơn này sinh từ phát sinh (hoặc là hoá đơn giảm) — không sửa tiền / dòng hàng ở đây. Muốn đổi số tiền: đảo bằng phát sinh giảm, hoặc xoá phát sinh rồi ghi lại ở phiếu phát sinh'; end if; end if; /* 605 */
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
    end if; /* 605 */ if v_tong < c.tong_tien then perform pg_advisory_xact_lock(hashtext('khoan_thu:' || c.ban_ghi_id::text)); select coalesce(sum(x.tong_tien), 0), coalesce(sum((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = x.id)), 0) into v_the_tong, v_the_thu from public.chung_tu x where x.ban_ghi_id = c.ban_ghi_id and x.loai = 'hoa_don' and x.trang_thai <> 'huy'; if v_the_thu > v_the_tong then raise exception 'Sửa hoá đơn làm tổng hoá đơn còn hiệu lực của deal (% đ) nhỏ hơn số đã thu của deal (% đ) — phát sinh giảm đã trừ vào deal. Khách đã trả dư thì phần dư là hoàn tiền, chưa có luồng hoàn ở đây', to_char(v_the_tong, 'FM999G999G999G999'), to_char(v_the_thu, 'FM999G999G999G999'); end if; end if; /* 605 */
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
revoke execute on function public.sua_chung_tu(uuid, jsonb) from public, anon;
grant execute on function public.sua_chung_tu(uuid, jsonb) to authenticated;


insert into public.schema_migrations (ten) values ('605_sua_hoa_don_cong_no_deal');

commit;
