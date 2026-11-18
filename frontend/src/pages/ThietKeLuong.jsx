import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import clsx from 'clsx';
import {
  Background, BackgroundVariant, Controls, MarkerType, MiniMap, ReactFlow, ReactFlowProvider, addEdge,
  useEdgesState, useNodesState, useReactFlow,
} from '@xyflow/react';
import '@xyflow/react/dist/style.css';
import { ArrowLeft, CheckCircle2, History, ListChecks, Loader2, Lock, Rocket } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useCay } from '../lib/useCay';
import { BaoLoi } from '../components/HuyHieu';
import { LOAI_NUT, LuongCtx } from '../components/luong/NutLuong';
import BangCauHinh from '../components/luong/BangCauHinh';
import LanChay from '../components/luong/LanChay';
import { CANH_MAC_DINH, MAU, NUT_LOGIC, cauHinhMoi, iconModule, ma } from '../components/luong/mau';
import { gioCuaLuc } from '../lib/dinhDang';

const KIEU_CANH = { type: 'smoothstep', markerEnd: { type: MarkerType.ArrowClosed, width: 18, height: 18 }, style: { strokeWidth: 2 } };
// Canh vừa khung, chừa chỗ cho hộp nút bên trái (240px) để nút đầu không bị che.
const vuaKhung = (chiDoc) => ({ maxZoom: 1, padding: { top: '40px', bottom: '40px', right: '40px',
  left: !chiDoc && window.innerWidth >= 768 ? '280px' : '40px' } });
const tuLuu = (dt) => ({
  nodes: dt.nut.map((n) => ({ id: n.id, type: n.loai, position: { x: n.x, y: n.y }, data: { module_id: n.module_id, cau_hinh: n.cau_hinh || {} } })),
  edges: dt.canh.map((c) => ({ id: c.id, source: c.tu, sourceHandle: c.tu_cong, target: c.den, data: { cau_hinh: c.cau_hinh || {} }, ...KIEU_CANH })),
});
const veLuu = (nodes, edges) => ({
  nut: nodes.map((n) => ({ id: n.id, loai: n.type, x: Math.round(n.position.x), y: Math.round(n.position.y),
    ...(n.data.module_id ? { module_id: n.data.module_id } : {}), cau_hinh: n.data.cau_hinh || {} })),
  canh: edges.map((e) => ({ id: e.id, tu: e.source, tu_cong: e.sourceHandle ?? null, den: e.target, cau_hinh: e.data?.cau_hinh || {} })),
});

/** Hộp nút bên trái: kéo ra canvas, hoặc bấm để thả vào giữa màn. */
function HopNut({ dsModule, them }) {
  const keo = (e, mau) => { e.dataTransfer.setData('application/luong', JSON.stringify(mau)); e.dataTransfer.effectAllowed = 'move'; };
  const Muc = ({ mau, Icon, nen, ten, moTa }) => (
    <button draggable onDragStart={(e) => keo(e, mau)} onClick={() => them(mau)} title="Kéo vào canvas hoặc bấm để thêm"
      className="flex w-full cursor-grab items-center gap-2.5 rounded-xl border border-transparent p-2 text-left hover:border-slate-200 hover:bg-slate-50 active:cursor-grabbing">
      <span className={clsx('flex size-8 shrink-0 items-center justify-center rounded-lg text-white', nen)}><Icon className="size-4" aria-hidden /></span>
      <span className="min-w-0"><span className="block truncate text-[13px] font-semibold">{ten}</span><span className="block truncate text-[11.5px] text-slate-500">{moTa}</span></span>
    </button>
  );
  return (
    <aside className="absolute bottom-3 left-3 top-3 z-10 hidden w-60 flex-col overflow-y-auto rounded-2xl border border-slate-200 bg-white/95 p-3 shadow-[0_12px_32px_-8px_rgba(15,23,42,.2)] backdrop-blur md:flex">
      <div className="nhan-nho mb-1 px-2">Module</div>
      {dsModule.filter((m) => m.dang_hoat_dong).map((m) => (
        <Muc key={m.id} mau={{ loai: 'module', module_id: m.id }} Icon={iconModule(m)} nen={(MAU[m.mau] || MAU.xam).dam} ten={m.ten} moTa={`${m.buoc.length} giai đoạn`} />))}
      <div className="nhan-nho mb-1 mt-4 px-2">Logic & ghi chú</div>
      {Object.entries(NUT_LOGIC).map(([loai, k]) => <Muc key={loai} mau={{ loai }} Icon={k.icon} nen={k.mau} ten={k.ten} moTa={k.moTa} />)}
      <p className="mt-auto px-2 pt-4 text-[11.5px] leading-relaxed text-slate-500">Kéo dây từ <b>chấm tròn</b> bên phải một giai đoạn sang nút khác để bàn giao. Chọn nút / dây rồi bấm <kbd className="rounded bg-slate-100 px-1">Delete</kbd> để xoá.</p>
    </aside>
  );
}

function BanVe() {
  const { id } = useParams();
  const { congTy, laQuanTriHst, dsVaiTro } = useAuth();
  const { cay } = useCay();
  const hst = congTy?.he_sinh_thai_id;
  const chiDoc = !laQuanTriHst();
  const { screenToFlowPosition, fitView } = useReactFlow();
  const [luong, setLuong] = useState(null);
  const [dsModule, setDsModule] = useState([]);
  const [nodes, setNodes, onNodesChange] = useNodesState([]);
  const [edges, setEdges, onEdgesChange] = useEdgesState([]);
  const [chon, setChon] = useState(null); // { kieu: 'nut' | 'canh', id }
  const [loi, setLoi] = useState('');
  const [dsLoi, setDsLoi] = useState(null); // kết quả kiểm tra
  const [luu, setLuu] = useState({ tt: 'xong', luc: null }); // tt: xong | dang | loi
  const [tb, setTb] = useState('');
  const [moLanChay, setMoLanChay] = useState(false);
  const daLuu = useRef(null);
  const khung = useRef(null);

  useEffect(() => {
    if (!hst) return;
    Promise.all([api.get(`/luong/${id}`), api.get('/luong/module', { params: { he_sinh_thai_id: hst } })]).then(([l, m]) => {
      setLuong(l.data); setDsModule(m.data);
      const g = tuLuu(l.data.ban_nhap); setNodes(g.nodes); setEdges(g.edges);
      daLuu.current = JSON.stringify(veLuu(g.nodes, g.edges)); // so cùng định dạng, jsonb đổi thứ tự khoá
      setLuu({ tt: 'xong', luc: l.data.sua_luc });
      setTimeout(() => fitView(vuaKhung(chiDoc)), 50);
    }).catch((e) => setLoi(loiCua(e)));
  }, [id, hst, setNodes, setEdges, fitView, chiDoc]);

  // Tự lưu bản nháp 1,2 s sau lần sửa cuối (như Dify)
  const doThi = useMemo(() => veLuu(nodes, edges), [nodes, edges]);
  useEffect(() => {
    if (chiDoc || !luong || daLuu.current === null) return undefined;
    const chuoi = JSON.stringify(doThi);
    if (chuoi === daLuu.current) return undefined;
    const t = setTimeout(async () => {
      setLuu((s) => ({ ...s, tt: 'dang' }));
      try {
        const r = await api.put(`/luong/${id}`, { he_sinh_thai_id: hst, do_thi: doThi });
        daLuu.current = chuoi; setLuu({ tt: 'xong', luc: r.data.sua_luc }); setDsLoi(null);
        setLuong((l) => ({ ...l, chua_phat_hanh: true }));
      } catch (e) { setLuu({ tt: 'loi', luc: null }); setTb(loiCua(e)); }
    }, 1200);
    return () => clearTimeout(t);
  }, [doThi, chiDoc, luong, id, hst]);

  const modules = useMemo(() => Object.fromEntries(dsModule.map((m) => [m.id, m])), [dsModule]);
  const loiNut = useMemo(() => {
    const m = {};
    for (const r of dsLoi || []) if (r.nut_id) (m[r.nut_id] ||= []).push(r.loi);
    return m;
  }, [dsLoi]);
  const suaNut = useCallback((nid, patch) => {
    setNodes((ds) => ds.map((n) => (n.id === nid ? { ...n, data: { ...n.data, ...patch } } : n)));
    if (patch.module_id) setEdges((ds) => ds.filter((e) => e.source !== nid)); // cổng ra là giai đoạn của module cũ
  }, [setNodes, setEdges]);
  const suaCauHinh = useCallback((nid, ch) => suaNut(nid, { cau_hinh: ch }), [suaNut]);
  const suaCanh = (cid, ch) => setEdges((ds) => ds.map((e) => (e.id === cid ? { ...e, data: { ...e.data, cau_hinh: ch } } : e)));
  const ctx = useMemo(() => ({
    modules, loi: loiNut, chiDoc, suaCauHinh,
    tenVaiTro: (v) => dsVaiTro.find((x) => x.ma === v)?.ten || v,
  }), [modules, loiNut, chiDoc, suaCauHinh, dsVaiTro]);

  function themNut(mau, viTri) {
    const pos = viTri || screenToFlowPosition({ x: (khung.current?.getBoundingClientRect().left || 0) + (khung.current?.clientWidth || 800) / 2,
      y: (khung.current?.getBoundingClientRect().top || 0) + (khung.current?.clientHeight || 600) / 2 });
    const nid = ma('n');
    setNodes((ds) => [...ds.map((n) => ({ ...n, selected: false })),
      { id: nid, type: mau.loai, position: pos, selected: true, data: { module_id: mau.module_id, cau_hinh: cauHinhMoi(mau.loai) } }]);
    setChon({ kieu: 'nut', id: nid });
  }
  const onDrop = (e) => {
    e.preventDefault();
    const raw = e.dataTransfer.getData('application/luong');
    if (raw && !chiDoc) themNut(JSON.parse(raw), screenToFlowPosition({ x: e.clientX - 100, y: e.clientY - 20 }));
  };
  const onConnect = useCallback((p) => setEdges((ds) => addEdge({ ...p, id: ma('c'), ...KIEU_CANH,
    data: { cau_hinh: nodes.find((n) => n.id === p.source)?.type === 'module' ? { ...CANH_MAC_DINH } : { giao_cho: 'nguoi_phu_trach_nguon' } } }, ds)), [setEdges, nodes]);
  const hopLe = useCallback((c) => c.source !== c.target, []);

  async function kiemTra() {
    setTb('');
    try { const r = await api.post(`/luong/${id}/kiem-tra`, { he_sinh_thai_id: hst, do_thi: doThi }); setDsLoi(r.data); return r.data; } catch (e) { setTb(loiCua(e)); return null; }
  }
  async function phatHanh() {
    const ds = await kiemTra();
    if (!ds || ds.length) return;
    try {
      if (JSON.stringify(doThi) !== daLuu.current) { await api.put(`/luong/${id}`, { he_sinh_thai_id: hst, do_thi: doThi }); daLuu.current = JSON.stringify(doThi); }
      const r = await api.post(`/luong/${id}/phat-hanh`);
      setTb(`Đã phát hành phiên bản ${r.data.so}. Bản ghi mới sẽ chạy theo phiên bản này; bản ghi đang chạy giữ phiên bản cũ.`);
      const l = await api.get(`/luong/${id}`); setLuong(l.data);
    } catch (e) { setTb(loiCua(e)); }
  }

  if (loi) return <div className="p-8"><BaoLoi>{loi}</BaoLoi></div>;
  if (!luong) return <div className="m-8 h-[70vh] animate-pulse rounded-2xl bg-slate-100" />;
  const muc = chon && (chon.kieu === 'nut' ? nodes.find((n) => n.id === chon.id) : edges.find((e) => e.id === chon.id));
  const hienCanh = edges.map((e) => {
    const src = nodes.find((n) => n.id === e.source);
    const mau = src?.type === 'duyet' ? (e.sourceHandle === 'tu_choi' ? '#f43f5e' : '#10b981') : src?.type === 'module' ? (MAU[modules[src.data.module_id]?.mau] || MAU.xam).hex : '#94a3b8';
    const g = e.data?.cau_hinh?.giao_cho;
    const nhan = g?.startsWith('vai_tro:') ? `Giao: ${ctx.tenVaiTro(g.slice(8))}` : undefined;
    return { ...e, label: nhan, style: { ...e.style, stroke: mau }, markerEnd: { ...e.markerEnd, color: mau }, labelStyle: { fontSize: 11, fontWeight: 600 } };
  });
  const moiNhat = luong.phien_ban[0];

  return (
    <div className="flex h-[calc(100dvh-4rem-41px)] min-h-[480px] flex-col">{/* trừ header 4rem + chân trang 41px của AppLayout */}
      <div className="flex flex-wrap items-center gap-3 border-b border-slate-200 bg-white px-4 py-2.5">
        <Link to="/workflows" className="rounded-lg p-2 text-slate-500 hover:bg-slate-100" aria-label="Về danh sách quy trình"><ArrowLeft className="size-4" /></Link>
        <div className="min-w-0">
          <div className="truncate font-semibold">{luong.ten}</div>
          <div className="flex items-center gap-2 text-[12px] text-slate-500">
            {moiNhat ? <span className="rounded bg-emerald-50 px-1.5 font-semibold text-emerald-700">Đã phát hành v{moiNhat.so}</span> : <span className="rounded bg-slate-100 px-1.5 font-semibold">Bản nháp</span>}
            {moiNhat && luong.chua_phat_hanh && <span className="rounded bg-amber-50 px-1.5 font-semibold text-amber-700">Có thay đổi chưa phát hành</span>}
            {chiDoc ? <span className="flex items-center gap-1"><Lock className="size-3" aria-hidden />Chỉ xem — chỉ quản trị hệ sinh thái được sửa</span>
              : <span>{luu.tt === 'dang' ? 'Đang lưu…' : luu.tt === 'loi' ? 'Lưu lỗi' : luu.luc ? `Đã lưu nháp ${gioCuaLuc(luu.luc)}` : ''}</span>}
          </div>
        </div>
        <div className="ml-auto flex gap-2">
          {moiNhat && <button onClick={() => { setChon(null); setMoLanChay((x) => !x); }} aria-pressed={moLanChay}
            className={clsx('nut nut-phu', moLanChay && '!border-accent-600 !text-accent-700')}><History className="size-4" aria-hidden />Lần chạy</button>}
          <button onClick={kiemTra} className="nut nut-phu"><ListChecks className="size-4" aria-hidden />Kiểm tra</button>
          {!chiDoc && <button onClick={phatHanh} className="nut nut-chinh">{luu.tt === 'dang' ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Rocket className="size-4" aria-hidden />}Phát hành</button>}
        </div>
      </div>
      {(tb || dsLoi) && (
        <div role="status" className={clsx('border-b px-4 py-2 text-[13px]', dsLoi?.length ? 'border-rose-200 bg-rose-50 text-rose-800' : 'border-blue-200 bg-accent-50 text-navy-800')}>
          {dsLoi?.length ? <><b>{dsLoi.length} lỗi cần sửa trước khi phát hành:</b> {[...new Set(dsLoi.map((r) => r.loi))].join(' · ')}</>
            : dsLoi && !tb ? <span className="flex items-center gap-1.5"><CheckCircle2 className="size-4" aria-hidden />Quy trình hợp lệ, phát hành được.</span> : tb}
        </div>
      )}
      <div ref={khung} className="relative flex-1 bg-slate-50" onDragOver={(e) => { e.preventDefault(); e.dataTransfer.dropEffect = 'move'; }} onDrop={onDrop}>
        <LuongCtx.Provider value={ctx}>
          <ReactFlow nodes={nodes} edges={hienCanh} nodeTypes={LOAI_NUT} onNodesChange={onNodesChange} onEdgesChange={onEdgesChange}
            onConnect={onConnect} isValidConnection={hopLe} onNodeClick={(_, n) => setChon({ kieu: 'nut', id: n.id })}
            onEdgeClick={(_, e) => setChon({ kieu: 'canh', id: e.id })} onPaneClick={() => setChon(null)}
            nodesDraggable={!chiDoc} nodesConnectable={!chiDoc} deleteKeyCode={chiDoc ? null : ['Backspace', 'Delete']}
            minZoom={0.2} maxZoom={1.6} proOptions={{ hideAttribution: true }}>
            <Background variant={BackgroundVariant.Dots} gap={18} size={1.4} color="#cbd5e1" />
            <Controls position="bottom-left" className="md:!left-64" showInteractive={false} fitViewOptions={vuaKhung(chiDoc)} />
            <MiniMap position="bottom-right" pannable zoomable className={clsx('!rounded-xl !border !border-slate-200', muc && '!hidden')}
              nodeColor={(n) => (n.type === 'module' ? (MAU[modules[n.data.module_id]?.mau] || MAU.xam).hex : n.type === 'ghi_chu' ? '#fde047' : '#94a3b8')} />
          </ReactFlow>
        </LuongCtx.Provider>
        {!chiDoc && <HopNut dsModule={dsModule} them={(m) => themNut(m)} />}
        {!nodes.length && (
          <div className="pointer-events-none absolute inset-0 flex items-center justify-center">
            <div className="rounded-2xl border border-dashed border-slate-300 bg-white/80 px-8 py-6 text-center text-[13px] text-slate-500">
              <div className="mb-1 text-base font-semibold text-navy-900">Canvas trống</div>Kéo một module (CRM, Sản xuất…) từ hộp bên trái vào đây để bắt đầu.</div>
          </div>
        )}
        {!muc && moLanChay && <LanChay luongId={id} dong={() => setMoLanChay(false)}
          chonNut={(nid) => { if (nodes.some((n) => n.id === nid)) { setNodes((ds) => ds.map((n) => ({ ...n, selected: n.id === nid }))); fitView({ nodes: [{ id: nid }], maxZoom: 1, duration: 300 }); } }} />}
        {muc && <BangCauHinh chon={{ kieu: chon.kieu, muc }} nodes={nodes} dsModule={dsModule} dsVaiTro={dsVaiTro}
          dsCongTy={(cay?.cong_ty || []).filter((c) => c.he_sinh_thai_id === hst && c.dang_hoat_dong)} chiDoc={chiDoc}
          suaNut={suaNut} suaCanh={suaCanh} dong={() => setChon(null)}
          xoa={() => { if (chon.kieu === 'nut') { setNodes((ds) => ds.filter((n) => n.id !== chon.id)); setEdges((ds) => ds.filter((e) => e.source !== chon.id && e.target !== chon.id)); } else setEdges((ds) => ds.filter((e) => e.id !== chon.id)); setChon(null); }} />}
      </div>
    </div>
  );
}

export default function ThietKeLuong() {
  return <ReactFlowProvider><BanVe /></ReactFlowProvider>;
}
