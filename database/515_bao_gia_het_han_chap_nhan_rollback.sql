-- Hoàn tác 515: bỏ trigger chặn "Chấp nhận" báo giá hết hạn; trả thân 489 của chuyen_chung_tu (bỏ dòng đặt cờ app.bg_het_han).
begin;

drop trigger chan_chap_nhan_het_han on public.chung_tu;
drop function public.chan_chap_nhan_het_han();

create or replace function public.chuyen_chung_tu(p_id uuid, p_han date default null, p_ghi_chu text default null, p_dieu_khoan text default null,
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

delete from public.schema_migrations where ten = '515_bao_gia_het_han_chap_nhan';

commit;
