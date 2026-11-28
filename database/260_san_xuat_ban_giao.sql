-- 260: ERP ĐỢT 1 — SẢN XUẤT CHẠY TỪ DEAL CHỐT (docs/18 §4 Đợt 1: 1.1 bàn giao, 1.2 tiếp nhận, 1.3 cờ cột, 1.4 hạn theo ngày lắp, 1.5 tiến độ).
--   · module_buoc.tao_san_xuat (cờ ở giai đoạn Deal): deal vào cột này phải có thẻ Sản xuất — chuyen_buoc chặn, giao diện mở hộp bàn giao.
--   · module_buoc.so_ngay_truoc_lap: hạn thẻ ở giai đoạn = ngày lắp − số ngày (chuyen_buoc; dat_han_buoc lưu). sao_chep / tao_pipeline chép hai cờ.
--   · ban_ghi.ngay_lap (deal giữ, thẻ Sản xuất nhận theo — dat_ngay_lap), tiep_nhan_luc / tiep_nhan_boi (tiep_nhan_the).
--   · tao_the_san_xuat(deal, công ty xưởng, { ngay_lap, truong, buoc_id }): xưởng là công ty khác trong HST được (Hucabi, Metalla…);
--     chụp hạng mục KHÔNG giá; người mặc định cột bắt đầu. ds_cong_ty_xuong: dữ liệu cho hộp bàn giao. ds_hang_muc: hạng mục đọc bằng "xem".
--   · ds_ban_ghi: ngay_lap, tiep_nhan_luc, viec [xong, tổng] + tu_crm cho thẻ Sản xuất; thẻ Sản xuất không trả SĐT khách. chi_tiet: tiep_nhan_ten.
--   · tra_san_xuat: đọc cho công cụ AI / MCP (the_san_xuat, xuong_tre_han).
--   Hoàn tác: 260_san_xuat_ban_giao_rollback.sql.
begin;

alter table public.module_buoc
  add column tao_san_xuat boolean not null default false,
  add column so_ngay_truoc_lap int constraint module_buoc_so_ngay_truoc_lap_check check (so_ngay_truoc_lap between 0 and 365);
alter table public.ban_ghi
  add column ngay_lap date,
  add column tiep_nhan_luc timestamptz,
  add column tiep_nhan_boi uuid references public.nhan_vien(id);

CREATE OR REPLACE FUNCTION public.luu_buoc_pipeline(p_pipeline uuid, p_buoc jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_b jsonb; v_i int := 0; v_ds jsonb := '[]'; v_nhom text; v_cs text; v_truoc text; v_hang int := 0; v_h int; v_ma text; v_dung text[];
        pl public.module_pipeline;
begin
  select * into pl from public.module_pipeline where id = p_pipeline;
  if not found then raise exception 'Không có pipeline này'; end if;
  if jsonb_typeof(p_buoc) <> 'array' or jsonb_array_length(p_buoc) = 0 then raise exception 'Module cần ít nhất một giai đoạn'; end if;
  if jsonb_array_length(p_buoc) > 30 then raise exception 'Tối đa 30 giai đoạn'; end if;
  if (select count(*) from jsonb_array_elements(p_buoc) b where b ->> 'loai' = 'bat_dau') <> 1 then
    raise exception 'Cần đúng một giai đoạn bắt đầu';
  end if;
  if exists (select 1 from jsonb_array_elements(p_buoc) b where nullif(b ->> 'ma_chuan', '') !~ '^[a-z0-9_]{1,40}$') then
    raise exception 'Mã chuẩn chỉ gồm chữ thường a–z, số và _ (tối đa 40 ký tự)';
  end if;
  -- 241: cờ giai đoạn
  if exists (select 1 from jsonb_array_elements(p_buoc) b where nullif(b ->> 'doanh_thu', '') not in ('du_kien', 'da_ky', 'hoan_thanh')) then
    raise exception 'Loại doanh thu không hợp lệ';
  end if;
  if exists (select 1 from jsonb_array_elements(p_buoc) b cross join unnest(array['bat_han', 'tao_lich_hen', 'cho_tra_ve', 'tao_san_xuat']) k
             where b ? k and jsonb_typeof(b -> k) not in ('boolean', 'null')) then
    raise exception 'Cờ giai đoạn không hợp lệ';
  end if;
  -- 259: màu giai đoạn (để trống = theo loại giai đoạn)
  if exists (select 1 from jsonb_array_elements(p_buoc) b where nullif(b ->> 'mau', '') not in ('xam', 'lam', 'cham', 'tim', 'hong', 'do', 'cam', 'vang', 'xanh', 'luc')) then
    raise exception 'Màu giai đoạn không hợp lệ';
  end if;
  v_dung := array(select b ->> 'ma_chuan' from jsonb_array_elements(p_buoc) b where nullif(b ->> 'ma_chuan', '') is not null)
         || array(select ma_chuan from public.module_buoc where pipeline_id = p_pipeline and dang_hoat_dong);
  -- điền nhom / chuyen_sang / ma_chuan còn thiếu (thiếu khoá = giữ giá trị đang lưu)
  for v_b in select * from jsonb_array_elements(p_buoc) loop
    v_i := v_i + 1;
    v_nhom := case when v_b ? 'nhom' then nullif(v_b ->> 'nhom', '')
                   else coalesce((select nhom from public.module_buoc where id::text = v_b ->> 'id' and pipeline_id = p_pipeline), v_truoc) end;
    v_cs := case when v_b ? 'chuyen_sang' then nullif(v_b ->> 'chuyen_sang', '')
                 else (select chuyen_sang from public.module_buoc where id::text = v_b ->> 'id' and pipeline_id = p_pipeline) end;
    v_ma := coalesce(nullif(v_b ->> 'ma_chuan', ''), (select ma_chuan from public.module_buoc where id::text = v_b ->> 'id' and pipeline_id = p_pipeline));
    if v_ma is null then
      v_ma := 'b' || v_i;
      if v_ma = any(v_dung) then v_ma := v_ma || '_' || substr(md5(random()::text), 1, 4); end if;
      v_dung := v_dung || v_ma;
    end if;
    v_truoc := v_nhom;
    v_ds := v_ds || jsonb_build_array(v_b || jsonb_build_object('nhom', v_nhom, 'chuyen_sang', v_cs, 'ma_chuan', v_ma));
  end loop;
  if exists (select 1 from jsonb_array_elements(v_ds) b group by b ->> 'ma_chuan' having count(*) > 1) then
    raise exception 'Hai giai đoạn trùng mã chuẩn "%"',
      (select b ->> 'ma_chuan' from jsonb_array_elements(v_ds) b group by b ->> 'ma_chuan' having count(*) > 1 limit 1);
  end if;
  -- 260: cờ "Bàn giao Sản xuất" chỉ ở giai đoạn Deal (thẻ tới đó phải có thẻ Sản xuất — chuyen_buoc chặn)
  if exists (select 1 from jsonb_array_elements(v_ds) b where (b ->> 'tao_san_xuat')::boolean and b ->> 'nhom' is distinct from 'deal') then
    raise exception 'Cờ "Bàn giao Sản xuất" chỉ đặt ở giai đoạn Deal (giai đoạn "%")',
      (select b ->> 'ten' from jsonb_array_elements(v_ds) b where (b ->> 'tao_san_xuat')::boolean and b ->> 'nhom' is distinct from 'deal' limit 1);
  end if;
  if exists (select 1 from jsonb_array_elements(v_ds) b where b ->> 'nhom' is not null) then
    if exists (select 1 from jsonb_array_elements(v_ds) b where b ->> 'nhom' is null or b ->> 'nhom' not in ('lead', 'deal', 'khach')) then
      raise exception 'Mỗi giai đoạn phải thuộc pipeline Lead, Deal hoặc Khách hàng';
    end if;
    for v_b in select * from jsonb_array_elements(v_ds) loop
      v_h := case v_b ->> 'nhom' when 'lead' then 1 when 'deal' then 2 else 3 end;
      if v_h < v_hang then raise exception 'Sắp giai đoạn theo thứ tự Lead → Deal → Khách hàng'; end if;
      v_hang := v_h;
      if v_b ->> 'loai' = 'bat_dau' and v_b ->> 'nhom' <> 'lead' then raise exception 'Giai đoạn bắt đầu phải nằm trong pipeline Lead'; end if;
      if v_b ->> 'nhom' = 'khach' and v_b ->> 'loai' not in ('thang', 'huy') then
        raise exception 'Pipeline Khách hàng chỉ gồm giai đoạn Hoàn thành hoặc Huỷ (giai đoạn "%")', v_b ->> 'ten';
      end if;
      if v_b ->> 'chuyen_sang' is not null then
        if v_b ->> 'loai' = 'huy' then raise exception 'Cột huỷ không gắn cờ chuyển đổi (giai đoạn "%")', v_b ->> 'ten'; end if;
        if v_b ->> 'chuyen_sang' not in ('deal', 'khach') or v_b ->> 'nhom' = 'khach' or (v_b ->> 'nhom' = 'deal' and v_b ->> 'chuyen_sang' <> 'khach') then
          raise exception 'Cờ chuyển đổi chỉ đi tiếp: Lead → Deal / Khách, Deal → Khách (giai đoạn "%")', v_b ->> 'ten';
        end if;
        if not exists (select 1 from jsonb_array_elements(v_ds) x where x ->> 'nhom' = v_b ->> 'chuyen_sang' and x ->> 'loai' <> 'huy') then
          raise exception 'Pipeline % chưa có giai đoạn để chuyển tới', case v_b ->> 'chuyen_sang' when 'deal' then 'Deal' else 'Khách hàng' end;
        end if;
      end if;
    end loop;
  elsif exists (select 1 from jsonb_array_elements(v_ds) b where b ->> 'chuyen_sang' is not null) then
    raise exception 'Cờ chuyển đổi chỉ dùng khi module chia pipeline';
  end if;

  update public.module_buoc set dang_hoat_dong = false
  where pipeline_id = p_pipeline and id::text not in (select coalesce(b ->> 'id', '') from jsonb_array_elements(v_ds) b);
  -- đổi mã chéo nhau trong một lần lưu: đặt mã tạm trước để không vướng unique
  update public.module_buoc m set ma_chuan = 'tmp_' || replace(m.id::text, '-', '')
  from jsonb_array_elements(v_ds) b where m.id::text = b ->> 'id' and m.pipeline_id = p_pipeline and m.ma_chuan <> b ->> 'ma_chuan';
  v_i := 0;
  for v_b in select * from jsonb_array_elements(v_ds) loop
    v_i := v_i + 1;
    if v_b ? 'id' then
      update public.module_buoc set ten = v_b ->> 'ten', loai = v_b ->> 'loai', thu_tu = v_i, dang_hoat_dong = true,
        nhom = v_b ->> 'nhom', chuyen_sang = v_b ->> 'chuyen_sang', ma_chuan = v_b ->> 'ma_chuan',
        bat_han = coalesce((v_b ->> 'bat_han')::boolean, bat_han), tao_lich_hen = coalesce((v_b ->> 'tao_lich_hen')::boolean, tao_lich_hen),
        cho_tra_ve = coalesce((v_b ->> 'cho_tra_ve')::boolean, cho_tra_ve), tao_san_xuat = coalesce((v_b ->> 'tao_san_xuat')::boolean, tao_san_xuat),
        doanh_thu = case when v_b ? 'doanh_thu' then nullif(v_b ->> 'doanh_thu', '') else doanh_thu end,
        mau = case when v_b ? 'mau' then nullif(v_b ->> 'mau', '') else mau end
      where id = (v_b ->> 'id')::uuid and pipeline_id = p_pipeline;
      if not found then raise exception 'Giai đoạn không thuộc pipeline này'; end if;
    else
      insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, nhom, chuyen_sang, ma_chuan,
                                      bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau, tao_san_xuat)
      values (pl.module_id, pl.he_sinh_thai_id, p_pipeline, v_b ->> 'ten', coalesce(v_b ->> 'loai', 'thuong'), v_i,
              v_b ->> 'nhom', v_b ->> 'chuyen_sang', v_b ->> 'ma_chuan',
              coalesce((v_b ->> 'bat_han')::boolean, false), coalesce((v_b ->> 'tao_lich_hen')::boolean, false),
              coalesce((v_b ->> 'cho_tra_ve')::boolean, v_b ->> 'nhom' in ('deal', 'khach'), false), nullif(v_b ->> 'doanh_thu', ''),
              nullif(v_b ->> 'mau', ''), coalesce((v_b ->> 'tao_san_xuat')::boolean, false));
    end if;
  end loop;
end $function$;

CREATE OR REPLACE FUNCTION public.dat_han_buoc(p_module uuid, p_ds jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_hst uuid; v_b jsonb;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách hạn không hợp lệ'; end if;
  for v_b in select * from jsonb_array_elements(p_ds) loop
    -- 260: so_ngay_truoc_lap — hạn của thẻ ở giai đoạn này = ngày lắp − số ngày (không gửi khoá = giữ)
    update public.module_buoc set han_ngay = (v_b ->> 'han_ngay')::int,
      so_ngay_truoc_lap = case when v_b ? 'so_ngay_truoc_lap' then (v_b ->> 'so_ngay_truoc_lap')::int else so_ngay_truoc_lap end
    where id = (v_b ->> 'buoc_id')::uuid and module_id = p_module;
    if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  end loop;
end $function$;

CREATE OR REPLACE FUNCTION public.chuyen_buoc(p_id uuid, p_buoc uuid, p_ly_do text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.module_buoc; t public.module_buoc; v_loai_cu text; cu public.module_buoc; v_chan text; v_thieu text[];
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'chuyen_buoc') then
    raise exception 'Không có quyền chuyển giai đoạn bản ghi này' using errcode = '42501';
  end if;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id and dang_hoat_dong
    and (b.buoc_id is null or pipeline_id = (select x.pipeline_id from public.module_buoc x where x.id = b.buoc_id));   -- 110: cùng pipeline
  if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  if d.id = b.buoc_id then return; end if;
  if d.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để đưa vào giai đoạn %', d.ten using errcode = '42501';
  end if;
  if d.loai = 'huy' then
    if not public.co_quyen_ban_ghi(p_id, 'huy') then raise exception 'Cần quyền "Huỷ / thua"' using errcode = '42501'; end if;
    if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ / thua'; end if;
  end if;
  -- 180: tiến lên / chốt mà còn việc chặn chưa xong của giai đoạn đang đứng → không cho đi
  select * into cu from public.module_buoc where id = b.buoc_id;
  if d.loai <> 'huy' and (d.loai = 'thang' or d.thu_tu > cu.thu_tu) then
    select string_agg('"' || v.tieu_de || '"', ', ' order by v.tao_luc) into v_chan from public.ban_ghi_viec v
    where v.ban_ghi_id = p_id and v.chan_chuyen and v.xong_luc is null and coalesce(v.ma_chuan, cu.ma_chuan) = cu.ma_chuan;
    if v_chan is not null then
      raise exception 'Chưa chuyển được sang "%": cần làm xong việc %', d.ten, v_chan;
    end if;
  end if;
  -- 241: trả thẻ về pipeline đứng trước (Deal → Lead, Khách → Deal) chỉ từ giai đoạn bật "Cho trả về"
  if cu.nhom is not null and d.nhom is not null and not cu.cho_tra_ve
     and (case d.nhom when 'lead' then 1 when 'deal' then 2 else 3 end) < (case cu.nhom when 'lead' then 1 when 'deal' then 2 else 3 end) then
    raise exception 'Giai đoạn "%" không cho trả thẻ về %', cu.ten, case d.nhom when 'lead' then 'Lead' else 'Deal' end;
  end if;
  -- 241: giai đoạn "Bắt đặt hạn khi vào" — thẻ chưa có hạn chót (và giai đoạn không tự đặt hạn theo số ngày) thì không cho vào
  if d.bat_han and b.han_chot is null and d.han_ngay is null and (d.so_ngay_truoc_lap is null or b.ngay_lap is null) then
    raise exception 'Giai đoạn "%" bắt đặt hạn: đặt hạn chót cho thẻ rồi mới chuyển', d.ten;
  end if;
  if d.chuyen_sang is not null then
    select * into t from public.module_buoc where pipeline_id = d.pipeline_id and dang_hoat_dong and nhom = d.chuyen_sang and loai <> 'huy'
    order by thu_tu limit 1;
    if t.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
      raise exception 'Cần quyền "Chốt / thắng" để chuyển sang %', t.ten using errcode = '42501';
    end if;
    if t.bat_han and b.han_chot is null and coalesce(d.han_ngay, t.han_ngay) is null then
      raise exception 'Giai đoạn "%" bắt đặt hạn: đặt hạn chót cho thẻ rồi mới chuyển', t.ten;
    end if;
  end if;
  -- 260: cột "Bàn giao Sản xuất" — deal phải có thẻ Sản xuất trước (hộp bàn giao: chọn xưởng, phân loại, ngày lắp → tao_the_san_xuat)
  if (d.tao_san_xuat or coalesce(t.tao_san_xuat, false)) and public.the_sx_cua_deal(p_id) is null then
    raise exception 'Cần bàn giao Sản xuất trước khi vào "%": chọn xưởng, phân loại và ngày lắp', d.ten;
  end if;
  -- 244: thẻ từ Lead sang Deal / Khách (thẳng, hoặc qua cột có cờ chuyển) phải đủ điều kiện module đặt (module.dieu_kien_deal)
  if cu.nhom = 'lead' and coalesce(t.nhom, d.nhom) in ('deal', 'khach') then
    v_thieu := public.thieu_dieu_kien_deal(p_id);
    if cardinality(v_thieu) > 0 then
      raise exception 'Chưa đủ điều kiện sang Deal — còn thiếu: %', public.ten_dieu_kien_deal(v_thieu);
    end if;
  end if;
  select loai into v_loai_cu from public.module_buoc where id = b.buoc_id;
  perform set_config('app.ly_do', coalesce(p_ly_do, ''), true);
  update public.ban_ghi set buoc_id = d.id, cap_nhat_luc = now(),
    ly_do_ket_thuc = case when d.loai = 'huy' then left(trim(p_ly_do), 500) end,   -- 181: mở lại / sang cột khác thì xoá
    ket_thuc_luc = case when d.loai in ('thang', 'huy') then
      case when d.loai = 'thang' and v_loai_cu = 'thang' and b.ket_thuc_luc is not null then b.ket_thuc_luc else now() end end,
    -- 260: giai đoạn đặt hạn theo ngày lắp → hạn = ngày lắp − số ngày (ghi đè hạn cũ: lịch xưởng chạy theo ngày lắp)
    han_chot = case when d.so_ngay_truoc_lap is not null and b.ngay_lap is not null then b.ngay_lap - d.so_ngay_truoc_lap
                    when b.han_chot is null and d.han_ngay is not null
                    then (now() at time zone 'Asia/Ho_Chi_Minh')::date + d.han_ngay else b.han_chot end,
    chuyen_deal_luc = case when d.nhom in ('deal', 'khach') then coalesce(b.chuyen_deal_luc, now()) else b.chuyen_deal_luc end,
    chuyen_khach_luc = case when d.nhom = 'khach' then coalesce(b.chuyen_khach_luc, now()) else b.chuyen_khach_luc end
  where id = p_id;
  if t.id is not null then
    perform set_config('app.ly_do', 'Tự chuyển sang ' || case d.chuyen_sang when 'deal' then 'Deal' else 'Khách hàng' end
      || ' khi tới cột "' || d.ten || '"', true);
    update public.ban_ghi set buoc_id = t.id, cap_nhat_luc = now(), ly_do_ket_thuc = null,
      ket_thuc_luc = case when t.loai in ('thang', 'huy') then
        case when t.loai = 'thang' and d.loai = 'thang' and ket_thuc_luc is not null then ket_thuc_luc else now() end end,
      han_chot = case when han_chot is null and t.han_ngay is not null
                      then (now() at time zone 'Asia/Ho_Chi_Minh')::date + t.han_ngay else han_chot end,
      chuyen_deal_luc = coalesce(chuyen_deal_luc, now()),
      chuyen_khach_luc = case when t.nhom = 'khach' then coalesce(chuyen_khach_luc, now()) else chuyen_khach_luc end
    where id = p_id;
  end if;
end $function$;

CREATE OR REPLACE FUNCTION public.sao_chep_pipeline(p_nguon uuid, p_cong_ty uuid, p_khu_vuc uuid, p_ten text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare n public.module_pipeline; v_id uuid; v_ten text; s record; v_dung text[];
begin
  select * into n from public.module_pipeline where id = p_nguon and dang_hoat_dong;
  if not found then raise exception 'Không có pipeline nguồn này'; end if;
  perform public.kiem_quan_tri_hst(n.he_sinh_thai_id);
  if not exists (select 1 from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = n.he_sinh_thai_id) then
    raise exception 'Công ty không thuộc hệ sinh thái của module';
  end if;
  if not exists (select 1 from public.cong_ty_module where cong_ty_id = p_cong_ty and module_id = n.module_id) then
    raise exception 'Công ty đích chưa dùng module này';
  end if;
  if p_khu_vuc is not null and not exists (select 1 from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong) then
    raise exception 'Khu vực không thuộc công ty này';
  end if;
  select id into v_id from public.module_pipeline where module_id = n.module_id and cong_ty_id = p_cong_ty and khu_vuc_id is not distinct from p_khu_vuc;
  if v_id = p_nguon then raise exception 'Nguồn và đích là cùng một pipeline'; end if;
  v_ten := left(coalesce(nullif(trim(p_ten), ''), (select ten from public.khu_vuc where id = p_khu_vuc), (select ten from public.cong_ty where id = p_cong_ty)), 120);
  if v_id is null then
    insert into public.module_pipeline (module_id, he_sinh_thai_id, cong_ty_id, khu_vuc_id, ten)
    values (n.module_id, n.he_sinh_thai_id, p_cong_ty, p_khu_vuc, v_ten) returning id into v_id;
  else
    update public.module_pipeline set dang_hoat_dong = true, ten = case when nullif(trim(p_ten), '') is not null then v_ten else ten end where id = v_id;
  end if;

  v_dung := array(select ma_chuan from public.module_buoc where pipeline_id = p_nguon and dang_hoat_dong);
  -- mã không còn trong nguồn → ngừng (thẻ đang ở đó được dời ở bước cuối)
  update public.module_buoc set dang_hoat_dong = false where pipeline_id = v_id and dang_hoat_dong and not (ma_chuan = any (v_dung));
  for s in select * from public.module_buoc where pipeline_id = p_nguon and dang_hoat_dong order by thu_tu loop
    update public.module_buoc set ten = s.ten, loai = s.loai, thu_tu = s.thu_tu, han_ngay = s.han_ngay, nhom = s.nhom, chuyen_sang = s.chuyen_sang,
      bat_han = s.bat_han, tao_lich_hen = s.tao_lich_hen, cho_tra_ve = s.cho_tra_ve, doanh_thu = s.doanh_thu, mau = s.mau,
      tao_san_xuat = s.tao_san_xuat, so_ngay_truoc_lap = s.so_ngay_truoc_lap
    where pipeline_id = v_id and dang_hoat_dong and ma_chuan = s.ma_chuan;
    if not found then
      insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, han_ngay, nhom, chuyen_sang, ma_chuan,
                                      bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau, tao_san_xuat, so_ngay_truoc_lap)
      values (s.module_id, s.he_sinh_thai_id, v_id, s.ten, s.loai, s.thu_tu, s.han_ngay, s.nhom, s.chuyen_sang, s.ma_chuan,
              s.bat_han, s.tao_lich_hen, s.cho_tra_ve, s.doanh_thu, s.mau, s.tao_san_xuat, s.so_ngay_truoc_lap);
    end if;
  end loop;
  perform public.dua_the_ve_pipeline(n.module_id, p_cong_ty, 'Áp pipeline chép từ "' || n.ten || '"');
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.tao_pipeline(p_module uuid, p_cong_ty uuid, p_khu_vuc uuid, p_ten text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.module; v_nguon uuid; v_id uuid; v_ten text;
begin
  select * into m from public.module where id = p_module;
  if not found then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(m.he_sinh_thai_id);
  if not exists (select 1 from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = m.he_sinh_thai_id) then
    raise exception 'Công ty không thuộc hệ sinh thái của module';
  end if;
  if not exists (select 1 from public.cong_ty_module where cong_ty_id = p_cong_ty and module_id = p_module) then
    raise exception 'Công ty chưa dùng module "%"', m.ten;
  end if;
  if p_khu_vuc is not null and not exists (select 1 from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong) then
    raise exception 'Khu vực không thuộc công ty này';
  end if;
  if exists (select 1 from public.module_pipeline where module_id = p_module and cong_ty_id = p_cong_ty and khu_vuc_id is not distinct from p_khu_vuc) then
    raise exception 'Chỗ này đã có pipeline riêng — sửa pipeline đó';
  end if;
  v_nguon := public.pipeline_cua(p_module, p_cong_ty, p_khu_vuc);
  v_ten := left(coalesce(nullif(trim(p_ten), ''), (select ten from public.khu_vuc where id = p_khu_vuc), (select ten from public.cong_ty where id = p_cong_ty)), 120);
  insert into public.module_pipeline (module_id, he_sinh_thai_id, cong_ty_id, khu_vuc_id, ten)
  values (p_module, m.he_sinh_thai_id, p_cong_ty, p_khu_vuc, v_ten) returning id into v_id;
  -- chép pipeline đang áp cho chỗ này, giữ ma_chuan (luồng, KPI, ánh xạ thẻ vẫn khớp)
  insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, han_ngay, nhom, chuyen_sang, ma_chuan,
                                  bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau, tao_san_xuat, so_ngay_truoc_lap)
  select module_id, he_sinh_thai_id, v_id, ten, loai, row_number() over (order by thu_tu), han_ngay, nhom, chuyen_sang, ma_chuan,
         bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau, tao_san_xuat, so_ngay_truoc_lap
  from public.module_buoc where pipeline_id = v_nguon and dang_hoat_dong;
  -- thẻ đang ở chỗ này sang bước cùng mã của pipeline mới (cùng mã → luồng không chạy lại, KPI không tính lại)
  perform set_config('app.ly_do', 'Sang pipeline riêng "' || v_ten || '"', true);
  update public.ban_ghi b set buoc_id = n.id, cap_nhat_luc = now()
  from public.module_buoc o, public.module_buoc n
  where o.id = b.buoc_id and o.pipeline_id = v_nguon and n.pipeline_id = v_id and n.ma_chuan = o.ma_chuan
    and b.module_id = p_module and b.cong_ty_id = p_cong_ty and (p_khu_vuc is null or b.khu_vuc_id = p_khu_vuc)
    and public.pipeline_cua(b.module_id, b.cong_ty_id, b.khu_vuc_id) = v_id;
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.ds_ban_ghi(p_cong_ty uuid, p_module uuid, p_chi_mo boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_ma text; v_co_tien boolean; v_an int;
  v_dau_thang timestamptz := date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh';
begin
  select ma into v_ma from public.module where id = p_module;
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'buoc_id', b.buoc_id, 'phu_trach_id', b.phu_trach_id,
      'phu_trach', nv.ho_ten, 'han_chot', b.han_chot, 'han_gio', to_char(b.han_gio, 'HH24:MI'), 'uu_tien', b.uu_tien, 'phong_ban_id', b.phong_ban_id, 'khu_vuc_id', b.khu_vuc_id,
      'tao_luc', b.tao_luc, 'cap_nhat_luc', b.cap_nhat_luc, 'ket_thuc_luc', b.ket_thuc_luc,
      'so_binh_luan', (select count(*) from public.ban_ghi_binh_luan x where x.ban_ghi_id = b.id),
      'kenh', kh.kenh, 'tin_chua_doc', kh.chua_doc, 'trang', kh.trang, 'tin_cuoi_khach', kh.tin_cuoi, 'nguon', d.nguon, 'khach_ten', d.ten, 'khach_sdt', case when v_ma = 'san_xuat' then null else d.sdt end, 'dia_chi', d.dia_chi,
      'ly_do_ket_thuc', b.ly_do_ket_thuc, 'truong', b.truong, 'nhan', (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'ten', n.ten, 'mau', n.mau) order by n.thu_tu), '[]')
        from public.ban_ghi_nhan bn join public.module_nhan n on n.id = bn.nhan_id where bn.ban_ghi_id = b.id),
      'gia_tri', case when t.duoc then nc.gia_tri end, 'xem_tien', t.duoc,
      'ghim', g.ban_ghi_id is not null, 'vao_buoc_luc', vb.luc,
      -- 260: ngày lắp, tiếp nhận; thẻ Sản xuất: [việc xong, tổng việc] cho % tiến độ, tu_crm = sinh từ deal (chưa tiếp nhận thì nổi bật)
      'ngay_lap', b.ngay_lap, 'tiep_nhan_luc', b.tiep_nhan_luc,
      'viec', case when v_ma = 'san_xuat' then (select jsonb_build_array(count(*) filter (where x.xong_luc is not null), count(*)) from public.ban_ghi_viec x where x.ban_ghi_id = b.id) end,
      'tu_crm', case when v_ma = 'san_xuat' then exists (select 1 from public.ban_ghi_lien_ket lk join public.ban_ghi s on s.id = lk.nguon_id
        join public.module ms on ms.id = s.module_id where lk.dich_id = b.id and ms.ma = 'crm') end) order by g.ban_ghi_id is not null desc, g.luc desc, b.cap_nhat_luc desc), '[]'),
    coalesce(bool_or(t.duoc and nc.gia_tri is not null), false)
  into v, v_co_tien
  from public.ban_ghi b
  left join public.nhan_vien nv on nv.id = b.phu_trach_id
  left join public.doi_tac d on d.id = b.doi_tac_id
  left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = b.id
  left join public.ban_ghi_ghim g on g.ban_ghi_id = b.id and g.nhan_vien_id = public.toi()
  cross join lateral (select coalesce((select max(k.luc) from public.nhat_ky k
    where k.ban_ghi_id = b.id::text and k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id')), b.tao_luc) as luc) vb
  cross join lateral (select public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) as duoc) t
  cross join lateral (
    select coalesce(jsonb_agg(distinct k.kenh), '[]') as kenh,
           coalesce(jsonb_agg(distinct k.ten), '[]') as trang,
           max(h.tin_cuoi_khach) as tin_cuoi,
           least(coalesce(sum(case when h.tin_cuoi_khach > coalesce(h.doc_luc, '-infinity') then
             (select count(*) from (select 1 from public.kh_tin_nhan m
                where m.hoi_thoai_id = h.id and m.chieu = 'vao' and m.luc > coalesce(h.doc_luc, '-infinity') limit 99) z)
           else 0 end), 0), 99) as chua_doc
    from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
    where h.ban_ghi_id = b.id) kh
  where b.cong_ty_id = p_cong_ty and b.module_id = p_module
    and (not p_chi_mo or public.giu_khi_chi_mo(b, v_dau_thang))
    and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
  if v_co_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  if p_chi_mo then
    select count(*) into v_an from public.ban_ghi b
    where b.cong_ty_id = p_cong_ty and b.module_id = p_module and not public.giu_khi_chi_mo(b, v_dau_thang)
      and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
    return jsonb_build_object('ds', v, 'so_an', v_an);
  end if;
  return v;
end $function$;

CREATE OR REPLACE FUNCTION public.chi_tiet_ban_ghi(p_id uuid, p_khong_tien boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_tien boolean; v_gia numeric;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  -- p_khong_tien: AI / MCP đọc việc — không đọc tiền nên cũng không ghi "đã xem giá trị" vào nhật ký
  v_tien := not coalesce(p_khong_tien, false) and public.co_quyen_ban_ghi(p_id, 'xem_nhay_cam');
  if v_tien then
    select gia_tri into v_gia from public.ban_ghi_nhay_cam where ban_ghi_id = p_id;
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_nhay_cam', p_id::text, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  end if;
  return to_jsonb(b) || jsonb_build_object(
    'gia_tri', v_gia,
    -- 243: bình luận (của người khác, mình xem được) mới hơn lần cuối mình mở tab Bình luận — cho số trên nhãn tab
    'binh_luan_chua_doc', (select count(*) from public.ban_ghi_binh_luan c
       where c.ban_ghi_id = p_id and c.nguoi_id is distinct from public.toi()
         and c.tao_luc > coalesce((select x.xem_luc from public.ban_ghi_binh_luan_xem x where x.ban_ghi_id = p_id and x.nhan_vien_id = public.toi()), '-infinity')
         and (not c.rieng or public.nv_xem_binh_luan(public.toi(), c.id))),
    'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
    'nguoi_tao_ten', (select ho_ten from public.nhan_vien where id = b.nguoi_tao),
    'tiep_nhan_ten', (select ho_ten from public.nhan_vien where id = b.tiep_nhan_boi),   -- 260
    'nguoi', (select coalesce(jsonb_agg(jsonb_build_object('id', n.nhan_vien_id, 'ho_ten', nv.ho_ten, 'vai', n.vai) order by nv.ho_ten), '[]')
              from public.ban_ghi_nguoi n join public.nhan_vien nv on nv.id = n.nhan_vien_id where n.ban_ghi_id = p_id),
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(p_id, 'sua'), 'chuyen_buoc', public.co_quyen_ban_ghi(p_id, 'chuyen_buoc'),
              'chot', public.co_quyen_ban_ghi(p_id, 'chot'), 'huy', public.co_quyen_ban_ghi(p_id, 'huy'), 'xem_tien', v_tien),
    -- luồng: bên đích của tôi (tóm tắt nếu được phép) và bên nguồn đã giao cho tôi; không có tiền
    'lien_ket', (select coalesce(jsonb_agg(x order by x ->> 'tao_luc'), '[]') from (
        select jsonb_build_object('chieu', 'di', 'tao_luc', lk.tao_luc, 'id', d.id, 'so', d.so, 'tieu_de', d.tieu_de,
                 'module', md.ten, 'module_ma', md.ma, 'cong_ty', cd.ten, 'buoc', bd.ten, 'buoc_loai', bd.loai, 'han_chot', d.han_chot,
                 'phu_trach', (select ho_ten from public.nhan_vien where id = d.phu_trach_id),
                 'mo_duoc', public.co_quyen_ban_ghi(d.id, 'xem')) x
        from public.ban_ghi_lien_ket lk join public.ban_ghi d on d.id = lk.dich_id join public.module md on md.id = d.module_id
        join public.cong_ty cd on cd.id = d.cong_ty_id join public.module_buoc bd on bd.id = d.buoc_id
        where lk.nguon_id = p_id and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(d.id, 'xem'))
        union all
        select jsonb_build_object('chieu', 've', 'tao_luc', lk.tao_luc, 'id', s.id, 'so', s.so, 'tieu_de', s.tieu_de,
                 'module', ms.ten, 'module_ma', ms.ma, 'cong_ty', cs.ten, 'buoc', bs.ten, 'buoc_loai', bs.loai,
                 'mo_duoc', public.co_quyen_ban_ghi(s.id, 'xem'))
        from public.ban_ghi_lien_ket lk join public.ban_ghi s on s.id = lk.nguon_id join public.module ms on ms.id = s.module_id
        join public.cong_ty cs on cs.id = s.cong_ty_id join public.module_buoc bs on bs.id = s.buoc_id
        where lk.dich_id = p_id) t(x)),
    'cho_duyet', (select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'trang_thai', r.trang_thai, 'ly_do', r.ly_do, 'tao_luc', r.tao_luc,
                    'duyet_luc', r.duyet_luc, 'nguoi_duyet', (select ho_ten from public.nhan_vien where id = r.nguoi_duyet),
                    'vai_tro', (select ten from public.vai_tro v where v.he_sinh_thai_id = r.he_sinh_thai_id and v.ma = r.vai_tro),
                    'duyet_duoc', r.trang_thai = 'cho' and public.co_the_duyet(r.cong_ty_id, r.vai_tro)) order by r.tao_luc), '[]')
                  from public.luong_cho_duyet r where r.ban_ghi_id = p_id),
    'dong_thoi_gian', (select coalesce(jsonb_agg(x order by x ->> 'luc' desc), '[]') from (
        select jsonb_build_object('loai', 'binh_luan', 'luc', bl.tao_luc, 'nguoi', nv.ho_ten, 'noi_dung', bl.noi_dung,
                 -- 226: 'loai' đã là loại dòng nên loại hoạt động mang khoá 'loai_hd'; tệp đã xoá khỏi thẻ thì tự rơi khỏi bình luận
                 'id', bl.id, 'cua_toi', coalesce(bl.nguoi_id = public.toi(), false), 'loai_hd', bl.loai, 'ket_qua', bl.ket_qua, 'sua_luc', bl.sua_luc,
                 'tep', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'ten', t.ten, 'duong', t.duong, 'loai', t.loai) order by t.tao_luc, t.id), '[]')
                         from public.ban_ghi_tep t where t.id = any(bl.tep) and t.ban_ghi_id = p_id),
                 -- 243: luồng trả lời một cấp, riêng tư, cảm xúc gom theo loại (tên người thả theo thứ tự thả)
                 'tra_loi_id', bl.tra_loi_id, 'rieng', bl.rieng,
                 'cam_xuc', (select coalesce(jsonb_agg(jsonb_build_object('ma', g.cam_xuc, 'nguoi', g.nguoi, 'cua_toi', g.cua_toi) order by g.dau), '[]')
                   from (select cx.cam_xuc, jsonb_agg(nx.ho_ten order by cx.tao_luc) nguoi, bool_or(cx.nhan_vien_id = public.toi()) cua_toi, min(cx.tao_luc) dau
                         from public.ban_ghi_binh_luan_cam_xuc cx join public.nhan_vien nx on nx.id = cx.nhan_vien_id
                         where cx.binh_luan_id = bl.id group by cx.cam_xuc) g)) x
        from public.ban_ghi_binh_luan bl join public.nhan_vien nv on nv.id = bl.nguoi_id
        where bl.ban_ghi_id = p_id and (not bl.rieng or public.nv_xem_binh_luan(public.toi(), bl.id))
        union all
        select jsonb_build_object('loai', case
                 when k.hanh_dong = 'INSERT' then 'tao'
                 when k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id') then 'buoc'
                 when k.bang = 'ban_ghi_nhay_cam' then 'gia_tri'
                 when k.bang = 'ban_ghi_nguoi' then 'nguoi'
                 else 'sua' end,
               'luc', k.luc, 'nguoi', nv.ho_ten, 'ly_do', k.ly_do,
               'tu_buoc', (select ten from public.module_buoc where id = (k.truoc ->> 'buoc_id')::uuid),
               'den_buoc', (select ten from public.module_buoc where id = (k.sau ->> 'buoc_id')::uuid),
               'cot_doi', case when k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE' then
                 (select coalesce(jsonb_agg(c), '[]') from jsonb_object_keys(k.sau) c
                  where c not in ('cap_nhat_luc', 'buoc_id', 'ket_thuc_luc', 'luong_phien_ban_id', 'luong_nut')
                    and (k.sau -> c) is distinct from (k.truoc -> c)) end,
               -- 226: giá trị cũ → mới của hạn chót và người phụ trách (tên); không đổi cột nào trong hai cột thì null
               'doi', case when k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE' then nullif(
                 case when (k.truoc ->> 'han_chot') is distinct from (k.sau ->> 'han_chot')
                      then jsonb_build_object('han_chot', jsonb_build_object('cu', k.truoc -> 'han_chot', 'moi', k.sau -> 'han_chot')) else '{}'::jsonb end
                 || case when (k.truoc ->> 'phu_trach_id') is distinct from (k.sau ->> 'phu_trach_id')
                      then jsonb_build_object('phu_trach', jsonb_build_object(
                        'cu', (select ho_ten from public.nhan_vien where id = (k.truoc ->> 'phu_trach_id')::uuid),
                        'moi', (select ho_ten from public.nhan_vien where id = (k.sau ->> 'phu_trach_id')::uuid))) else '{}'::jsonb end,
                 '{}'::jsonb) end)
        from public.nhat_ky k left join public.nhan_vien nv on nv.auth_user_id = k.nguoi
        where k.ban_ghi_id = p_id::text and k.bang in ('ban_ghi', 'ban_ghi_nhay_cam', 'ban_ghi_nguoi') and k.hanh_dong <> 'XEM'
          -- lần hệ thống gắn bản ghi vào luồng không phải thao tác của người dùng
          and not (k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE'
                   and (k.sau - 'luong_phien_ban_id' - 'luong_nut') = (k.truoc - 'luong_phien_ban_id' - 'luong_nut'))
      ) t(x)));
end $function$;

-- ═════════════ Bàn giao CRM → Sản xuất ═════════════
-- Xưởng chọn được là mọi công ty trong hệ sinh thái có module Sản xuất (gồm cả công ty của deal) + trường của module Sản xuất (Phân loại…)
create function public.ds_cong_ty_xuong(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare b public.ban_ghi; v_sx uuid;
begin
  select * into b from public.ban_ghi where id = p_deal;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'sua') then
    raise exception 'Cần quyền sửa deal để bàn giao Sản xuất' using errcode = '42501';
  end if;
  select id into v_sx from public.module where he_sinh_thai_id = b.he_sinh_thai_id and ma = 'san_xuat' and dang_hoat_dong;
  return jsonb_build_object(
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.id <> b.cong_ty_id, c.ten), '[]')
                from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = v_sx
                where c.he_sinh_thai_id = b.he_sinh_thai_id),
    'truong', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'ten', t.ten, 'kieu', t.kieu, 'lua_chon', t.lua_chon, 'bat_buoc', t.bat_buoc) order by t.thu_tu), '[]')
               from public.module_truong t where t.module_id = v_sx),
    'ngay_lap', b.ngay_lap,
    'co_san_xuat', public.the_sx_cua_deal(p_deal) is not null);
end $function$;

drop function public.tao_the_san_xuat(uuid);
-- 260: thêm p_cong_ty (xưởng — công ty khác trong hệ sinh thái được) và p_du_lieu { ngay_lap, truong, buoc_id }.
--   Thẻ Sản xuất thuộc công ty xưởng; chụp hạng mục của đơn hàng mới nhất (không huỷ), chưa có đơn thì dòng hàng của deal — KHÔNG giá.
--   Người mặc định cột bắt đầu ở xưởng (120): chưa có phụ trách thì giao người đầu, mọi người vào "tham gia", đều được báo.
--   buoc_id: chuyển deal sang giai đoạn đó ngay sau khi tạo (cùng giao dịch — hộp bàn giao mở khi kéo deal vào cột có cờ).
create function public.tao_the_san_xuat(p_deal uuid, p_cong_ty uuid default null, p_du_lieu jsonb default '{}')
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_sx uuid; v_ct uuid; v_pb uuid; v_canh jsonb; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid;
        v_ngay date; v_truong jsonb; v_so_ngay int; v_dh uuid; v_nguoi uuid[]; n uuid; v_tay boolean := true;
begin
  select * into b from public.ban_ghi where id = p_deal for update;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'sua') then
    raise exception 'Cần quyền sửa deal để tạo thẻ Sản xuất' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Chỉ tạo thẻ Sản xuất từ thẻ CRM'; end if;
  if exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy') then raise exception 'Deal đã huỷ'; end if;
  if public.the_sx_cua_deal(p_deal) is not null then raise exception 'Deal này đã có thẻ Sản xuất'; end if;
  if p_du_lieu is null or jsonb_typeof(p_du_lieu) <> 'object' then raise exception 'Dữ liệu bàn giao không hợp lệ'; end if;
  v_ct := coalesce(p_cong_ty, b.cong_ty_id);
  select m.id into v_sx from public.module m
  join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = b.he_sinh_thai_id
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong;
  if v_sx is null then raise exception 'Công ty này chưa dùng module Sản xuất'; end if;
  begin
    v_ngay := nullif(p_du_lieu ->> 'ngay_lap', '')::date;
  exception when others then raise exception 'Ngày lắp không hợp lệ';
  end;
  v_truong := public.chuan_truong(v_sx, '{}', coalesce(p_du_lieu -> 'truong', '{}'), true);

  -- Quy trình đang chạy có đường nối CRM → Sản xuất (cùng công ty): đi đúng đường đó (bản deal đã gắn trước, rồi bản phát hành mới nhất)
  if v_ct = b.cong_ty_id then
    select pb.id, c into v_pb, v_canh
    from public.luong l
    join lateral (select p.* from public.luong_phien_ban p where p.luong_id = l.id
                  order by (p.id = b.luong_phien_ban_id) desc, p.so desc limit 1) pb on true
    cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n1
    cross join lateral jsonb_array_elements(pb.do_thi -> 'canh') c
    cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n2
    where l.he_sinh_thai_id = b.he_sinh_thai_id and l.dang_hoat_dong
      and n1 ->> 'loai' = 'module' and n1 ->> 'module_id' = b.module_id::text
      and c ->> 'den' = n2 ->> 'id' and n2 ->> 'loai' = 'module' and n2 ->> 'module_id' = v_sx::text
      -- đường vào Sản xuất đi thẳng từ nút CRM, hoặc qua nút duyệt / thông báo / rẽ nhánh (nguồn vẫn là deal)
      and (c ->> 'tu' = n1 ->> 'id' or exists (select 1 from jsonb_array_elements(pb.do_thi -> 'nut') nt where nt ->> 'id' = c ->> 'tu' and nt ->> 'loai' <> 'module'))
    order by (pb.id = b.luong_phien_ban_id) desc, (c ->> 'tu' = n1 ->> 'id') desc, l.tao_luc
    limit 1;
  end if;
  if v_canh is not null then
    perform public.luong_den(p_deal, v_pb, v_canh);
    select dich_id into v_id from public.ban_ghi_lien_ket where nguon_id = p_deal and canh_id = v_canh ->> 'id';
    v_tay := false;
    if v_id is null then return null; end if;   -- đường có nút duyệt: thẻ sinh sau khi duyệt (deal chưa chuyển cột)
  end if;

  if v_tay then
    select * into tv from public.thanh_vien where nhan_vien_id = b.phu_trach_id and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    if found then v_pt := b.phu_trach_id; end if;   -- người phụ trách deal không thuộc xưởng / đã nghỉ → theo người mặc định
    -- 111: cột bắt đầu theo pipeline của công ty / khu vực thẻ Sản xuất (110)
    v_buoc := public.buoc_bat_dau(v_sx, v_ct, tv.khu_vuc_id);
    if v_buoc is null then raise exception 'Module Sản xuất chưa có giai đoạn bắt đầu'; end if;
    select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
    where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
      and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
    if v_pt is null and v_nguoi is not null then
      v_pt := v_nguoi[1];
      select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
        and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    end if;
    select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
    perform pg_advisory_xact_lock(hashtext(v_ct::text || v_sx::text));
    insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                                han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, truong)
    values (b.he_sinh_thai_id, v_ct, v_sx, v_buoc,
            coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_sx), 0) + 1,
            b.tieu_de,
            -- khách thuộc công ty bán (FK doi_tac theo công ty): xưởng khác công ty không gắn hồ sơ khách, chỉ ghi tên + địa chỉ lắp (không SĐT)
            case when v_ct = b.cong_ty_id then b.mo_ta else nullif(concat_ws(E'\n\n',
              (select nullif(concat_ws(' — ', 'Khách: ' || d.ten, 'Địa chỉ lắp: ' || nullif(d.dia_chi, '')), '') from public.doi_tac d where d.id = b.doi_tac_id),
              b.mo_ta), '') end,
            v_pt, tv.phong_ban_id, tv.khu_vuc_id, coalesce(v_ngay - v_so_ngay, b.han_chot), b.uu_tien, coalesce(public.toi(), b.nguoi_tao),
            case when v_ct = b.cong_ty_id then b.doi_tac_id end,
            v_ngay, v_truong)
    returning id into v_id;
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
    on conflict do nothing;
    insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_deal, v_id, 'tay:san_xuat', null, 'tom_tat');
    foreach n in array (select coalesce(array_agg(distinct x), '{}') from unnest(coalesce(v_nguoi, '{}') || v_pt) x) loop
      continue when n is null;   -- như trước 260: người tự giao cho mình vẫn có thông báo (mở thẻ từ chuông)
      perform public.gui_thong_bao(b.he_sinh_thai_id, n,
        'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — từ ' || public.nhan_ban_ghi(b)
        || ' (' || (select ten from public.cong_ty where id = b.cong_ty_id) || '). Bấm "Tiếp nhận" khi xưởng nhận lệnh.', v_id);
    end loop;
  else
    -- luồng đã tạo thẻ: chỉ bổ sung ngày lắp + trường
    update public.ban_ghi set ngay_lap = v_ngay, truong = coalesce(truong, '{}') || v_truong where id = v_id;
  end if;
  if v_ngay is not null then update public.ban_ghi set ngay_lap = v_ngay where id = p_deal; end if;   -- deal giữ ngày lắp (lời hứa với khách)

  -- Hạng mục cho xưởng: chụp đơn hàng mới nhất chưa huỷ, chưa có đơn thì dòng hàng deal. Giá = 0 (xưởng không thấy giá).
  select c.id into v_dh from public.chung_tu c where c.ban_ghi_id = p_deal and c.loai = 'don_hang' and c.trang_thai <> 'huy' order by c.tao_luc desc limit 1;
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.chung_tu_dong d where v_dh is not null and d.chung_tu_id = v_dh
  union all
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.ban_ghi_dong d where v_dh is null and d.ban_ghi_id = p_deal;

  if nullif(p_du_lieu ->> 'buoc_id', '') is not null then
    perform public.chuyen_buoc(p_deal, (p_du_lieu ->> 'buoc_id')::uuid, null);
  end if;
  return v_id;
end $function$;

-- Hạng mục sản xuất của thẻ (không giá): đọc bằng quyền "xem" — cho thẻ ngoài CRM (Sản xuất, Lắp đặt). CRM vẫn đọc dòng hàng qua ds_dong_ban_ghi (085).
create function public.ds_hang_muc(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  if (select m.ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_ban_ghi) = 'crm' then
    raise exception 'Thẻ CRM xem dòng hàng ở khối Báo giá';
  end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('ten', d.ten, 'ma', h.ma, 'don_vi', d.don_vi, 'so_luong', d.so_luong, 'quy_cach', d.quy_cach,
      'he_so', d.he_so, 'nhom', d.nhom, 'mo_ta', d.mo_ta, 'tang', d.tang) order by d.thu_tu), '[]')
    from public.ban_ghi_dong d left join public.hang_hoa h on h.id = d.hang_hoa_id where d.ban_ghi_id = p_ban_ghi);
end $function$;

-- ═════════════ Tiếp nhận lệnh ═════════════
-- Xưởng bấm "Tiếp nhận": ghi người + giờ (một lần), chưa có phụ trách thì người bấm (thuộc xưởng) phụ trách; báo người phụ trách deal nguồn.
create function public.tiep_nhan_the(p_id uuid) returns void
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; s public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then
    raise exception 'Cần quyền sửa thẻ Sản xuất để tiếp nhận' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'san_xuat' then raise exception 'Chỉ tiếp nhận thẻ Sản xuất'; end if;
  if b.tiep_nhan_luc is not null then raise exception 'Thẻ đã được tiếp nhận'; end if;
  update public.ban_ghi set tiep_nhan_luc = now(), tiep_nhan_boi = public.toi(), cap_nhat_luc = now(),
    phu_trach_id = coalesce(phu_trach_id, (select t.nhan_vien_id from public.thanh_vien t where t.nhan_vien_id = public.toi() and t.cong_ty_id = b.cong_ty_id
                     and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date) limit 1))
  where id = p_id;
  for s in select x.* from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.nguon_id where lk.dich_id = p_id loop
    perform public.gui_thong_bao(s.he_sinh_thai_id, s.phu_trach_id,
      (select ten from public.cong_ty where id = b.cong_ty_id) || ' đã tiếp nhận ' || public.nhan_ban_ghi(b) || ' của ' || public.nhan_ban_ghi(s), s.id);
  end loop;
end $function$;

-- ═════════════ Ngày lắp ═════════════
-- Đặt ở deal (lời hứa với khách, một nơi ghi); thẻ Sản xuất đang mở của deal nhận theo + tính lại hạn theo giai đoạn, báo người phụ trách xưởng.
create function public.dat_ngay_lap(p_id uuid, p_ngay date) returns void
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; d public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then
    raise exception 'Cần quyền sửa deal để đổi ngày lắp' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Ngày lắp đặt ở deal; thẻ Sản xuất nhận theo deal'; end if;
  if b.ngay_lap is not distinct from p_ngay then return; end if;
  update public.ban_ghi set ngay_lap = p_ngay, cap_nhat_luc = now() where id = p_id;
  for d in select x.* from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.dich_id join public.module m on m.id = x.module_id
           where lk.nguon_id = p_id and m.ma = 'san_xuat' and x.ket_thuc_luc is null and x.da_xoa_luc is null loop
    update public.ban_ghi set ngay_lap = p_ngay, cap_nhat_luc = now(),
      han_chot = coalesce((select p_ngay - g.so_ngay_truoc_lap from public.module_buoc g where g.id = d.buoc_id and g.so_ngay_truoc_lap is not null), han_chot)
    where id = d.id;
    perform public.gui_thong_bao(d.he_sinh_thai_id, d.phu_trach_id, 'Ngày lắp của ' || public.nhan_ban_ghi(d) || ' đổi: '
      || coalesce(to_char(b.ngay_lap, 'DD/MM/YYYY'), 'chưa có') || ' → ' || coalesce(to_char(p_ngay, 'DD/MM/YYYY'), 'bỏ ngày'), d.id);
  end loop;
end $function$;

-- ═════════════ Đọc cho AI / MCP ═════════════
-- Thẻ Sản xuất người hỏi xem được (mọi công ty mình thuộc): đang mở trước, rồi mới kết thúc; tối đa 300. Không tiền, không SĐT.
--   p_chi_tre: chỉ thẻ đang mở đã quá hạn hoặc tới hạn trong 2 ngày. Lọc từ khoá làm ở công cụ (không dấu).
create function public.tra_san_xuat(p_chi_tre boolean default false) returns jsonb
language sql stable security definer set search_path to '' as $function$
  select coalesce(jsonb_agg(x.j order by x.mo desc, x.h nulls last), '[]') from (
    select b.ket_thuc_luc is null mo, b.han_chot h, jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'cong_ty', c.ten,
      'giai_doan', g.ten, 'ket_thuc', b.ket_thuc_luc is not null, 'han_chot', b.han_chot, 'ngay_lap', b.ngay_lap,
      'tre', b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date,
      'da_tiep_nhan', b.tiep_nhan_luc is not null, 'phu_trach', nv.ho_ten, 'khach', dt.ten,
      'phan_loai', (select string_agg(b.truong ->> t.id::text, ', ') from public.module_truong t where t.module_id = b.module_id and t.ten = 'Phân loại'),
      'viec_xong', (select count(*) from public.ban_ghi_viec v where v.ban_ghi_id = b.id and v.xong_luc is not null),
      'viec_tong', (select count(*) from public.ban_ghi_viec v where v.ban_ghi_id = b.id),
      'viec_chan', (select jsonb_agg(v.tieu_de) from public.ban_ghi_viec v where v.ban_ghi_id = b.id and v.chan_chuyen and v.xong_luc is null)) j
    from public.ban_ghi b
    join public.module m on m.id = b.module_id and m.ma = 'san_xuat'
    join public.cong_ty c on c.id = b.cong_ty_id
    join public.module_buoc g on g.id = b.buoc_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    left join public.doi_tac dt on dt.id = b.doi_tac_id
    where b.da_xoa_luc is null
      and b.cong_ty_id in (select t.cong_ty_id from public.thanh_vien t where t.nhan_vien_id = public.toi()
                           union select c2.id from public.cong_ty c2 where c2.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
      and public.pham_vi_ban_ghi(b.cong_ty_id, 'san_xuat.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
      and (not p_chi_tre or (b.ket_thuc_luc is null and b.han_chot <= (now() at time zone 'Asia/Ho_Chi_Minh')::date + 2))
    order by b.ket_thuc_luc is null desc, b.cap_nhat_luc desc limit 300) x
$function$;

revoke execute on function public.ds_cong_ty_xuong(uuid), public.tao_the_san_xuat(uuid, uuid, jsonb), public.ds_hang_muc(uuid),
  public.tiep_nhan_the(uuid), public.dat_ngay_lap(uuid, date), public.tra_san_xuat(boolean) from public, anon;
grant execute on function public.ds_cong_ty_xuong(uuid), public.tao_the_san_xuat(uuid, uuid, jsonb), public.ds_hang_muc(uuid),
  public.tiep_nhan_the(uuid), public.dat_ngay_lap(uuid, date), public.tra_san_xuat(boolean) to authenticated;

commit;
