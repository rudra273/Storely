// Small original spot illustrations. Products share a silhouette by packaging type.
const brand = `<svg aria-hidden="true" viewBox="0 0 42 42" class="brand">
 <rect width="42" height="42" rx="13" fill="var(--sun)"/>
 <path d="M9 16 10 11h22l1 5v14a3 3 0 0 1-3 3H12a3 3 0 0 1-3-3Z" fill="#23231e"/>
 <path d="M14 29v-8h7v8zM24 21h5v5h-5z" fill="#ffe399"/>
 <path stroke="#ffcb29" stroke-width="2" fill="#23231e" d="M7 16l3-6h22l3 6v2a3.5 3.5 0 0 1-7 0 3.5 3.5 0 0 1-7 0 3.5 3.5 0 0 1-7 0 3.5 3.5 0 0 1-7 0z"/>
</svg>`
const quickArt = {
  add: `<path fill="#a1c7ff" d="M4 10 16 4l12 6v13l-12 6-12-6z"/><path fill="#d7e9ff" d="M4 10 16 4l12 6-12 7z"/><path d="M10 7l12 6v4m-6 0v12"/><circle fill="#fff" cx="25" cy="24" r="6.6"/><path d="M25 21v6m-3-3h6"/>`,
  expense: `<path fill="#c3a8ff" d="M4 12V9l19-5 2 8z"/><rect x="3" y="10" width="25" height="18" rx="4" fill="#c3a8ff"/><path d="M29 16h-7a3 3 0 0 0 0 7h7z" fill="white"/><path d="M23 19.5h.3" stroke-width="2.5"/>`,
  low: `<path d="m3 11 12-6 12 6v13l-12 6-12-6Z" fill="#ffa877"/><path d="m3 11 12 6 12-6-12-6Z" fill="#ffe0b0"/><path d="m9 8 12 6m-6 3v13M7 22l3 1.5"/><path fill="#fff" d="M22 15h8q2 0 1-2l-6-10q-1-1-2 0l-6 10q-1 2 1 2z"/><path d="M24 7v3m0 2.3v.1"/>`,
  report: `<rect x="4" y="17" width="6" height="11" rx="1.7" fill="#aff0d7"/><rect x="13" y="11" width="6" height="17" rx="1.7" fill="#6cd4ae"/><rect x="22" y="4" width="6" height="24" rx="1.7" fill="#45bd9d"/>`,
}
function pictogram(key) {
  return `<svg viewBox="0 0 34 34" width="32" height="32" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><g transform="translate(1 1)">${quickArt[key]}</g></svg>`
}
function product(p) {
  const [ink, tint, edge] = {
    rice: ['#198379', '#e1f3e9', '#b2dfbc'],
    milk: ['#2a78ce', '#e3f3ff', '#90cbfa'],
    tea: ['#c24134', '#ffe9e3', '#ffc05a'],
    flour: ['#ae3629', '#ffefdb', '#e6b05d'],
    oil: ['#ef8b12', '#fff2ce', '#efbc2f'],
    salt: ['#304c8b', '#e9f1fc', '#a5c1e6'],
    dal: ['#d96024', '#fff1d5', '#f4c039'],
    pack: ['#6951a7', '#f3ecff', '#c8afff'],
    butter: ['#2279ad', '#fff3d2', '#ffca20'],
    spice: ['#ce3b24', '#fff0e0', '#ffae27'],
  }[p.kind] || ['#35659d', '#eaf2fc', '#7e98d5']
  const body =
    p.kind === 'oil'
      ? `<path d="M18 7h8l1 5q4 2 4 6v19q0 2-3 2H16q-3 0-3-2V18q0-4 4-6Z" fill="#ffc324"/>
 <rect x="17" y="4" width="10" height="5" rx="1.5" fill="#318471"/><path d="M15 17h14v15H15z" fill="#fffaeb"/><circle cx="22" cy="24" r="5" fill="#ed8622"/><path stroke="#fff8" stroke-width="2" d="M16 15v20"/>`
      : p.kind === 'milk'
        ? `<path d="M12 13l5-6h13l3 6v25H12Z" fill="#fff"/><path fill="${edge}" d="m12 13 5-6h13l-4 6zm14 0 4-6 3 6v25h-7z"/><path d="M17 5h13v3H17zm-5 22q7-7 14 0v11H12z" fill="${ink}"/><path fill="#1655ab" d="M26 27h7v11h-7z"/><path fill="${ink}" d="M19 15q-7 8 0 8t0-8"/>`
        : `<path d="M10 6h24l-1 5 2 23-1 5H10l-1-5 2-23Z" fill="${ink}"/><path d="M10 9h24M10 36h24" stroke="#fff7" stroke-width="1.5"/><path d="M9 32Q22 21 35 29l-1 6H10Z" fill="${edge}"/><path d="M12 16Q22 11 32 16l-1 7q-9 3-18 0Z" fill="#fff8dd"/><path d="M16 18h12m-10 3h8" stroke="${ink}" stroke-width="1.7" stroke-linecap="round"/><path d="M11 10h4l-3 24H9z" fill="#fff2"/><path fill="#23181a25" d="M29 10h4l2 24h-3z"/>`
  return `<span class="product" style="background:${tint}"><svg aria-hidden="true" width="42" height="42" viewBox="0 0 44 44"><ellipse cx="22" cy="39" rx="14" ry="2.5" fill="#251b1b15"/>${body}</svg></span>`
}
const phoneStatus = `<div class="android" aria-hidden="true"><b>4:36</b>
 <svg viewBox="0 0 65 16" width="65" height="16" fill="currentColor"><path d="M1 5Q9-1 17 5L9 15Z M20 14 33 1v13z"/><rect x="40" y="2.6" width="21" height="11" rx="3" fill="none" stroke="currentColor" stroke-width="1.3"/><path d="M63 6q3 2 0 4Z"/><rect x="42" y="4.5" width="15" height="7.2" rx="1.5"/></svg></div>`

// Symmetric sound bars frame the sample transcript action.
function soundWave(reverse = false) {
  const heights = [5, 11, 22, 12, 6, 16, 32, 22, 10, 20, 39, 26, 14, 8]
  return `<svg viewBox="0 0 84 52" width="84" height="52" aria-hidden="true" fill="currentColor">
  ${(reverse ? heights.reverse() : heights).map((h, i) => `<rect x="${6 * i}" y="${26 - h / 2}" width="3.6" height="${h}" rx="2" opacity="${0.48 + h / 76}"/>`).join('')}
 </svg>`
}
