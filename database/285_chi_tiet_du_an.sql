-- 285: CHI TIẾT DỰ ÁN (docs/22 P2) — một hàm ĐỌC gom cả chuỗi deal → Sản xuất → Lắp đặt cho trang /du-an/:deal.
--   chi_tiet_du_an(p_deal): p_deal là thẻ CRM gốc. Chuỗi thẻ đi theo đúng quy tắc Hành trình / ds_du_an (266): cạnh nguon_duoc_xem = 'tom_tat'
--     hoặc mình xem được thẻ đích, tối đa 4 cấp. KHÔNG cấp thêm quyền xem:
--     · gọi được khi xem được deal HOẶC xem được ít nhất một thẻ trong chuỗi (quản đốc xưởng mở từ thẻ của mình — như hanh_trinh_ban_ghi 262
--       đã cho thẻ SX / LĐ thấy tóm tắt deal gốc); còn lại báo lỗi quyền, cùng một câu với "không có deal" (không lộ deal có tồn tại).
--     · deal: tom_tat_the; khách, giờ lắp, số ngày lắp, quyền lập kế hoạch chỉ khi xem được deal.
--     · the[]: tom_tat_the của từng thẻ (mo_duoc = false → giao diện chỉ hiện tóm tắt); buoc_ds (các cột của pipeline) chỉ khi xem được thẻ.
--     · viec[], tep[], phat_sinh[], thanh_vien[], lich_su[] (200 dòng mới nhất): CHỈ lấy từ thẻ mà co_quyen_ban_ghi(thẻ, 'xem') đúng.
--   Không có tiền (phát sinh có phí chỉ trả cờ co_phi, không trả số tiền). Không đổi quyền, không sửa hàm nào.
--   Hoàn tác: 285_chi_tiet_du_an_rollback.sql.
begin;

create function public.chi_tiet_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare d public.ban_ghi; v_xem boolean := false; v_the uuid[]; v_duoc uuid[];
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  select b.* into d from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm' where b.id = p_deal and b.da_xoa_luc is null;
  if d.id is not null then
    v_xem := public.co_quyen_ban_ghi(p_deal, 'xem');
    with recursive c(id, sau, duong, tao_luc) as (
      select lk.dich_id, 1, array[p_deal, lk.dich_id], lk.tao_luc from public.ban_ghi_lien_ket lk
      where lk.nguon_id = p_deal and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
      union all
      select lk.dich_id, c.sau + 1, c.duong || lk.dich_id, lk.tao_luc from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
      where c.sau < 4 and lk.dich_id <> all (c.duong) and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem')))
    select array_agg(x.id order by x.sau, x.tao_luc) into v_the
    from (select distinct on (c.id) c.id, c.sau, c.tao_luc from c join public.ban_ghi b on b.id = c.id and b.da_xoa_luc is null order by c.id, c.sau) x;
  end if;
  v_the := coalesce(v_the, '{}');
  -- thẻ mình xem ĐỦ (không phải tóm tắt): mọi phần chi tiết bên dưới chỉ lấy từ các thẻ này
  select coalesce(array_agg(i), '{}') into v_duoc from unnest(v_the) i where public.co_quyen_ban_ghi(i, 'xem');
  if v_xem then v_duoc := p_deal || v_duoc; end if;
  if cardinality(v_duoc) = 0 then raise exception 'Không có quyền xem dự án này' using errcode = '42501'; end if;

  return (
    with the as (
      select u.id, u.tt, u.id = any (v_duoc) as xem, b.module_id, b.buoc_id, b.phu_trach_id, cur.pipeline_id, cur.nhom, cur.ma_chuan
      from unnest(p_deal || v_the) with ordinality u(id, tt)
      join public.ban_ghi b on b.id = u.id left join public.module_buoc cur on cur.id = b.buoc_id
    ), tt as (   -- tóm tắt + (thẻ xem được) các cột của pipeline thẻ đang đi, cùng nhóm, trừ huỷ — cho thanh bước
      select t.id, t.tt, public.tom_tat_the(t.id) || jsonb_build_object('buoc_ds', case when t.xem then
          (select coalesce(jsonb_agg(jsonb_build_object('ten', g.ten, 'loai', g.loai, 'dang', g.id = t.buoc_id) order by g.thu_tu), '[]')
           from public.module_buoc g where g.pipeline_id = t.pipeline_id and g.nhom is not distinct from t.nhom
             and (g.id = t.buoc_id or (g.dang_hoat_dong and g.loai <> 'huy'))) end) as j
      from the t)
    select jsonb_build_object(
      'deal', (select tt.j from tt where tt.tt = 1) || jsonb_build_object('xem', v_xem) || case when v_xem then jsonb_build_object(
          'khach', (select dt.ten from public.doi_tac dt where dt.id = d.doi_tac_id),
          'gio_lap', to_char(d.gio_lap, 'HH24:MI'), 'so_ngay_lap', d.so_ngay_lap,
          'ke_hoach', public.co_quyen_ban_ghi(p_deal, 'ban_giao')) else '{}'::jsonb end,
      'the', (select coalesce(jsonb_agg(tt.j order by tt.tt), '[]') from tt where tt.tt > 1),
      'viec', (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'ban_ghi_id', v.ban_ghi_id, 'tieu_de', v.tieu_de, 'nguoi_lam', nv.ho_ten,
            'han', v.han, 'han_gio', to_char(v.han_gio, 'HH24:MI'), 'xong', v.xong_luc is not null, 'xong_luc', v.xong_luc, 'uu_tien', v.uu_tien,
            'chan_chuyen', v.chan_chuyen,
            -- đang chặn chuyển cột: cùng điều kiện với viec_chan (240) ở cột thẻ đang đứng
            'dang_chan', coalesce(v.chan_chuyen and v.xong_luc is null and coalesce(v.ma_chuan, t.ma_chuan) = t.ma_chuan, false),
            'phat_sinh', v.ps_nguon is not null) order by t.tt, v.xong_luc is not null, v.han nulls last, v.tao_luc), '[]')
          from the t join public.ban_ghi_viec v on v.ban_ghi_id = t.id left join public.nhan_vien nv on nv.id = v.nguoi_lam_id
          where t.xem and public.viec_dung_bo(v.ban_ghi_id, v.ma_chuan, v.ps_nguon)),
      'tep', (select coalesce(jsonb_agg(x.j order by x.tao_luc desc), '[]') from (
          select f.tao_luc, jsonb_build_object('id', f.id, 'ban_ghi_id', f.ban_ghi_id, 'duong', f.duong, 'ten', f.ten, 'loai', f.loai, 'co', f.co,
                   'nhom', f.nhom, 'nguoi_tao', nv.ho_ten, 'tao_luc', f.tao_luc) j
          from the t join public.ban_ghi_tep f on f.ban_ghi_id = t.id left join public.nhan_vien nv on nv.id = f.tao_boi
          where t.xem order by f.tao_luc desc limit 500) x),
      -- phát sinh: việc phát sinh (245) + sổ phát sinh của thẻ (130); số tiền KHÔNG trả, chỉ cờ co_phi
      'phat_sinh', (select coalesce(jsonb_agg(x.j order by x.xong, x.han nulls last, x.tao_luc), '[]') from (
          select v.xong_luc is not null as xong, v.han, v.tao_luc, jsonb_build_object('kieu', 'viec', 'id', v.id, 'ban_ghi_id', v.ban_ghi_id,
                   'tieu_de', v.tieu_de, 'loai', l.ten, 'co_phi', coalesce(l.co_phi, false), 'nguon', v.ps_nguon, 'khoi', v.ps_khoi,
                   'nguoi', nv.ho_ten, 'han', v.han, 'xong', v.xong_luc is not null) j
          from the t join public.ban_ghi_viec v on v.ban_ghi_id = t.id and v.ps_nguon is not null
          left join public.module_phat_sinh_loai l on l.id = v.ps_loai_id left join public.nhan_vien nv on nv.id = v.nguoi_lam_id
          where t.xem
          union all
          select true, p.ngay, p.tao_luc, jsonb_build_object('kieu', 'so', 'id', p.id, 'ban_ghi_id', p.ban_ghi_id,
                   'tieu_de', p.loai_ten, 'loai', p.loai_ten, 'co_phi', p.co_phi, 'ghi_chu', p.ghi_chu, 'nguoi', nv.ho_ten, 'han', p.ngay)
          from the t join public.ban_ghi_phat_sinh p on p.ban_ghi_id = t.id left join public.nhan_vien nv on nv.id = p.nguoi_tao
          where t.xem) x),
      'thanh_vien', (select coalesce(jsonb_agg(x.j order by x.tt, x.vt, x.ho_ten), '[]') from (
          select t.tt, 0 as vt, nv.ho_ten, jsonb_build_object('ban_ghi_id', t.id, 'id', nv.id, 'ho_ten', nv.ho_ten, 'vai', 'phu_trach') j
          from the t join public.nhan_vien nv on nv.id = t.phu_trach_id where t.xem
          union all
          select t.tt, 1, nv.ho_ten, jsonb_build_object('ban_ghi_id', t.id, 'id', nv.id, 'ho_ten', nv.ho_ten, 'vai', n.vai)
          from the t join public.ban_ghi_nguoi n on n.ban_ghi_id = t.id join public.nhan_vien nv on nv.id = n.nhan_vien_id where t.xem) x),
      -- nhật ký: như phần lịch sử của chi_tiet_ban_ghi (không gồm bình luận, không gồm dòng giá trị tiền), mới nhất trước
      'lich_su', (select coalesce(jsonb_agg(x.j order by x.luc desc), '[]') from (
          select k.luc, jsonb_build_object('ban_ghi_id', k.ban_ghi_id, 'loai', case
                     when k.hanh_dong = 'INSERT' and k.bang = 'ban_ghi' then 'tao'
                     when k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id') then 'buoc'
                     when k.bang = 'ban_ghi_nguoi' then 'nguoi' else 'sua' end,
                   'luc', k.luc, 'nguoi', nv.ho_ten, 'ly_do', k.ly_do,
                   'tu_buoc', (select ten from public.module_buoc where id = (k.truoc ->> 'buoc_id')::uuid),
                   'den_buoc', (select ten from public.module_buoc where id = (k.sau ->> 'buoc_id')::uuid),
                   'han_cu', case when (k.truoc ->> 'han_chot') is distinct from (k.sau ->> 'han_chot') then k.truoc -> 'han_chot' end,
                   'han_moi', case when (k.truoc ->> 'han_chot') is distinct from (k.sau ->> 'han_chot') then k.sau -> 'han_chot' end,
                   'phu_trach_moi', case when k.bang = 'ban_ghi' and (k.truoc ->> 'phu_trach_id') is distinct from (k.sau ->> 'phu_trach_id')
                     then (select ho_ten from public.nhan_vien where id = (k.sau ->> 'phu_trach_id')::uuid) end) j
          from public.nhat_ky k left join public.nhan_vien nv on nv.auth_user_id = k.nguoi
          where k.ban_ghi_id = any (v_duoc::text[]) and k.bang in ('ban_ghi', 'ban_ghi_nguoi') and k.hanh_dong <> 'XEM'
            and not (k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE'
                     and (k.sau - 'luong_phien_ban_id' - 'luong_nut' - 'cap_nhat_luc') = (k.truoc - 'luong_phien_ban_id' - 'luong_nut' - 'cap_nhat_luc'))
          order by k.luc desc limit 200) x)));
end $$;

revoke execute on function public.chi_tiet_du_an(uuid) from public, anon;
grant execute on function public.chi_tiet_du_an(uuid) to authenticated;

commit;
