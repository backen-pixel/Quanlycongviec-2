-- 629: CHUÔNG DỰ ÁN RẺ HƠN. Chuông dự án (440) hỏi lại thong_bao_du_an lúc mở màn, mỗi 2 phút và sau mỗi tin realtime, chỉ để hiện MỘT con số.
--   Đo trên dev 17/12/2026 (chỉ đọc; quản trị HST: 300 tin trên 230 thẻ, 216 nhóm): 230–245 ms và 138 kB mỗi lần; nhân viên: 97–105 ms, 141 kB.
--   98% thời gian là nhom_thong_bao gọi một lần cho MỖI thẻ: hàm SQL security definer lồng nhau bị dựng lại kế hoạch ở mỗi lần gọi (~1 ms / thẻ).
--   · thong_bao_du_an: GIỮ chữ ký, quyền gọi và kết quả của 440. Chỉ đổi cách tính nhóm: tìm deal gốc cho từng thẻ (the_deal_goc), rồi kiểm
--     "deal còn đó + mình xem được" MỘT lần cho mỗi deal khác nhau (trước: mỗi thẻ một lần). Có p_deal thì chỉ kiểm đúng deal đó.
--     Cùng phép thử như nhom_thong_bao: deal = deal gốc nếu chưa xoá và co_quyen_ban_ghi(deal, 'xem'); không thì nhóm "Khác".
--   · thong_bao_du_an_dem (mới): { chua_doc, gap } trên CÙNG 300 tin mới nhất → con số ở nút chuông khớp danh sách. Không p_deal: chỉ đếm,
--     không tính nhóm (mọi tin chưa đọc đều thuộc một nhóm nào đó). Có p_deal: deal mình không xem được / đã xoá → 0.
--   Không đổi quyền ai, không mở thêm dữ liệu: cả hai chỉ đọc tin của CHÍNH người gọi (toi()); hàm đếm trả hai con số, không có nội dung tin.
--   nhom_thong_bao và danh_dau_thong_bao_du_an giữ nguyên. Hoàn tác: 629_chuong_du_an_dem_rollback.sql.
begin;

create or replace function public.thong_bao_du_an(p_deal uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi();
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (
    -- shortcut: chỉ xét 300 tin mới nhất của mình (cùng chỉ mục thong_bao_nguoi_idx); cần xa hơn thì thêm phân trang
    with t as (select * from public.thong_bao where nhan_vien_id = v_toi order by tao_luc desc limit 300),
    x as materialized (select y.ban_ghi_id, public.the_deal_goc(y.ban_ghi_id) as goc, (select md.ma from public.ban_ghi b join public.module md on md.id = b.module_id
            where b.id = y.ban_ghi_id) as module_ma
          from (select distinct ban_ghi_id from t where ban_ghi_id is not null) y),
    -- offset 0: nối xong mới kiểm quyền, không để bộ lập kế hoạch đẩy co_quyen_ban_ghi xuống quét cả bảng ban_ghi
    d as materialized (select z.id from (select b.id from (select distinct goc from x where goc is not null and (p_deal is null or goc = p_deal)) k
                                         join public.ban_ghi b on b.id = k.goc where b.da_xoa_luc is null offset 0) z
          where public.co_quyen_ban_ghi(z.id, 'xem')),
    m as (select x.ban_ghi_id, d.id as deal, x.module_ma from x left join d on d.id = x.goc),
    g as (select m.deal, m.module_ma, t.* from t left join m using (ban_ghi_id) where p_deal is null or m.deal = p_deal),
    n as (select g.deal, count(*) filter (where g.da_doc_luc is null) as chua_doc, count(*) filter (where g.da_doc_luc is null and g.gap) as so_gap,
            max(g.tao_luc) as moi,
            jsonb_agg(jsonb_build_object('id', g.id, 'noi_dung', g.noi_dung, 'ban_ghi_id', g.ban_ghi_id, 'module_ma', g.module_ma, 'gap', g.gap,
              'da_doc_luc', g.da_doc_luc, 'tao_luc', g.tao_luc) order by g.tao_luc desc) as tin
          from g group by g.deal)
    select coalesce(jsonb_agg(jsonb_build_object('deal_id', n.deal,
        'ten', coalesce((select public.nhan_ban_ghi(b) from public.ban_ghi b where b.id = n.deal), 'Khác'),
        'chua_doc', n.chua_doc, 'gap', n.so_gap, 'tin', n.tin)
      order by n.deal is null, n.so_gap > 0 desc, n.chua_doc > 0 desc, n.moi desc), '[]'::jsonb)
    from n);
end $$;

create function public.thong_bao_du_an_dem(p_deal uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v jsonb;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if p_deal is not null and not coalesce((select b.da_xoa_luc is null and public.co_quyen_ban_ghi(b.id, 'xem') from public.ban_ghi b where b.id = p_deal), false) then
    return jsonb_build_object('chua_doc', 0, 'gap', 0);   -- deal không còn / mình không xem được: danh sách cũng không có nhóm này
  end if;
  select jsonb_build_object('chua_doc', count(*), 'gap', count(*) filter (where t.gap)) into v
  from (select ban_ghi_id, da_doc_luc, gap from public.thong_bao where nhan_vien_id = v_toi order by tao_luc desc limit 300) t
  where t.da_doc_luc is null and (p_deal is null or public.the_deal_goc(t.ban_ghi_id) = p_deal);
  return v;
end $$;

revoke execute on function public.thong_bao_du_an_dem(uuid) from public, anon;
grant execute on function public.thong_bao_du_an_dem(uuid) to authenticated;

commit;
