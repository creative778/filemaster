import { useMemo, useRef, useState } from 'react';
import { Archive, ArrowDownToLine, ArrowRight, Check, CircleHelp, FileImage, FileText, Files, Fingerprint, Gauge, ImagePlus, Layers3, LockKeyhole, Moon, QrCode, Search, ShieldCheck, Sparkles, Sun, Type, Upload, WandSparkles, X, Zap } from 'lucide-react';
import { PDFDocument } from 'pdf-lib';
import JSZip from 'jszip';
import QRCode from 'qrcode';

type ToolId = 'image' | 'pdf' | 'text' | 'qr' | 'zip';
const tools = [
  { id: 'image' as const, name: 'Image Studio', desc: 'Compress, resize and convert images', icon: FileImage, tag: 'Popular', color: 'violet' },
  { id: 'pdf' as const, name: 'PDF Toolkit', desc: 'Merge PDF documents in seconds', icon: Files, tag: 'Essential', color: 'blue' },
  { id: 'text' as const, name: 'Text Utilities', desc: 'Clean, count and transform text', icon: Type, tag: 'Quick tool', color: 'orange' },
  { id: 'qr' as const, name: 'QR Creator', desc: 'Make crisp QR codes for anything', icon: QrCode, tag: 'Shareable', color: 'green' },
  { id: 'zip' as const, name: 'ZIP Maker', desc: 'Bundle files into one archive', icon: Archive, tag: 'Useful', color: 'pink' }
];
function saveBlob(blob: Blob, name: string) {
  const url = URL.createObjectURL(blob); const a = document.createElement('a');
  a.href = url; a.download = name; a.click(); URL.revokeObjectURL(url);
}
function App() {
  const [active, setActive] = useState<ToolId>('image');
  const [dark, setDark] = useState(true);
  const [query, setQuery] = useState('');
  const [notice, setNotice] = useState('');
  const [busy, setBusy] = useState(false);
  const [files, setFiles] = useState<File[]>([]);
  const [quality, setQuality] = useState(78);
  const [maxWidth, setMaxWidth] = useState(1600);
  const [text, setText] = useState('');
  const [qrText, setQrText] = useState('https://example.com');
  const [qrData, setQrData] = useState('');
  const inputRef = useRef<HTMLInputElement>(null);
  const filtered = useMemo(() => tools.filter(t => (t.name + t.desc).toLowerCase().includes(query.toLowerCase())), [query]);
  const current = tools.find(t => t.id === active)!;
  const chooseFiles = (list: FileList | null) => { if (list) { setFiles(Array.from(list)); setNotice(''); } };
  const runImage = async () => {
    const file = files[0]; if (!file) return setNotice('Choose an image first.');
    if (!file.type.startsWith('image/')) return setNotice('Please choose a valid image file.');
    setBusy(true);
    try {
      const bitmap = await createImageBitmap(file);
      const scale = Math.min(1, maxWidth / bitmap.width);
      const canvas = document.createElement('canvas'); canvas.width = Math.round(bitmap.width * scale); canvas.height = Math.round(bitmap.height * scale);
      const ctx = canvas.getContext('2d'); if (!ctx) throw new Error('Canvas is unavailable in this browser.');
      ctx.drawImage(bitmap, 0, 0, canvas.width, canvas.height); bitmap.close();
      const blob = await new Promise<Blob>((resolve, reject) => canvas.toBlob(b => b ? resolve(b) : reject(new Error('Image export failed.')), 'image/webp', quality / 100));
      saveBlob(blob, file.name.replace(/\.[^.]+$/, '') + '-optimized.webp');
      setNotice('Your optimized image is ready to download.');
    } catch (e) { setNotice(e instanceof Error ? e.message : 'Could not process this image.'); }
    finally { setBusy(false); }
  };
  const runPdf = async () => {
    const pdfs = files.filter(f => f.type === 'application/pdf' || f.name.toLowerCase().endsWith('.pdf'));
    if (pdfs.length < 2) return setNotice('Select at least two PDF files to merge.');
    setBusy(true);
    try {
      const merged = await PDFDocument.create();
      for (const file of pdfs) { const doc = await PDFDocument.load(await file.arrayBuffer()); const pages = await merged.copyPages(doc, doc.getPageIndices()); pages.forEach(p => merged.addPage(p)); }
      const mergedBytes = await merged.save();
      const pdfBuffer = new ArrayBuffer(mergedBytes.byteLength);
      new Uint8Array(pdfBuffer).set(mergedBytes);
      saveBlob(new Blob([pdfBuffer], { type: 'application/pdf' }), 'filemaster-merged.pdf');
      setNotice('PDFs merged successfully.');
    } catch { setNotice('Unable to merge these PDFs. Check that they are valid and not password protected.'); }
    finally { setBusy(false); }
  };
  const runZip = async () => {
    if (!files.length) return setNotice('Choose files to create your ZIP archive.');
    setBusy(true);
    try { const zip = new JSZip(); files.forEach(f => zip.file(f.name, f)); saveBlob(await zip.generateAsync({ type: 'blob', compression: 'DEFLATE' }), 'filemaster-archive.zip'); setNotice('Your ZIP archive is ready.'); }
    catch { setNotice('Could not create the archive.'); } finally { setBusy(false); }
  };
  const makeQr = async () => {
    if (!qrText.trim()) return setNotice('Enter text or a URL first.');
    try { setQrData(await QRCode.toDataURL(qrText, { width: 640, margin: 2, errorCorrectionLevel: 'H', color: { dark: '#111827', light: '#ffffff' } })); setNotice('QR code generated.'); } catch { setNotice('Could not generate QR code.'); }
  };
  const textStats = { words: text.trim() ? text.trim().split(/\s+/).length : 0, chars: text.length, lines: text ? text.split('\n').length : 0 };
  const openTool = (id: ToolId) => { setActive(id); setFiles([]); setNotice(''); setQrData(''); };
  return <div className={dark ? 'app dark' : 'app light'}>
    <aside className="sidebar">
      <a className="brand" href="#"><span className="brand-mark"><Layers3 size={22}/></span><span>file<span className="brand-accent">master</span><small>THE EVERYDAY TOOLKIT</small></span></a>
      <div className="side-label">WORKSPACE</div>
      <button className="nav-item selected"><Gauge size={17}/> Overview</button>
      <div className="side-label tools-label">YOUR TOOLS</div>
      {tools.map(t => <button key={t.id} className={'nav-item ' + (active === t.id ? 'active' : '')} onClick={() => openTool(t.id)}><t.icon size={17}/>{t.name}<ArrowRight className="nav-arrow" size={14}/></button>)}
      <div className="sidebar-bottom"><div className="privacy-card"><ShieldCheck size={20}/><b>Private by design</b><p>Your files stay on your device. No uploads. No accounts.</p></div><div className="side-foot"><span className="status-dot"/> All systems ready <span>v0.1.0</span></div></div>
    </aside>
    <main className="main">
      <header className="topbar"><div className="breadcrumb">Workspace <span>/</span> <b>{active === 'image' ? 'Overview' : current.name}</b></div><div className="top-actions"><span className="secure"><LockKeyhole size={13}/> Local processing</span><button className="icon-btn" onClick={() => setDark(!dark)} aria-label="Toggle theme">{dark ? <Sun size={18}/> : <Moon size={18}/>}</button><button className="avatar">FM</button></div></header>
      <div className="content">
        <section className="hero"><div className="hero-copy"><div className="eyebrow"><Sparkles size={14}/> YOUR DIGITAL TOOLBOX, REIMAGINED</div><h1>Make more of<br/><span>every file.</span></h1><p>Simple, powerful tools for the things you do every day. Fast by nature. Private by design.</p><div className="hero-pills"><span><ShieldCheck size={14}/> Files stay on device</span><span><Zap size={14}/> No sign-up needed</span></div></div><div className="hero-art"><div className="orb orb-one"/><div className="orb orb-two"/><div className="glass-card card-back"><FileText size={28}/><span>document.pdf</span><small>2.4 MB</small></div><div className="glass-card card-front"><ImagePlus size={30}/><b>Optimized</b><span>Ready to share</span><div className="progress"><i/></div></div><div className="spark spark-a">✦</div><div className="spark spark-b">✧</div></div></section>
        <section className="section-head"><div><div className="eyebrow muted">BUILT FOR YOUR FLOW</div><h2>What would you like to do?</h2><p>Pick a tool and get it done in a few clicks.</p></div><div className="search-box"><Search size={17}/><input value={query} onChange={e => setQuery(e.target.value)} placeholder="Find a tool..."/></div></section>
        <section className="tool-grid">{filtered.map(t => <button key={t.id} className="tool-card" onClick={() => openTool(t.id)}><div className={'tool-icon ' + t.color}><t.icon size={21}/></div><span className="tool-tag">{t.tag}</span><h3>{t.name}</h3><p>{t.desc}</p><span className="tool-link">Open tool <ArrowRight size={15}/></span></button>)}</section>
        <section className="workspace-panel"><div className="panel-head"><div><div className="eyebrow muted">QUICK WORKSPACE</div><h2>{current.name}</h2><p>{current.desc}</p></div><span className="panel-icon"><current.icon size={22}/></span></div>
          {active === 'text' ? <div className="text-work"><textarea value={text} onChange={e => setText(e.target.value)} placeholder="Paste or type your text here..."/><div className="stats"><span><b>{textStats.words}</b> words</span><span><b>{textStats.chars}</b> characters</span><span><b>{textStats.lines}</b> lines</span><button onClick={() => { navigator.clipboard?.writeText(text); setNotice('Text copied to clipboard.'); }}><Files size={15}/> Copy text</button><button onClick={() => { setText(text.trim().replace(/\s+/g, ' ')); setNotice('Extra whitespace cleaned.'); }}><WandSparkles size={15}/> Clean spaces</button></div></div> :
          active === 'qr' ? <div className="qr-work"><div className="qr-form"><label>Text or website URL</label><input value={qrText} onChange={e => setQrText(e.target.value)} placeholder="https://example.com"/><button className="primary-btn" onClick={makeQr}><QrCode size={16}/> Generate QR code</button></div>{qrData && <div className="qr-preview"><img src={qrData} alt="Generated QR code"/><button className="secondary-btn" onClick={() => saveBlob(dataUrlBlob(qrData), 'filemaster-qr.png')}><ArrowDownToLine size={15}/> Download PNG</button></div>}</div> :
          <div className="file-work"><div className="dropzone" onDragOver={e => e.preventDefault()} onDrop={e => { e.preventDefault(); setFiles(Array.from(e.dataTransfer.files)); setNotice(''); }} onClick={() => inputRef.current?.click()}><input ref={inputRef} type="file" multiple accept={active === 'image' ? 'image/*' : active === 'pdf' ? 'application/pdf' : '*/*'} onChange={e => chooseFiles(e.target.files)} hidden/><div className="upload-icon"><Upload size={22}/></div><b>Drop files here or <span>browse</span></b><p>{active === 'image' ? 'PNG, JPG, WebP · One image at a time' : active === 'pdf' ? 'Choose two or more PDF files to merge' : 'Select one or more files to bundle'}</p></div>
            {files.length > 0 && <div className="file-list">{files.map((f,i) => <div className="file-row" key={f.name + i}><FileText size={16}/><span>{f.name}</span><small>{(f.size / 1024 / 1024).toFixed(2)} MB</small><button onClick={() => setFiles(files.filter((_,n) => n !== i))} aria-label="Remove file"><X size={15}/></button></div>)}</div>}
            {active === 'image' && <div className="settings-row"><label>Quality <b>{quality}%</b><input type="range" min="25" max="95" value={quality} onChange={e => setQuality(Number(e.target.value))}/></label><label>Max width <select value={maxWidth} onChange={e => setMaxWidth(Number(e.target.value))}><option value="800">800 px</option><option value="1200">1200 px</option><option value="1600">1600 px</option><option value="2400">2400 px</option><option value="5000">Original size</option></select></label></div>}
            <button className="primary-btn run-btn" disabled={busy || !files.length} onClick={active === 'image' ? runImage : active === 'pdf' ? runPdf : runZip}>{busy ? 'Working...' : active === 'image' ? 'Optimize image' : active === 'pdf' ? 'Merge PDF files' : 'Create ZIP archive'} <ArrowRight size={16}/></button>
          </div>}
          {notice && <div className="notice"><Check size={16}/>{notice}</div>}
        </section>
        <section className="trust-strip"><div><Fingerprint size={20}/><span><b>Your privacy matters</b><small>Files are processed locally in your browser.</small></span></div><div><Gauge size={20}/><span><b>Lightweight & fast</b><small>No account or install required.</small></span></div><div><ShieldCheck size={20}/><span><b>Built with care</b><small>Clear, simple and transparent.</small></span></div></section>
        <footer><span>© 2026 FileMaster. Made for everyday productivity.</span><a href="/privacy.html">Privacy</a><span className="footer-note"><CircleHelp size={13}/> Need a tool? More coming soon.</span></footer>
      </div>
    </main>
  </div>;
}
function dataUrlBlob(data: string) { const [meta, body] = data.split(','); const binary = atob(body); const bytes = Uint8Array.from(binary, c => c.charCodeAt(0)); return new Blob([bytes], { type: meta.match(/:(.*?);/)?.[1] || 'image/png' }); }
export default App;