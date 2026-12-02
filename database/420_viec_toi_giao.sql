-- 420: VIỆC TÔI GIAO · VIỆC TÔI GIÁM SÁT (báo cáo PM ERP 1.6) — hai màn cạnh "Việc của tôi" (viec_cua_toi 253).
--   · viec_theo_vai(p_cong_ty, p_vai): việc CHƯA XONG trên thẻ của công ty (trừ thẻ đã xoá, thẻ ở cột huỷ), mình xem được thẻ (co_quyen_ban_ghi 'xem').
--     KHÁC viec_cua_toi: GIỮ việc còn mở trên thẻ đã kết thúc — deal thắng đã đóng vẫn là dự án, PM giao việc trên đó và cần soát lại:
--       'giao'     = việc mình tạo (tao_boi) mà người làm là người khác hoặc chưa có người — việc sinh từ mẫu không có tao_boi nên không vào;
--       'giam_sat' = việc mình là người giám sát (giam_sat_id, 240).
--     Bỏ việc chờ giai đoạn / chờ lượt và việc không thuộc bộ Lead / Deal của giai đoạn thẻ đang đứng (cùng luật viec_cua_toi).
--     Chỉ đọc lại việc mình vốn xem được trên thẻ — KHÔNG mở thêm dữ liệu, không đổi quyền ai.
--   Không đụng viec_cua_toi, 5 hàm chung, nhac_han_crm, sua_ban_ghi. Hoàn tác: 420_viec_toi_giao_rollback.sql.
begin;

create index if not exists ban_ghi_viec_tao_boi_mo_idx on public.ban_ghi_viec (tao_boi) where xong_luc is null;
create index if not exists ban_ghi_viec_giam_sat_mo_idx on public.ban_ghi_viec (giam_sat_id) where xong_luc is null;

create function public.viec_theo_vai(p_cong_ty uuid, p_vai text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi();
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if p_vai is null or p_vai not in ('giao', 'giam_sat') then raise exception 'Vai không hợp lệ'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object(
      'id', x.id, 'tieu_de', x.tieu_de, 'han', x.han, 'han_gio', to_char(x.han_gio, 'HH24:MI'), 'uu_tien', x.uu_tien,
      'ban_ghi_id', x.ban_ghi_id, 'so', x.so, 'the', x.the, 'module_ma', x.module_ma, 'module', x.module, 'buoc', x.buoc,
      'nguoi_lam_id', x.nguoi_lam_id, 'nguoi_lam', x.nguoi_lam, 'bat_dau_luc', x.bat_dau_luc, 'phat_sinh', x.ps_nguon is not null, 'tao_luc', x.tao_luc)
      order by x.han nulls last, x.han_gio nulls last, x.tao_luc), '[]')
    from (
      select v.id, v.tieu_de, v.han, v.han_gio, v.uu_tien, v.tao_luc, v.bat_dau_luc, v.ps_nguon, b.id as ban_ghi_id, b.so, b.tieu_de as the,
             m.ma as module_ma, m.ten as module, mb.ten as buoc, v.nguoi_lam_id, nv.ho_ten as nguoi_lam
      from public.ban_ghi_viec v
      join public.ban_ghi b on b.id = v.ban_ghi_id
      join public.module m on m.id = b.module_id
      left join public.module_buoc mb on mb.id = b.buoc_id
      left join public.nhan_vien nv on nv.id = v.nguoi_lam_id
      where case p_vai when 'giao' then v.tao_boi = v_toi and v.nguoi_lam_id is distinct from v_toi else v.giam_sat_id = v_toi end
        and v.xong_luc is null and not v.cho_giai_doan and not v.cho_luot and b.da_xoa_luc is null and coalesce(mb.loai, '') <> 'huy'
        and b.cong_ty_id = p_cong_ty
        and public.co_quyen_ban_ghi(b.id, 'xem') and public.viec_dung_bo(b.id, v.ma_chuan, v.ps_nguon)
      order by v.han nulls last, v.han_gio nulls last, v.tao_luc
      limit 500) x);
end $$;
revoke execute on function public.viec_theo_vai(uuid, text) from public, anon;
grant execute on function public.viec_theo_vai(uuid, text) to authenticated;

commit;
