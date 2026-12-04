-- 489: BÁO GIÁ HẾT HẠN (bai-hoc-2.md 5.1 #4, ca 11, 12, 30; lỗ M1, M10 — phần siết, không đụng giá).
--   · tao_bao_gia (thân 191): không lập báo giá có "Hiệu lực đến" trước hôm nay (ca 30 lập được hạn 25/11 khi đã 03/12).
--   · chuyen_chung_tu (thân 191) thêm p_ly_do: báo giá đã hết hạn (bao_gia_het_han 191) muốn chuyển thành đơn thì bắt lý do (≥ 10 ký tự);
--     lý do ghi nhật ký (sau.ly_do) và một dòng dòng thời gian của thẻ (không số tiền). Người DUYỆT giữ giá: TRÌNH anh Hùng — chưa làm.
--   · Cảnh báo "deal đã có bản chấp nhận khác" làm ở giao diện (hộp Lập đơn), không chặn: ca 11 cho thấy có lúc phải chốt bản mới.
--   Không nới quyền (vẫn kiem_quyen_tien như 191). Hoàn tác: 489_bao_gia_het_han_rollback.sql.
begin;

create or replace function public.tao_bao_gia(p_ban_ghi uuid, p_han date default null, p_ghi_chu text default null, p_dieu_khoan text default null,
                                   p_chiet_khau numeric default 0, p_chiet_khau_kieu text default 'tien') returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  b := public.kiem_quyen_tien(p_ban_ghi, 'sua');
  if p_han < (now() at time zone 'Asia/Ho_Chi_Minh')::date then   -- 489
    raise exception 'Hiệu lực báo giá % đã qua — chọn từ hôm nay', to_char(p_han, 'DD/MM/YYYY');
  end if;
  return public.tao_chung_tu(b, 'bao_gia', null, jsonb_build_object('han', p_han, 'ghi_chu', p_ghi_chu, 'dieu_khoan', p_dieu_khoan,
    'chiet_khau', p_chiet_khau, 'chiet_khau_kieu', p_chiet_khau_kieu));
end $$;

drop function public.chuyen_chung_tu(uuid, date, text, text);
create function public.chuyen_chung_tu(p_id uuid, p_han date default null, p_ghi_chu text default null, p_dieu_khoan text default null,
                                       p_ly_do text default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; b public.ban_ghi; v_loai text; v_ly text := trim(coalesce(p_ly_do, '')); v_id uuid;
begin
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if;
  b := public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if c.loai = 'hoa_don' then raise exception 'Hoá đơn là chứng từ cuối'; end if;
  if c.trang_thai in ('tu_choi', 'huy') then raise exception 'Chứng từ đã từ chối / huỷ, không chuyển tiếp được'; end if;
  v_loai := case c.loai when 'bao_gia' then 'don_hang' else 'hoa_don' end;
  if exists (select 1 from public.chung_tu where goc_id = p_id and trang_thai <> 'huy') then
    raise exception 'Chứng từ này đã có % — huỷ cái đó trước nếu muốn lập lại', case v_loai when 'don_hang' then 'đơn hàng' else 'hoá đơn' end;
  end if;
  -- 489: báo giá hết hạn → bắt lý do
  if public.bao_gia_het_han(c.loai, c.trang_thai, c.han) then
    if length(v_ly) < 10 then
      raise exception 'Báo giá % hết hạn từ % — ghi lý do chuyển thành đơn (ít nhất 10 ký tự)',
        public.ma_chung_tu(c.loai, c.so, c.phien_ban), to_char(c.han, 'DD/MM/YYYY');
    end if;
    if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  else
    v_ly := '';
  end if;
  if c.loai = 'bao_gia' then
    update public.chung_tu set trang_thai = 'chap_nhan', cap_nhat_luc = now() where id = p_id;
  end if;
  v_id := public.tao_chung_tu(b, v_loai, p_id, jsonb_build_object('han', p_han, 'ghi_chu', coalesce(nullif(trim(p_ghi_chu), ''), c.ghi_chu),
    'dieu_khoan', coalesce(nullif(trim(p_dieu_khoan), ''), c.dieu_khoan), 'chiet_khau', c.chiet_khau, 'chiet_khau_kieu', c.chiet_khau_kieu));
  if v_ly <> '' then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'chung_tu', p_id::text, 'UPDATE', jsonb_build_object('ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'het_han', c.han,
            'chuyen_sang', v_id, 'ly_do', v_ly), b.cong_ty_id, b.he_sinh_thai_id);
    insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung)
    values (b.id, public.toi(), left('Chuyển báo giá ' || public.ma_chung_tu(c.loai, c.so, c.phien_ban) || ' đã hết hạn (' || to_char(c.han, 'DD/MM/YYYY')
            || ') thành đơn hàng. Lý do: ' || v_ly, 5000));
  end if;
  return v_id;
end $$;

revoke execute on function public.chuyen_chung_tu(uuid, date, text, text, text) from public, anon;
grant execute on function public.chuyen_chung_tu(uuid, date, text, text, text) to authenticated;

insert into public.schema_migrations (ten) values ('489_bao_gia_het_han');

commit;
