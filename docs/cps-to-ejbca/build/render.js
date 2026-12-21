// render.js <css> <body.html> <out.pdf> <date>: wrap the pandoc body with a cover and print it with Chromium.
const fs = require('fs');
const { chromium } = require('playwright');
const [css, bodyFile, out, date] = process.argv.slice(2);
const body = fs.readFileSync(bodyFile, 'utf8');
const html = `<!DOCTYPE html><html><head><meta charset="utf-8"><title>From CPS to EJBCA</title>
<style>${fs.readFileSync(css, 'utf8')}</style></head><body>
<section class="cover">
  <div class="kicker">pki-lab · practitioner guide</div>
  <h1>From CPS to EJBCA</h1>
  <div class="sub">A step-by-step order for turning a CA's Certification Practice Statement into a working EJBCA configuration, mapped to RFC 3647 sections.</div>
  <pre>National root        offline, external authority
  └─ Licensed CA     certified by the root through a CSR
       └─ Sub-CA     online issuing CA
            └─ end entities</pre>
  <div class="meta">github.com/ashutosh329/pki-lab · ${date}<br>Lab names only. Not legal or compliance advice.</div>
</section>
${body}
</body></html>`;
(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  await page.setContent(html, { waitUntil: 'networkidle' });
  await page.pdf({
    path: out, format: 'A4', printBackground: true, displayHeaderFooter: true,
    margin: { top: '20mm', bottom: '20mm', left: '18mm', right: '18mm' },
    headerTemplate: '<div></div>',
    footerTemplate: '<div style="font-family:Inter,sans-serif;font-size:7.5pt;color:#5b6675;width:100%;padding:0 18mm;display:flex;justify-content:space-between"><span>From CPS to EJBCA · pki-lab</span><span><span class="pageNumber"></span> / <span class="totalPages"></span></span></div>',
  });
  await browser.close();
})();
