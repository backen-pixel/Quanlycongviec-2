-- 265: QUẢN LÝ PHÁT SINH TOÀN DỰ ÁN (docs/19 D1) — phân hệ Dự án nhìn phát sinh của mọi module trong chuỗi deal → Sản xuất → Lắp đặt.
--   ds_phat_sinh(p_cong_ty, p_module default null): p_module có → như 248 (một module của công ty).
--     p_module null → mọi thẻ của công ty (mọi module) + thẻ LIÊN KẾT từ thẻ của công ty (ban_ghi_lien_ket, tối đa 4 cấp như
--     hanh_trinh_ban_ghi) dù thẻ đó ở công ty khác (xưởng, đội lắp). Vẫn chỉ việc trên thẻ người xem có quyền xem (co_quyen_ban_ghi) —
--     KHÔNG mở qua tóm tắt (nguon_duoc_xem) vì việc phát sinh có người, hạn, khối. Mỗi việc trả thêm module_ma / module_ten / cong_ty_id /
--     cong_ty và thẻ gốc trong công ty (goc_id / goc_so / goc_the, chỉ khi thẻ liên kết và người xem xem được thẻ gốc).
--   Chữ ký (uuid, uuid) giữ nguyên — CRM / Sản xuất / Lắp đặt gọi riêng từng module vẫn chạy. Hoàn tác: 265_phat_sinh_du_an_rollback.sql.
begin;

create or replace function public.ds_phat_sinh(p_cong_ty uuid, p_module uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi();
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object(
      'id', x.id, 'tieu_de', x.tieu_de, 'mo_ta', x.mo_ta, 'han', x.han, 'han_gio', to_char(x.han_gio, 'HH24:MI'), 'uu_tien', x.uu_tien,
      'xong', x.xong_luc is not null, 'xong_luc', x.xong_luc, 'bat_dau_luc', x.bat_dau_luc, 'tao_luc', x.tao_luc,
      'tao_boi_id', x.tao_boi, 'tao_boi', (select n.ho_ten from public.nhan_vien n where n.id = x.tao_boi),
      'ps_nguon', x.ps_nguon, 'ps_khoi', x.ps_khoi, 'ps_khoi_loi', x.ps_khoi_loi, 'ps_loai_id', x.ps_loai_id, 'ps_loai', x.loai, 'co_phi', x.co_phi,
      'phong_ban', (select pb.ten from public.phong_ban pb where pb.id = x.phong_ban_id),
      'nguoi_lam_id', x.nguoi_lam_id, 'nguoi_lam', (select n.ho_ten from public.nhan_vien n where n.id = x.nguoi_lam_id),
      'nguoi_cung', (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'ho_ten', n.ho_ten) order by n.ho_ten), '[]')
                     from public.ban_ghi_viec_nguoi vn join public.nhan_vien n on n.id = vn.nhan_vien_id where vn.viec_id = x.id),
      'ban_ghi_id', x.ban_ghi_id, 'so', x.so, 'the', x.the, 'buoc', x.buoc, 'ket_thuc', x.ket_thuc,
      'module_ma', x.module_ma, 'module_ten', x.module_ten, 'cong_ty_id', x.cong_ty_id, 'cong_ty', x.cong_ty,
      'goc_id', x.goc_id, 'goc_so', x.goc_so, 'goc_the', x.goc_the,
      'duoc_sua', x.duoc_sua,
      'duoc_doi', x.duoc_sua or x.nguoi_lam_id = v_toi or exists (select 1 from public.ban_ghi_viec_nguoi vn where vn.viec_id = x.id and vn.nhan_vien_id = v_toi))
      order by x.xong_luc is not null, x.han nulls last, x.han_gio nulls last, x.tao_luc), '[]')
    from (
      with recursive chuoi(id, goc_id, sau) as (
        select b.id, b.id, 0 from public.ban_ghi b
        where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and (p_module is null or b.module_id = p_module)
        union
        select lk.dich_id, c.goc_id, c.sau + 1 from chuoi c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
        where p_module is null and c.sau < 4
      ), the as (select distinct on (id) id, goc_id from chuoi order by id, sau)
      select v.*, b.so, b.tieu_de as the, mb.ten as buoc, b.ket_thuc_luc is not null as ket_thuc, l.ten as loai, l.co_phi,
             m.ma as module_ma, m.ten as module_ten, b.cong_ty_id, c.ten as cong_ty,
             g.id as goc_id, g.so as goc_so, g.tieu_de as goc_the,
             public.co_quyen_ban_ghi(b.id, 'sua') as duoc_sua
      from public.ban_ghi_viec v
      join the t on t.id = v.ban_ghi_id
      join public.ban_ghi b on b.id = v.ban_ghi_id
      join public.module m on m.id = b.module_id
      join public.cong_ty c on c.id = b.cong_ty_id
      left join public.module_buoc mb on mb.id = b.buoc_id
      left join public.module_phat_sinh_loai l on l.id = v.ps_loai_id
      -- thẻ gốc chỉ lộ khi là thẻ khác và người xem xem được nó
      left join public.ban_ghi g on g.id = t.goc_id and g.id <> b.id and public.co_quyen_ban_ghi(g.id, 'xem')
      where v.ps_nguon is not null and b.da_xoa_luc is null
        and public.co_quyen_ban_ghi(b.id, 'xem')
      order by v.xong_luc is not null, v.han nulls last, v.han_gio nulls last, v.tao_luc
      limit 1000) x);
end $$;

revoke execute on function public.ds_phat_sinh(uuid, uuid) from public, anon;
grant execute on function public.ds_phat_sinh(uuid, uuid) to authenticated;

commit;
