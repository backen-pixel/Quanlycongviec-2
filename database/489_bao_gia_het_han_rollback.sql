-- Hoàn tác 489: trả thân 191 của tao_bao_gia và chuyen_chung_tu (bỏ p_ly_do). Nhật ký / dòng thời gian đã ghi giữ nguyên.
begin;

drop function public.chuyen_chung_tu(uuid, date, text, text, text);

-- Báo giá mới từ dòng hàng hiện tại của thẻ (thẻ đã có báo giá → cùng số, phiên bản kế tiếp).
create or replace function public.tao_bao_gia(p_ban_ghi uuid, p_han date default null, p_ghi_chu text default null, p_dieu_khoan text default null,
                                   p_chiet_khau numeric default 0, p_chiet_khau_kieu text default 'tien') returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  b := public.kiem_quyen_tien(p_ban_ghi, 'sua');
  return public.tao_chung_tu(b, 'bao_gia', null, jsonb_build_object('han', p_han, 'ghi_chu', p_ghi_chu, 'dieu_khoan', p_dieu_khoan,
    'chiet_khau', p_chiet_khau, 'chiet_khau_kieu', p_chiet_khau_kieu));
end $$;

-- Báo giá → đơn hàng (báo giá thành "chấp nhận"); đơn → hoá đơn. Ghi chú / điều khoản bỏ trống thì chép từ gốc; chiết khấu tổng luôn chép từ gốc.
create function public.chuyen_chung_tu(p_id uuid, p_han date default null, p_ghi_chu text default null, p_dieu_khoan text default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; b public.ban_ghi; v_loai text;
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
  if c.loai = 'bao_gia' then
    update public.chung_tu set trang_thai = 'chap_nhan', cap_nhat_luc = now() where id = p_id;
  end if;
  return public.tao_chung_tu(b, v_loai, p_id, jsonb_build_object('han', p_han, 'ghi_chu', coalesce(nullif(trim(p_ghi_chu), ''), c.ghi_chu),
    'dieu_khoan', coalesce(nullif(trim(p_dieu_khoan), ''), c.dieu_khoan), 'chiet_khau', c.chiet_khau, 'chiet_khau_kieu', c.chiet_khau_kieu));
end $$;

revoke execute on function public.chuyen_chung_tu(uuid, date, text, text) from public, anon;
grant execute on function public.chuyen_chung_tu(uuid, date, text, text) to authenticated;

delete from public.schema_migrations where ten = '489_bao_gia_het_han';

commit;
