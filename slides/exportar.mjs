// Exporta presentacion.html a: presentacion.pdf (sin notas) y notas-presentador.pdf (una página por diapositiva).
// Uso: node exportar.mjs   (desde esta carpeta, después de quarto render)
import { spawn } from "node:child_process";
import { mkdtempSync, writeFileSync, readFileSync, existsSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { resolve } from "node:path";

const html = "file://" + resolve("presentacion.html");
const dir = mkdtempSync(`${tmpdir()}/chrome-`);
const chrome = spawn("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
  ["--headless", "--disable-gpu", "--remote-debugging-port=0", `--user-data-dir=${dir}`,
   "--allow-file-access-from-files", "--window-size=1280,720", "about:blank"], { stdio: "ignore" });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const portFile = `${dir}/DevToolsActivePort`;
for (let i = 0; i < 200 && !existsSync(portFile); i++) await sleep(100);
await sleep(300);
const port = readFileSync(portFile, "utf8").split("\n")[0];
const page = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find((t) => t.type === "page");
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((r) => (ws.onopen = r));
let id = 0; const pend = new Map();
ws.onmessage = (e) => { const m = JSON.parse(e.data); pend.get(m.id)?.(m); };
const send = (method, params = {}) => new Promise((r) => { pend.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
const ev = async (expression) => (await send("Runtime.evaluate", { expression, returnByValue: true, awaitPromise: true })).result?.result?.value;
const waitFor = async (expr) => { for (let i = 0; i < 300; i++) { if (await ev(expr) === true) return; await sleep(200); } throw new Error("no quedó lista: " + expr); };

try {
  await send("Emulation.setDeviceMetricsOverride", { width: 1280, height: 720, deviceScaleFactor: 2, mobile: false });
  await send("Page.navigate", { url: html });
  await waitFor("typeof Reveal !== 'undefined' && Reveal.isReady()");
  await sleep(1000);
  const n = await ev("Reveal.getTotalSlides()");
  const paginas = [];
  for (let i = 0; i < n; i++) {
    await ev(`Reveal.slide(${i})`);
    await sleep(400);
    const png = (await send("Page.captureScreenshot", { format: "png" })).result.data;
    const notas = await ev(`(Reveal.getSlides()[${i}].querySelector('aside.notes')||{}).innerHTML||''`);
    paginas.push({ png, notas });
    if (process.env.PNG_DIR) writeFileSync(`${process.env.PNG_DIR}/${i + 1}.png`, Buffer.from(png, "base64"));
  }
  const css = `@page{size:letter;margin:12mm 14mm}body{font:9.6pt/1.38 -apple-system,Helvetica,Arial,sans-serif;color:#1d1d1f}
    .p{page-break-after:always}.p:last-child{page-break-after:auto}
    .cab{font-size:8pt;color:#86868b;margin-bottom:4px}img{display:block;width:58%;margin:0 auto 8px;border:1px solid #d2d2d7}
    p{margin:5px 0}ul,ol{margin:3px 0 3px 18px;padding:0}li{margin:2px 0}strong{color:#000}`;
  const cuerpo = paginas.map((p, i) => `<div class="p"><div class="cab">Diapositiva ${i + 1} de ${n} · notas del presentador (solo para Enrique)</div><img src="data:image/png;base64,${p.png}">${p.notas}</div>`).join("");
  writeFileSync("notas-presentador.html", `<!doctype html><html lang="es"><meta charset="utf-8"><title>Notas del presentador</title><style>${css}</style><body>${cuerpo}</body></html>`);
  await send("Emulation.clearDeviceMetricsOverride");
  await send("Page.navigate", { url: "file://" + resolve("notas-presentador.html") });
  await waitFor("document.readyState === 'complete' && [...document.images].every(i => i.complete)");
  await sleep(800);
  let pdf = await send("Page.printToPDF", { printBackground: true, preferCSSPageSize: true });
  writeFileSync("notas-presentador.pdf", Buffer.from(pdf.result.data, "base64"));

  await send("Page.navigate", { url: html + "?print-pdf" });
  await waitFor(`document.querySelectorAll('.pdf-page').length === ${n} && [...document.images].every(i => i.complete)`);
  await sleep(1500);
  pdf = await send("Page.printToPDF", { printBackground: true, preferCSSPageSize: true });
  writeFileSync("presentacion.pdf", Buffer.from(pdf.result.data, "base64"));
  console.log(`${n} diapositivas; PDFs escritos`);
} finally {
  ws.close(); chrome.kill(); await sleep(500); rmSync(dir, { recursive: true, force: true });
}
