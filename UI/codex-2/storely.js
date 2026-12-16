;(() => {
  const root = document.getElementById('counter'),
    display = root.querySelector('#display')
  const $ = (s) => root.querySelector(s)
  const money = (x) =>
    '₹' +
    x.toLocaleString('en-IN', {
      maximumFractionDigits: 2,
      minimumFractionDigits: Number.isInteger(x) ? 0 : 2,
    })
  const esc = (v) =>
    String(v ?? '')
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
  const t = (en, hi) => (prefs.hi ? hi : en)
  // Session-only preferences and the sample ledger.
  const prefs = {
    hi: false,
    large: false,
    offline: false,
    read: false,
    upi: true,
    thanks: true,
    prefix: 'MM',
    shop: 'Mehta Mart',
  }
  const items = [
    ['Basmati rice', '1 kg', 120, 18, 'rice', 'चावल'],
    ['Toned milk', '500 ml', 30, 12, 'milk', 'दूध'],
    ['Masala tea', '250 g', 145, 3, 'tea', 'चाय'],
    ['Whole wheat atta', '5 kg', 280, 9, 'flour', 'आटा'],
    ['Sunflower oil', '1 L', 160, 4, 'oil', 'तेल'],
    ['Iodised salt', '1 kg', 28, 25, 'salt', 'नमक'],
    ['Toor dal', '1 kg', 135, 2, 'dal', 'दाल'],
    ['Butter', '100 g', 60, 15, 'butter', 'मक्खन'],
    ['Glucose biscuits', '200 g', 40, 24, 'pack', 'बिस्कुट'],
    ['Turmeric powder', '100 g', 75, 10, 'spice', 'हल्दी'],
    ['Sugar', '1 kg', 49, 0, 'rice', 'चीनी'],
  ].map(([name, unit, price, stock, kind, alias], id) => ({ name, unit, price, stock, kind, alias, id }))
  const parties = [
    '',
    'Priya Shah',
    'Rajesh Kumar',
    'Anjali Patel',
    'Vikram Singh',
    'Sri Lakshmi Balaji Tiffin & Catering Services',
    'Farah Khan',
    'Nisha Joshi',
    'Asha Distributors',
    'Ganesh Dairy',
  ].map((name, id) => ({ id, name, supplier: id >= 8, pay: id === 8 ? 3200 : id === 9 ? 780 : 0 }))
  const bills = [],
    expenses = [{ label: 'Local delivery', amount: 180 }]
  const entries = (cart) => Object.entries(cart).map(([i, n]) => ({ ...items[i], n }))
  const sum = (arr, f) => arr.reduce((s, x) => s + f(x), 0)
  const total = (cart) => sum(entries(cart), (p) => p.n * p.price)
  const issue = (party, method, cart, time = '4:36 pm', day = 0) => {
    const record = {
      id: 1041 + bills.length,
      party,
      method,
      time,
      day,
      lines: entries(cart),
      amount: total(cart),
      prefix: prefs.prefix,
      thanks: prefs.thanks,
    }
    bills.unshift(record)
    return record
  }
  // Dates are relative to Wednesday, 16 December at the sample shop.
  issue(1, '', { 3: 2, 4: 2 }, '6:25 pm', 2)
  issue(2, '', { 0: 4, 3: 1, 7: 1 }, '5:02 pm', 1)
  issue(5, 'UPI', { 3: 12, 4: 10, 0: 15, 2: 6 }, '6:12 pm', 1)
  issue(3, 'Cash', { 0: 4, 4: 2, 2: 3, 9: 1 }, '7:34 pm', 1)
  issue(0, 'Cash', { 1: 6, 2: 1, 0: 3 }, '8:45 pm', 1)
  issue(5, 'UPI', { 0: 20, 3: 8, 4: 7, 6: 6 }, '9:02 am')
  issue(6, '', { 3: 3, 0: 3, 1: 2 }, '10:12 am')
  issue(7, 'Cash', { 3: 2, 2: 3, 8: 4 }, '11:30 am')
  issue(4, 'UPI', { 0: 2, 3: 1, 4: 2 }, '12:54 pm')
  issue(0, 'Cash', { 1: 2, 8: 2 }, '1:38 pm')
  issue(3, 'UPI', { 0: 5, 4: 1, 9: 2 }, '2:05 pm')
  issue(2, '', { 3: 2, 4: 2, 0: 2, 6: 1 }, '3:12 pm')
  issue(0, 'Cash', { 1: 2, 0: 1, 8: 1 }, '3:55 pm')
  issue(1, 'UPI', { 0: 2, 3: 1, 2: 1, 7: 1 }, '4:32 pm')
  const due = (id) =>
    sum(
      bills.filter((b) => !b.method && (id === undefined || b.party === id)),
      (b) => b.amount,
    )
  const low = (p) => p.stock <= 5 && p.stock > 0
  const customer = (id) => (id ? esc(parties[id].name) : t('Walk-in customer', 'वॉक-इन ग्राहक'))
  const dayName = (d) => [t('Today', 'आज'), t('Yesterday', 'कल'), t('14 Dec', '14 दिस॰')][d]
  const match = (...values) =>
    values
      .join(' ')
      .toLowerCase()
      .includes((page.q || '').trim().toLowerCase())
  const inPeriod = (day) => bills.filter((b) => day == null || b.day === day)
  const sumBills = (arr) => sum(arr, (b) => b.amount)
  let page = { name: 'home' },
    trail = [],
    overlay = null,
    cart = {},
    buyer = 0,
    period = 0,
    toastTimer
  const links = {
    home: ['House', 'Home', 'होम'],
    items: ['Package', 'Items', 'सामान'],
    bill: ['Plus', 'New bill', 'नया बिल'],
    parties: ['UsersRound', 'Parties', 'पार्टी'],
    more: ['LayoutGrid', 'More', 'अन्य'],
  }
  const ic = (key, size = 22, w = 1.9) =>
    `<svg width="${size}" height="${size}" viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round">${strokes[key]}</svg>`
  const btn = (a, txt, c = '', attr = '') =>
    `<button type="button" class="${c}" data-do="${a}" ${attr}>${txt}</button>`
  const icon = (a, key, label, cl = '') => btn(a, ic(key, 23), 'icon ' + cl, `aria-label="${esc(label)}"`)
  const arrow = `<span class="arrow">${ic('ChevronRight', 18)}</span>`
  const primary = (a, text, ok = true) => btn(a, text, 'primary wide', ok ? '' : 'disabled')
  const ai = (a, text) => btn(a, ic('Mic', 18) + text, 'ai')
  const head = (title, right = '', back = true) =>
    `<div class="head">${back ? icon('back', 'ArrowLeft', t('Back', 'वापस')) : ''}<h1>${title}</h1>${right}</div>`
  const title = (s, right = '') => `<div class="section"><h2>${s}</h2>${right}</div>`
  const sub = (a, b = '') => `<div class="grow"><b>${a}</b>${b !== '' ? `<small>${b}</small>` : ''}</div>`
  const spot = (key, c = '') => `<span class="spot ${c}">${ic(key, 21)}</span>`
  const opt = (a, key, s, d = '', end = arrow) =>
    btn(a, (key ? spot(key) : '') + sub(s, d) + end, 'line option')
  const check = (ok) => (ok ? `<span class="green">${ic('Check')}</span>` : '')
  const toggle = (key, label, d = '') =>
    btn(
      'toggle:' + key,
      sub(label, d) + '<span class="toggle"></span>',
      'line option',
      `role="switch" aria-checked="${prefs[key]}"`,
    )
  const duo = (a, b, cl = '') => `<div class="row ${cl}"><span>${a}</span><b>${b}</b></div>`
  const empty = (s, d, a = 'clear', label = t('Show all', 'सभी देखें')) =>
    `<div class="empty">${spot('SearchX')}<h3>${s}</h3><p>${d}</p>${a ? btn(a, label, 'outline') : ''}</div>`
  const none = () =>
    empty(
      t('No matches', 'कोई परिणाम नहीं'),
      t('Try a shorter name or clear the filters.', 'छोटा नाम लिखें या फ़िल्टर हटाएँ।'),
    )
  const search = (placeholder) =>
    `<label class="find">${ic('Search', 21)}<input type="search" id="query" autocomplete="off" enterkeyhint="search" aria-label="${placeholder}" placeholder="${placeholder}" value="${esc(page.q)}">${icon('clearQ', 'X', t('Clear search', 'खोज हटाएँ'))}</label>`
  const chips = (opts) =>
    `<div class="chips">${opts.map((v, i) => btn('filter:' + i, v, 'chip', `aria-pressed="${i === (page.f || 0)}"`)).join('')}</div>`
  const field = (k, label, v = '', type = 'text', other = '') =>
    `<label class="field">${label}<input name="${k}" type="${type}" value="${esc(v)}" ${type === 'number' ? 'inputmode="numeric" min="0" max="99999" step="1"' : 'maxlength="65"'} ${other}></label>`
  const form = (html, action, label) =>
    `<form class="stack" data-action="${action}">${html}<button class="primary wide">${label}</button></form>`
  const main = (html, foot = '', nav = false) =>
    `<main>${html}</main>${foot ? `<div class="foot" aria-live="polite">${foot}</div>` : ''}${nav ? navbar() : ''}`
  function navbar() {
    return `<nav aria-label="${t('Main', 'मुख्य')}">${Object.entries(links)
      .map(([k, [iconName, en, hi]]) =>
        btn(
          'tab:' + k,
          `<span>${ic(iconName, k === 'bill' ? 29 : 23, k === 'bill' ? 2.35 : page.name === k ? 2.5 : 1.85)}${k === 'bill' && total(cart) ? '<i class="bubble">' + sum(Object.values(cart), (x) => x) + '</i>' : ''}</span>${t(en, hi)}`,
          k === 'bill' ? 'bill' : '',
          page.name === k ? 'aria-current="page"' : '',
        ),
      )
      .join('')}</nav>`
  }
  function avatar(id) {
    const pair = [
      ['#f0f2f5', '#505866'],
      ['#f0ebff', '#6745a1'],
      ['#e3f2ff', '#215f9d'],
      ['#fde7ee', '#9e3f67'],
      ['#e0f4ed', '#206a54'],
      ['#fff1d1', '#91521a'],
    ][id % 6]
    return `<span class="avatar" aria-hidden="true" style="background:${pair[0]};color:${pair[1]}">${
      id
        ? esc(
            parties[id].name
              .split(/\s+/)
              .slice(0, 2)
              .map((x) => x[0])
              .join('')
              .toUpperCase(),
          )
        : ic('ShoppingBag', 21)
    }</span>`
  }
  const badge = (b) =>
    `<span class="pill ${b.method ? 'paid' : 'unpaid'}"><i></i>${b.method ? t('Paid', 'भुगतान हुआ') : t('Unpaid', 'बाकी')}</span>`
  function receiptRow(b) {
    return btn(
      'receipt:' + b.id,
      avatar(b.party) +
        sub(customer(b.party), `#${b.id} &nbsp;·&nbsp; ${b.day ? dayName(b.day) + ' · ' : ''}${b.time}`) +
        `<span class="end"><b>${money(b.amount)}</b>${badge(b)}</span>`,
      'line',
    )
  }
  // Sales and receipt history.
  function home() {
    const batch = inPeriod(period),
      sales = sumBills(batch),
      paid = sumBills(batch.filter((b) => b.method)),
      prev = sumBills(inPeriod(period + 1))
    const change = Math.round((sales / prev - 1) * 100)
    const action = (key, a, label, count) =>
      btn(
        a,
        `<span class="tile ${key}">${pictogram(key)}${count ? `<i class="bubble" style="font-style:normal">${count}</i>` : ''}</span>${label}`,
      )
    const shortcut = `<div class="quick">
 ${action('add', 'newItem', t('Add item', 'सामान जोड़ें'))}
 ${action('expense', 'expense', t('Expense', 'खर्च'))}
 ${action('low', 'low', t('Low stock', 'कम स्टॉक'), items.filter(low).length)}
 ${action('report', 'reports', t('Reports', 'रिपोर्ट'))}</div>`
    return (
      `<div class="head">${btn('profile', brand + `<span>${esc(prefs.shop)}</span>` + ic('ChevronDown', 17), 'shop')}${icon('search', 'Search', t('Search', 'खोजें'))}${icon('alerts', 'Bell', t('Alerts', 'सूचनाएँ'), prefs.read ? '' : 'bead')}</div>` +
      main(
        `<div class="hero">
  <div class="sky ${sales >= 10000000 ? 'huge long' : sales >= 100000 ? 'long' : ''}">
   <div class="art" aria-hidden="true"></div>
   ${btn('period', (period ? t('Yesterday’s sales', 'कल की बिक्री') : t('Today’s sales', 'आज की बिक्री')) + ic('ChevronDown', 16, 2.4), 'when')}
   ${btn('sales', money(sales), 'sales')}
   <div class="trend">${period ? `${batch.length} ${t('bills issued', 'बिल')}` : `<b class="${change < 0 ? 'down' : ''}">${ic(change >= 0 ? 'TrendingUp' : 'TrendingDown', 17, 2.35)} ${Math.abs(change)}%</b>${t('vs yesterday', 'कल से')}`}</div>
  </div>
  <div class="split">${btn('paid', `<span><span class="green">${ic('CircleCheck', 16, 2.15)}</span>${t('Collected', 'प्राप्त')}${ic('ChevronRight', 14)}</span><b>${money(paid)}</b>`)}
  ${btn('unpaid', `<span><span class="orange">${ic('Clock3', 16, 2.15)}</span>${t('Pending', 'बाकी')}${ic('ChevronRight', 14)}</span><b>${money(sales - paid)}</b>`)}</div>
 </div>${shortcut}
 ${title(t('Latest bills', 'हाल के बिल'), btn('history', t('View all', 'सभी देखें') + ic('ChevronRight', 17, 2.1), 'link'))}
 <div class="bills">${bills.slice(0, 4).map(receiptRow).join('')}</div>`,
        '',
        true,
      )
    )
  }
  function historyRows() {
    const rows = inPeriod(page.day).filter(
      (b) =>
        (!page.f || !!b.method === (page.f === 1)) &&
        match(
          '#' + b.id,
          b.prefix + '-' + b.id,
          b.prefix + b.id,
          customer(b.party),
          b.method,
          money(b.amount),
        ),
    )
    if (!rows.length)
      return page.q
        ? none()
        : empty(
            t('No bills here', 'यहाँ कोई बिल नहीं'),
            t('Try a different date or payment status.', 'दूसरी तारीख या स्थिति चुनें।'),
          )
    return (
      `<div class="row pad"><small>${rows.length} ${t(rows.length === 1 ? 'bill' : 'bills', 'बिल')}</small><b>${money(sumBills(rows))}</b></div>` +
      rows.map(receiptRow).join('')
    )
  }
  function historyPage() {
    return (
      head(
        t('Bill history', 'बिल इतिहास'),
        btn(
          'period',
          ic('CalendarDays', 17) +
            (page.day == null ? t('All dates', 'सभी दिन') : dayName(page.day)) +
            ic('ChevronDown', 15),
          'outline compact',
        ),
      ) +
      main(
        search(t('Search name or bill number', 'नाम या बिल नंबर खोजें')) +
          chips([t('All bills', 'सभी बिल'), t('Paid', 'भुगतान हुआ'), t('Unpaid', 'बाकी')]) +
          results(historyRows),
      )
    )
  }
  function lines(list) {
    return `<div class="stack">${list.map((p) => `<div class="row">${sub(esc(p.name), `${p.n} × ${money(p.price)} · ${esc(p.unit)}`)}<b>${money(p.price * p.n)}</b></div>`).join('')}</div>`
  }
  function receipt() {
    const b = bills.find((x) => x.id === page.id)
    return (
      head(t('Bill', 'बिल') + ` #${b.id}`) +
      main(
        `<div class="paper">
 <div class="center">${brand}<h2 style="margin-top:9px">${esc(prefs.shop)}</h2><small>${esc(b.prefix)}-${b.id} · ${16 - b.day} Dec 2026 · ${b.time}</small></div>
 <div class="dash"></div><div class="row">${sub(customer(b.party))}${badge(b)}</div><div class="dash"></div>
 ${lines(b.lines)}<div class="dash"></div>
 <div class="row"><h2>${t('Total', 'कुल')}</h2><h2>${money(b.amount)}</h2></div>
 <div class="row pad"><small>${b.method ? t('Paid by', 'भुगतान') : t('Balance due', 'बकाया')}</small><b class="${b.method ? 'green' : 'orange'}">${b.method || money(b.amount)}</b></div>
 ${b.thanks ? `<p class="center">${t('Thank you for shopping with us!', 'खरीदारी के लिए धन्यवाद!')}</p>` : ''}</div>
 `,
        b.method
          ? btn('print', ic('Printer', 19) + t('Print', 'प्रिंट करें'), 'outline') +
              primary('share', ic('Share2', 19) + t('Share', 'शेयर करें'))
          : icon('print', 'Printer', t('Print', 'प्रिंट करें')) +
              icon('share', 'Share2', t('Share', 'शेयर करें')) +
              primary('collect', t('Collect', 'प्राप्त करें') + ' ' + money(b.amount)),
      )
    )
  }

  const results = (fn) => `<div id="results">${fn()}</div>`
  const itemName = (p) => esc(p.name)
  const stock = (p) => (!p.stock ? t('Out of stock', 'स्टॉक खत्म') : p.stock + ' ' + t('left', 'बाकी'))
  // Catalog, restocking and draft review.
  function itemRows() {
    const list = items.filter(
      (p) => (!page.f || (page.f === 1 ? low(p) : !p.stock)) && match(p.name, p.alias || '', p.unit),
    )
    return (
      list
        .map((p) =>
          btn(
            'item:' + p.id,
            product(p) +
              sub(itemName(p), `${esc(p.unit)} · ${money(p.price)}`) +
              `<span class="end"><span class="${p.stock <= 5 ? 'pill unpaid' : 'meta'}">${stock(p)}</span></span>` +
              arrow,
            'line',
          ),
        )
        .join('') ||
      (page.q
        ? none()
        : empty(
            t('All stocked up', 'स्टॉक पूरा है'),
            t('No items need attention here.', 'कोई सामान कम नहीं है।'),
          ))
    )
  }
  function inventory() {
    return (
      head(
        t('Items', 'सामान'),
        btn('newItem', ic('Plus', 19) + t('Add item', 'जोड़ें'), 'primary compact'),
        false,
      ) +
      main(
        search(t('Search items', 'सामान खोजें')) +
          chips([
            t('All', 'सभी') + ' ' + items.length,
            t('Low stock', 'कम स्टॉक') + ' ' + items.filter(low).length,
            t('Out of stock', 'खत्म') + ' ' + items.filter((p) => !p.stock).length,
          ]) +
          btn(
            'photo',
            spot('ScanText', 'lavender') +
              sub(
                t('Add from photo', 'फ़ोटो से जोड़ें'),
                t('Storely AI · Preview', 'Storely AI · पूर्वावलोकन'),
              ) +
              arrow,
            'choice row lavender',
          ) +
          (page.f === 1 ? `<p class="space">${t('Items with 1–5 packs left', '1–5 पैक शेष')}</p>` : '') +
          results(itemRows),
        '',
        true,
      )
    )
  }
  function itemSheet() {
    const p = items[overlay.id]
    return (
      `<div class="row">${product(p)}${sub(itemName(p), esc(p.unit) + ' · ' + money(p.price))}<b>${stock(p)}</b></div>
 <div class="dash"></div>` +
      form(
        field('qty', t('Packs received', 'प्राप्त पैक'), 1, 'number', 'required'),
        'restock',
        t('Add to stock', 'स्टॉक में जोड़ें'),
      ) +
      btn('editItem', ic('Pencil', 17) + t('Edit item', 'सामान बदलें'), 'link wide')
    )
  }
  function itemEditor() {
    const p = page.data
    return (
      head(
        page.ai
          ? t('Review item', 'सामान जाँचें')
          : p.id != null
            ? t('Edit item', 'सामान बदलें')
            : t('Add item', 'सामान जोड़ें'),
      ) +
      main(
        (page.ai
          ? `<div class="box lavender">${sub(ic('Sparkles', 20) + t('AI preview', 'AI पूर्वावलोकन'), t('Check the pack size and selling price before adding stock.', 'पैक और मूल्य जाँचें।'))}</div>`
          : p.id == null
            ? `<div class="space">${btn('photo', ic('Camera', 20) + t('Add from photo · AI preview', 'फ़ोटो से जोड़ें · AI पूर्वावलोकन'), 'ai wide')}</div>`
            : '') +
          form(
            field('name', t('Item name', 'सामान का नाम'), p.name, 'text', 'required') +
              field(
                'unit',
                t('Pack size', 'पैक का आकार'),
                p.unit,
                'text',
                'required placeholder="e.g. 1 kg"',
              ) +
              `<div class="half">${field('price', t('Sale price (₹)', 'मूल्य (₹)'), p.price, 'number', 'required')}${field('stock', t('Packs in stock', 'स्टॉक में पैक'), p.stock, 'number', 'required')}</div>`,
            'saveItem',
            p.id != null ? t('Save changes', 'सहेजें') : t('Add to inventory', 'स्टॉक में जोड़ें'),
          ) +
          (page.ai ? btn('discard', t('Discard draft', 'ड्राफ़्ट हटाएँ'), 'link wide orange') : ''),
      )
    )
  }
  function photo() {
    return (
      head(t('Add from photo', 'फ़ोटो से जोड़ें')) +
      main(
        `<div class="box lavender center">
 <div class="row">${ic('Sparkles', 19)}<b>Storely AI · ${t('Preview', 'पूर्वावलोकन')}</b></div>
 <div class="receipt-sample space"><h3>Gupta Wholesale</h3><div class="dash" style="margin:2px 0"></div><div class="row">${product({ kind: 'dal' })}${sub('Moong dal', '1 kg × 12')}</div><small>MRP ₹150 / pack</small></div></div>
 ${title(t('Try a sample photo', 'नमूना फ़ोटो आज़माएँ'))}<p>${t('Use this supplier slip to draft a new item. No camera or files are accessed.', 'इस पर्ची से नया सामान बनाएँ। कैमरा या फ़ाइल इस्तेमाल नहीं होगी।')}</p>`,
        primary('scanPhoto', ic('ScanText', 21) + t('Preview item draft', 'ड्राफ़्ट देखें')),
      )
    )
  }
  // The live basket and AI draft always use separate quantity maps.
  function step(p, basket) {
    return `<span class="step">${btn('minus:' + p.id, ic('Minus', 18), '', `aria-label="Remove one ${itemName(p)}"`)}<strong>${basket[p.id]}</strong>${btn('plus:' + p.id, ic('Plus', 18), '', `aria-label="Add one ${itemName(p)}" ${basket[p.id] >= p.stock ? 'disabled' : ''}`)}</span>`
  }
  function saleRows() {
    const list = items.filter((p) => match(p.name, p.unit, p.alias || ''))
    return (
      `${title(page.q ? t('Results', 'परिणाम') : t('All items', 'सभी सामान'), total(cart) ? btn('resetCart', t('Clear bill', 'बिल हटाएँ'), 'link orange') : '')}` +
      (list
        .map(
          (p) =>
            `<div class="line">${product(p)}${sub(itemName(p), money(p.price) + ' · ' + esc(p.unit))}${!p.stock ? `<small>${stock(p)}</small>` : cart[p.id] ? step(p, cart) : btn('plus:' + p.id, ic('Plus', 21, 2.1), 'unit', `aria-label="Add ${itemName(p)}"`)}</div>`,
        )
        .join('') || none())
    )
  }
  const reviewButton = () =>
    primary(
      'review',
      total(cart)
        ? `<span class="grow">${sum(Object.values(cart), (x) => x)} ${t('pcs', 'पैक')} · ${money(total(cart))}</span>${t('Review bill', 'बिल जाँचें')}${ic('ArrowRight', 20)}`
        : t('Choose items to review', 'सामान चुनें'),
      !!total(cart),
    )
  function editor() {
    return (
      head(t('New bill', 'नया बिल'), ai('voice', t('AI preview', 'AI पूर्वावलोकन'))) +
      main(
        btn(
          'buyers',
          avatar(buyer) +
            sub(customer(buyer), t('Bill', 'बिल') + ` #${1041 + bills.length} · ${dayName(0)}`) +
            ic('ChevronDown', 18),
          'choice row space',
        ) +
          search(t('Search items, e.g. rice', 'सामान खोजें, जैसे चावल')) +
          results(saleRows),
        reviewButton(),
      )
    )
  }
  const payment = (method, credit = false) =>
    `<div class="chips">${['Cash', ...(prefs.upi ? ['UPI'] : []), ...(credit ? ['Unpaid'] : [])].map((x) => btn('method:' + x, ic(x === 'Cash' ? 'Banknote' : x === 'UPI' ? 'QrCode' : 'Clock3', 18) + (x === 'Cash' ? t('Cash', 'नकद') : x === 'Unpaid' ? t('Unpaid', 'बाकी') : x), 'chip', `aria-pressed="${method === x}"`)).join('')}</div>`
  function review() {
    return (
      head(t('Review bill', 'बिल जाँचें')) +
      main(
        btn('buyers', avatar(buyer) + sub(customer(buyer)) + ic('ChevronDown', 18), 'choice row space') +
          title(t('Items', 'सामान'), btn('back', ic('Pencil', 16) + t('Edit', 'बदलें'), 'link')) +
          lines(entries(cart)) +
          `<div class="dash"></div><div class="row"><h2>${t('Total', 'कुल')}</h2><div class="money">${money(total(cart))}</div></div>` +
          title(t('Payment', 'भुगतान')) +
          payment(page.method, true) +
          (page.method === 'Unpaid' && !buyer
            ? `<p class="orange">${t('Choose a customer to track this balance.', 'बकाया के लिए ग्राहक चुनें।')}</p>`
            : ''),
        page.method === 'Unpaid' && !buyer
          ? primary('buyers', t('Choose customer', 'ग्राहक चुनें'))
          : primary('finish', t('Save bill', 'बिल सहेजें') + ' · ' + money(total(cart))),
      )
    )
  }

  function voice() {
    return (
      head(t('Draft a bill', 'बिल बनाएँ')) +
      main(
        `<div class="box lavender audio-preview">
    <div class="summary-label">${ic('Sparkles', 18)}<h3>Storely AI · ${t('Preview', 'पूर्वावलोकन')}</h3></div>
    ${btn(
      'sample',
      `<span class="wave">${soundWave()}<span class="microphone">${ic('Mic', 31, 2.15)}</span>${soundWave(true)}</span>
    <span>${t('Use sample voice', 'आवाज़ का नमूना')}</span>`,
      'wide listen',
    )}
    <p>${t('Simulated transcript · No recording', 'नमूना · रिकॉर्डिंग नहीं होगी')}</p>
   </div>
   <label class="field space">${t('Type or edit the order', 'ऑर्डर लिखें या बदलें')}<textarea name="text" rows="4" placeholder="${t('2 rice, 1 tea', '2 चावल, 1 चाय')}">${esc(page.text)}</textarea></label>
   <p>${t('Separate items with a comma or a new line. Check the matches before adding them to the bill.', 'सामान अल्पविराम से अलग करें या अलग पंक्ति में लिखें। बिल में जोड़ने से पहले जाँचें।')}</p>`,
        primary('parse', ic('Sparkles', 19) + t('Preview draft', 'ड्राफ़्ट देखें')),
      )
    )
  }
  function draft() {
    const list = entries(page.data)
    return (
      head(t('Review AI draft', 'AI ड्राफ़्ट जाँचें')) +
      main(
        `<div class="box lavender">${sub(t('AI preview', 'AI पूर्वावलोकन'), t('Check quantities before adding these items to the open bill.', 'मात्रा जाँचने के बाद ही बिल में जुड़ेगी।'))}</div>` +
          (page.missed
            ? `<p class="orange">${t('Check unmatched items', 'ये सामान नहीं मिले')} · ${esc(page.missed)}</p>`
            : '') +
          list
            .map(
              (p) =>
                `<div class="line">${product(p)}${sub(itemName(p), money(p.price * p.n))}${step(p, page.data)}</div>`,
            )
            .join('') +
          duo(t('Draft total', 'ड्राफ़्ट का कुल'), money(total(page.data)), 'pad rule') +
          btn('back', ic('Pencil', 17) + t('Edit text', 'विवरण बदलें'), 'link wide'),
        btn('discard', t('Discard', 'हटाएँ'), 'outline') +
          primary('apply', t('Add to bill', 'बिल में जोड़ें'), list.length > 0),
      )
    )
  }
  function parseText() {
    const data = {},
      missed = []
    for (const raw of (page.text || '').split(/[,\u000a]+/).filter((x) => x.trim())) {
      const query = raw
        .trim()
        .toLowerCase()
        .replace(/[०-९]/g, (c) => c.charCodeAt(0) - 2406)
      const name = query.replace(/^\d+\s*x?\s*|\s*x?\s*\d+$/g, '').trim()
      const list = items.filter((p) => name && (p.name.toLowerCase().includes(name) || p.alias === name))
      const qty = Number(query.match(/^\d+|\d+$/)?.[0] || 1),
        p = list[0]
      if (list.length !== 1 || !qty || qty + (data[p.id] || 0) + (cart[p.id] || 0) > p.stock)
        missed.push(raw)
      else data[p.id] = (data[p.id] || 0) + qty
    }
    if (!total(data))
      return toast(t('No available match. Try “2 rice, 1 tea”.', 'उपलब्ध नहीं। “2 चावल, 1 चाय” आज़माएँ।'))
    go('draft', { data, missed: missed.join(', ') })
  }
  // Party balances derive from the same receipts as Home.
  function partyRow(p, select = false) {
    const balance = p.supplier ? p.pay : due(p.id)
    return btn(
      (select ? 'choose:' : 'party:') + p.id,
      avatar(p.id) +
        sub(customer(p.id), p.supplier ? t('Supplier', 'सप्लायर') : t('Customer', 'ग्राहक')) +
        (select
          ? check(buyer === p.id)
          : `<span class="end"><b>${money(balance)}</b><small class="${balance ? 'orange' : 'green'}">${!balance ? t('Settled', 'चुकता') : p.supplier ? t('To pay', 'देना है') : t('To collect', 'लेना है')}</small></span>`),
      'line',
    )
  }
  function partyRows() {
    return (
      parties
        .filter(
          (p) =>
            p.id &&
            match(p.name) &&
            (!page.f || (page.f === 1 ? !p.supplier : page.f === 2 ? p.supplier : due(p.id))),
        )
        .map((p) => partyRow(p))
        .join('') || none()
    )
  }
  function people() {
    return (
      head(
        t('Parties', 'पार्टी'),
        btn('newParty', ic('Plus', 19) + t('Add party', 'पार्टी जोड़ें'), 'primary compact'),
        false,
      ) +
      main(
        `<div class="half space">
 ${btn('filter:3', `<small>${t('To collect', 'लेना है')} ↙</small><b class="green">${money(due())}</b>`, 'box')} 
 ${btn('filter:2', `<small>${t('To pay', 'देना है')} ↗</small><b class="orange">${money(sum(parties, (p) => p.pay))}</b>`, 'box')}</div>` +
          search(t('Search parties', 'पार्टी खोजें')) +
          chips([
            t('All', 'सभी'),
            t('Customers', 'ग्राहक'),
            t('Suppliers', 'सप्लायर'),
            t('Dues', 'बकाया'),
          ]) +
          results(partyRows),
        '',
        true,
      )
    )
  }
  function partyDetails() {
    const p = parties[page.id],
      balance = p.supplier ? p.pay : due(p.id)
    const list = bills.filter((b) => b.party === p.id)
    return (
      head(p.supplier ? t('Supplier', 'सप्लायर') : t('Customer', 'ग्राहक')) +
      main(
        `<div class="row pad">${avatar(p.id)}<div class="grow"><h2>${customer(p.id)}</h2></div></div>
 <div class="box butter"><small>${p.supplier ? t('To pay', 'देना है') : t('To collect', 'लेना है')}</small><div class="money">${money(balance)}</div></div>` +
          (p.supplier
            ? duo(t('Opening balance', 'शुरुआती शेष'), money(balance), 'pad')
            : title(t('Bill history', 'बिल इतिहास')) +
              (list.map(receiptRow).join('') || `<p>${t('No bills yet', 'अभी कोई बिल नहीं')}</p>`)),
        !p.supplier ? primary('billParty', ic('Plus') + t('Bill this customer', 'बिल बनाएँ')) : '',
      )
    )
  }
  function more() {
    return (
      head(t('More', 'अन्य'), '', false) +
      main(
        btn(
          'profile',
          brand + sub(esc(prefs.shop), t('Business profile', 'दुकान की जानकारी')) + arrow,
          'row choice butter',
        ) +
          title(t('Business', 'व्यवसाय')) +
          opt(
            'settings',
            'ReceiptText',
            t('Bill settings', 'बिल सेटिंग्स'),
            t('Numbering, payment & footer', 'क्रमांक, भुगतान और संदेश'),
          ) +
          opt('history', 'History', t('Bill history', 'बिल इतिहास')) +
          opt('reports', 'ChartColumnBig', t('Reports', 'रिपोर्ट')) +
          opt('expense', 'Wallet', t('Expenses', 'खर्च')) +
          title(t('Preferences', 'पसंद')) +
          opt('language', 'Languages', 'Language · भाषा', t('English', 'हिन्दी')) +
          toggle('large', t('Larger text', 'बड़े अक्षर')) +
          toggle(
            'offline',
            t('Offline preview', 'ऑफ़लाइन पूर्वावलोकन'),
            t('Local demo · No data is sent', 'स्थानीय डेमो · कोई डेटा नहीं भेजा जाता'),
          ),
        '',
        true,
      )
    )
  }
  function settings() {
    return (
      head(t('Bill settings', 'बिल सेटिंग्स')) +
      main(
        `<div class="box butter previewBill"><small>${t('Next bill', 'अगला बिल')}</small><div class="money">${esc(prefs.prefix)}-${1041 + bills.length}</div></div>` +
          opt('prefix', 'Tag', t('Bill prefix', 'बिल उपसर्ग'), esc(prefs.prefix)) +
          toggle(
            'upi',
            t('Offer UPI', 'UPI दिखाएँ'),
            t('Show UPI as a payment option', 'भुगतान में UPI विकल्प'),
          ) +
          toggle(
            'thanks',
            t('Receipt footer', 'बिल संदेश'),
            t('Thank you for shopping with us!', 'खरीदारी के लिए धन्यवाद!'),
          ),
      )
    )
  }
  function reports() {
    const batch = inPeriod(period),
      paid = batch.filter((b) => b.method)
    const parts = [
      ['Cash', '#16846a'],
      ['UPI', '#6656b5'],
      ['', '#e68134'],
    ].map(([label, color]) => ({
      label: label || t('Pending', 'बाकी'),
      color,
      value: sumBills(batch.filter((b) => b.method === label)),
    }))
    return (
      head(
        t('Reports', 'रिपोर्ट'),
        btn('period', dayName(period) + ic('ChevronDown', 16), 'outline compact'),
      ) +
      main(
        `<div class="box butter"><small>${t('Sales', 'बिक्री')} · ${batch.length} ${t('bills', 'बिल')}</small><div class="money">${money(sumBills(batch))}</div></div>` +
          opt('paid', 'CircleCheck', t('Collected', 'प्राप्त'), money(sumBills(paid))) +
          opt('unpaid', 'Clock3', t('Pending', 'बाकी'), money(sumBills(batch) - sumBills(paid))) +
          title(t('Sales by payment status', 'भुगतान का विवरण')) +
          `<div class="bar" aria-hidden="true">${parts.map((x) => `<span style="background:${x.color};flex:${x.value}"></span>`).join('')}</div><div class="stack box">${parts.map((x) => duo(`<i class="legend" style="background:${x.color}"></i>${x.label}`, money(x.value))).join('')}</div>` +
          (!period
            ? opt('expense', 'Wallet', t('Expenses', 'खर्च'), money(sum(expenses, (x) => x.amount)))
            : '') +
          opt('sales', 'History', t('See bills', 'बिल देखें')),
      )
    )
  }
  function globalRows() {
    if (!page.q)
      return (
        opt('history', 'History', t('Bill history', 'बिल इतिहास')) +
        opt('low', 'Boxes', t('Low stock', 'कम स्टॉक')) +
        opt('settings', 'ReceiptText', t('Bill settings', 'बिल सेटिंग्स'))
      )
    const matched = bills.filter((b) => match('#' + b.id, customer(b.party)))
    const stocks = items.filter((p) => match(p.name, p.alias))
    return (
      (stocks.length ? title(t('Items', 'सामान')) + itemRows() : '') +
        (parties.some((p) => p.id && match(p.name)) ? title(t('Parties', 'पार्टी')) + partyRows() : '') +
        (matched.length ? title(t('Bills', 'बिल')) + matched.map(receiptRow).join('') : '') || none()
    )
  }
  const findAll = () =>
    head(t('Search', 'खोजें')) +
    main(search(t('Items, parties or bill number', 'सामान, पार्टी या बिल नंबर')) + results(globalRows))

  // Transient choices appear above their originating page.
  function sheet() {
    const { key } = overlay
    let label, html
    switch (key) {
      case 'period':
        label = t('Sales period', 'बिक्री का समय')
        html = (page.name === 'history' ? [null, 0, 1, 2] : [0, 1])
          .map((d) =>
            opt(
              'day:' + d,
              'CalendarDays',
              d == null ? t('All dates', 'सभी दिन') : dayName(d),
              '',
              check((page.name === 'history' ? (page.day ?? null) : period) === d),
            ),
          )
          .join('')
        break
      case 'alerts':
        label = t('Alerts', 'सूचनाएँ')
        html =
          opt(
            'low',
            'Boxes',
            t('Low stock', 'कम स्टॉक'),
            items.filter(low).length + ' ' + t('items', 'सामान'),
          ) +
          opt(
            'out',
            'PackageOpen',
            t('Out of stock', 'स्टॉक खत्म'),
            items.filter((p) => !p.stock).length + ' ' + t('items', 'सामान'),
          ) +
          opt('dues', 'Clock3', t('All customer dues', 'सभी बकाया'), money(due()))
        break
      case 'item':
        label = t('Stock details', 'स्टॉक विवरण')
        html = itemSheet()
        break
      case 'buyers':
        label = t('Choose customer', 'ग्राहक चुनें')
        html =
          btn('choose:0', avatar(0) + sub(customer(0)) + check(!buyer), 'line') +
          parties
            .filter((p) => p.id && !p.supplier)
            .map((p) => partyRow(p, true))
            .join('')
        break
      case 'newParty':
        label = t('Add party', 'पार्टी जोड़ें')
        html = form(
          field('name', t('Name', 'नाम'), '', 'text', 'required') +
            `<label class="field">${t('Type', 'प्रकार')}<select name="type"><option value="buyer">${t('Customer', 'ग्राहक')}</option><option value="seller">${t('Supplier', 'सप्लायर')}</option></select></label>`,
          'createParty',
          label,
        )
        break
      case 'language':
        label = 'Language · भाषा'
        html =
          opt('lang:en', null, 'English', '', check(!prefs.hi)) +
          opt('lang:hi', null, 'हिन्दी', '', check(prefs.hi))
        break
      case 'prefix':
      case 'profile':
        label =
          key === 'prefix' ? t('Bill prefix', 'बिल उपसर्ग') : t('Business profile', 'दुकान की जानकारी')
        html = form(
          (key === 'profile'
            ? `<div class="row box butter">${brand}${sub('Storely', t('Mehta family · Pune', 'मेहता परिवार · पुणे'))}</div>`
            : '') +
            field(
              'name',
              key === 'prefix' ? label : t('Shop name', 'दुकान का नाम'),
              key === 'prefix' ? prefs.prefix : prefs.shop,
              'text',
              'required',
            ),
          'profileSave',
          t('Save', 'सहेजें'),
        )
        break
      case 'expense':
        label = t('Today’s expenses', 'आज का खर्च')
        html =
          `<div class="stack box">${expenses.map((x) => duo(esc(x.label), money(x.amount))).join('')}${duo(t('Total', 'कुल'), money(sum(expenses, (x) => x.amount)), 'rule pad')}</div>` +
          form(
            field('name', t('Expense name', 'खर्च का नाम'), '', 'text', 'required') +
              field('amount', t('Amount (₹)', 'राशि (₹)'), '', 'number', 'required'),
            'addExpense',
            t('Add expense', 'खर्च जोड़ें'),
          )
        break
      case 'collect':
        const b = bills.find((x) => x.id === page.id)
        label = t('Record payment', 'भुगतान दर्ज करें')
        html = `<div class="box">${sub(customer(b.party), '#' + b.id)}<div class="money">${money(b.amount)}</div></div>${payment(overlay.method)}${primary('settle', t('Confirm payment', 'भुगतान की पुष्टि करें'))}`
        break
      case 'resetCart':
        label = t('Clear this bill?', 'बिल हटाएँ?')
        html = `<div class="half">${btn('back', t('Keep', 'रखें'), 'outline')}${primary('wipe', t('Clear bill', 'बिल हटाएँ'))}</div>`
        break
      case 'share':
      case 'print':
        label =
          key === 'share'
            ? t('Share preview', 'शेयर पूर्वावलोकन')
            : t('Print preview', 'प्रिंट पूर्वावलोकन')
        html =
          `<div class="box">${sub(esc(prefs.shop) + ' · #' + page.id, money(bills.find((x) => x.id === page.id).amount))}</div><p class="space">${t('Demo only. Nothing will be sent or printed.', 'डेमो में कुछ भी साझा या प्रिंट नहीं होगा।')}</p>` +
          primary('back', t('Done', 'हो गया'))
        break
    }
    return `<div class="veil"><div role="dialog" aria-modal="true" aria-label="${label}" class="sheet">${title(label, icon('back', 'X', t('Close', 'बंद करें')))}${html}</div></div>`
  }
  // Navigation, rendering and local actions.
  const pages = {
    home,
    items: inventory,
    bill: editor,
    parties: people,
    more,
    receipt,
    history: historyPage,
    review,
    reports,
    settings,
    party: partyDetails,
    itemEdit: itemEditor,
    photo,
    voice,
    draft,
    search: findAll,
  }
  const rows = {
    bill: saleRows,
    items: itemRows,
    history: historyRows,
    parties: partyRows,
    search: globalRows,
  }
  const activeCart = () => (page.name === 'draft' ? page.data : cart)
  function toast(text) {
    clearTimeout(toastTimer)
    $('.toast').textContent = text
    toastTimer = setTimeout(() => ($('.toast').textContent = ''), 2600)
  }
  function render(animate = false) {
    const top = page.scroll || 0
    if (guarded && !overlay && !trail.length && page.name === 'home') {
      guarded = false
      history.back()
    }
    $('.toast').textContent = ''
    display.lang = prefs.hi ? 'hi' : 'en'
    root.classList.toggle('large', prefs.large)
    root.style.setProperty('--scale', prefs.large ? 1.25 : 1)
    display.innerHTML =
      phoneStatus +
      `<div class="screen ${animate ? 'refresh' : ''}" ${overlay ? 'inert' : ''}>` +
      (prefs.offline
        ? `<small class="row butter" style="padding:5px 18px;justify-content:center">${ic('WifiOff', 15)}${t('Offline · Local session', 'ऑफ़लाइन · स्थानीय सत्र')}</small>`
        : '') +
      pages[page.name]() +
      '</div><div class="gesture"></div>' +
      (overlay ? sheet() : '')
    $('main').scrollTop = top
    if (overlay) $('.sheet button')?.focus({ preventScroll: true })
  }
  const standalone = !!document.querySelector('link[href="storely.css"]') && window === window.top
  let guarded = false
  function pushBack() {
    if (standalone && !guarded)
      try {
        history.pushState({ counter: true }, '')
        guarded = true
      } catch {}
  }
  const remember = () => (page.scroll = $('main').scrollTop)
  function go(name, props = {}) {
    remember()
    if (!overlay) pushBack()
    overlay = null
    trail.push(page)
    page = { name, ...props }
    render(true)
  }
  function back() {
    if (overlay) overlay = null
    else if (trail.length) page = trail.pop()
    else if (page.name !== 'home') page = { name: 'home' }
    render(true)
  }
  function openSheet(key, id) {
    remember()
    if (!overlay) pushBack()
    overlay = { key, id, method: 'Cash' }
    render()
  }
  function update() {
    remember()
    render()
  }
  function leaveDraft() {
    while (['photo', 'voice', 'itemEdit'].includes(trail.at(-1)?.name)) trail.pop()
    page = trail.pop() || { name: 'home' }
    render(true)
  }
  function changeQty(id, n) {
    const basket = activeCart(),
      q = (basket[id] || 0) + n
    if (q + (basket === cart ? 0 : cart[id] || 0) > items[id].stock)
      return toast(t('No more stock', 'स्टॉक कम है'))
    if (q <= 0) delete basket[id]
    else basket[id] = q
    if (page.name === 'bill') {
      $('#results').innerHTML = saleRows()
      $('.foot').innerHTML = reviewButton()
    } else update()
  }
  function handle(action) {
    const [name, k] = action.split(':'),
      id = Number(k)
    switch (name) {
      case 'tab':
        if (k === page.name) {
          $('main').scrollTop = 0
          return
        }
        if (k === 'bill') return go('bill')
        if (page.name === 'home' && k !== 'home') pushBack()
        trail = k === 'home' ? [] : [{ name: 'home' }]
        page = { name: k }
        return render(true)
      case 'back':
        return back()
      case 'clearQ':
        page.q = ''
        $('#query').value = ''
        $('#results').innerHTML = rows[page.name]()
        $('#query').focus()
        return
      case 'clear':
        page.q = ''
        page.f = 0
        page.day = null
        page.scroll = 0
        return render()
      case 'filter':
        page.f = id
        page.scroll = 0
        return render()
      case 'period':
      case 'language':
      case 'buyers':
      case 'item':
      case 'collect':
      case 'expense':
      case 'profile':
      case 'prefix':
      case 'newParty':
      case 'resetCart':
      case 'print':
      case 'share':
        return openSheet(name, id)
      case 'alerts':
        prefs.read = true
        return openSheet('alerts')
      case 'day':
        if (page.name === 'history') page.day = k === 'null' ? null : id
        else period = id
        return back()
      case 'lang':
        prefs.hi = k === 'hi'
        return back()
      case 'toggle':
        prefs[k] = !prefs[k]
        return update()
      case 'low':
      case 'out':
        return go('items', { f: name === 'low' ? 1 : 2 })
      case 'dues':
        return go('parties', { f: 3 })
      case 'receipt':
      case 'party':
        return go(name, { id })
      case 'history':
      case 'reports':
      case 'search':
      case 'settings':
      case 'photo':
      case 'voice':
        return go(name)
      case 'paid':
      case 'unpaid':
      case 'sales':
        return go('history', { day: period, f: { paid: 1, unpaid: 2, sales: 0 }[name] })
      case 'editItem':
        return go('itemEdit', { data: { ...items[overlay.id] } })
      case 'newItem':
        return go('itemEdit', { data: { stock: 0 } })
      case 'scanPhoto':
        return go('itemEdit', {
          ai: true,
          data: { name: 'Moong dal', unit: '1 kg', price: 150, stock: 12, kind: 'dal' },
        })
      case 'sample':
        page.text = t('2 rice, 1 tea', '2 चावल, 1 चाय')
        return update()
      case 'parse':
        return parseText()
      case 'apply':
        for (const [i, n] of Object.entries(page.data)) cart[i] = (cart[i] || 0) + n
        leaveDraft()
        page.q = ''
        render()
        return toast(t('Items added to bill', 'सामान जुड़ा'))
      case 'discard':
        if (page.ai && trail.at(-2)?.name === 'itemEdit') {
          trail.pop()
          back()
        } else leaveDraft()
        return toast(t('Draft discarded', 'ड्राफ़्ट हटाया'))
      case 'billParty':
        buyer = page.id
        return go('bill')
      case 'choose':
        buyer = id
        return back()
      case 'wipe':
        cart = {}
        buyer = 0
        return back()
      case 'plus':
      case 'minus':
        return changeQty(id, name === 'plus' ? 1 : -1)
      case 'review':
        return go('review', { method: 'Cash' })
      case 'method':
        ;(overlay || page).method = k
        return update()
      case 'finish':
        if (entries(cart).some((p) => p.n > p.stock))
          return toast(t('Check available stock', 'स्टॉक जाँचें'))
        const b = issue(buyer, page.method === 'Unpaid' ? '' : page.method, cart)
        for (const p of b.lines) items[p.id].stock -= p.n
        cart = {}
        buyer = 0
        period = 0
        trail = [{ name: 'home' }]
        page = { name: 'receipt', id: b.id }
        render(true)
        return toast(t('Bill saved', 'बिल सहेजा'))
      case 'settle':
        bills.find((x) => x.id === page.id).method = overlay.method
        overlay = null
        render()
        return toast(t('Payment recorded', 'भुगतान दर्ज हुआ'))
    }
  }
  root.addEventListener('click', (e) => {
    const b = e.target.closest('[data-do]')
    if (b && !b.disabled) handle(b.dataset.do)
    else if (e.target.matches('.veil')) back()
  })
  root.addEventListener('input', (e) => {
    if (e.target.id === 'query') {
      page.q = e.target.value
      $('#results').innerHTML = rows[page.name]()
    }
    if (e.target.name === 'text') page.text = e.target.value
    if (page.name === 'itemEdit' && e.target.name) page.data[e.target.name] = e.target.value
  })
  root.addEventListener('submit', (e) => {
    e.preventDefault()
    const data = Object.fromEntries(new FormData(e.target))
    const name = data.name?.trim()
    if ('name' in data && !name) return toast(t('Enter a name', 'नाम लिखें'))
    switch (e.target.dataset.action) {
      case 'saveItem':
        if (!data.unit.trim() || +data.price <= 0)
          return toast(t('Check pack size and price', 'पैक और मूल्य जाँचें'))
        const p = page.data
        if (
          items.some(
            (x) =>
              x.id !== p.id && x.name.toLowerCase() === name.toLowerCase() && x.unit === data.unit.trim(),
          )
        )
          return toast(t('This item already exists', 'सामान पहले से मौजूद है'))
        if (+data.stock < (cart[p.id] || 0))
          return toast(t('Check quantities on the open bill', 'खुले बिल की मात्रा जाँचें'))
        items[p.id ?? items.length] = {
          ...p,
          id: p.id ?? items.length,
          name,
          price: +data.price,
          unit: data.unit.trim(),
          stock: +data.stock,
        }
        if (page.ai) leaveDraft()
        else back()
        if (page.name === 'items' && p.id == null) {
          page.f = 0
          page.q = ''
          render()
          $('main').scrollTop = $('main').scrollHeight
        }
        return toast(t('Inventory saved', 'स्टॉक सहेजा'))
      case 'restock':
        if (+data.qty < 1) return toast(t('Enter at least one pack', 'कम से कम एक पैक जोड़ें'))
        items[overlay.id].stock += +data.qty
        back()
        return toast(t('Stock updated', 'स्टॉक अपडेट हुआ'))
      case 'addExpense':
        if (+data.amount <= 0) return toast(t('Enter an amount', 'राशि लिखें'))
        expenses.push({ label: name, amount: +data.amount })
        back()
        return toast(t('Expense saved', 'खर्च सहेजा'))
      case 'profileSave':
        if (overlay.key === 'prefix' && name.length > 8)
          return toast(t('Use 8 characters or fewer', 'अधिकतम 8 अक्षर'))
        prefs[overlay.key === 'prefix' ? 'prefix' : 'shop'] = name
        back()
        return toast(t('Saved', 'सहेजा'))
      case 'createParty':
        parties.push({ id: parties.length, name, supplier: data.type === 'seller', pay: 0 })
        page.f = 0
        page.q = ''
        back()
        return toast(t('Party added', 'पार्टी जोड़ी'))
    }
  })
  root.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
      e.preventDefault()
      back()
    }
    if (e.key === 'Enter' && e.target.id === 'query') e.target.blur()
  })
  // Keep one history entry for the current session so saving a bill cannot reopen the editor.
  if (standalone)
    window.addEventListener('popstate', () => {
      if (!guarded) return
      guarded = false
      if (overlay || trail.length || page.name !== 'home') back()
      if (overlay || trail.length || page.name !== 'home') pushBack()
    })
  // Only language and type size belong to the conversation preview preferences.
  function readPreferences(snapshot) {
    const values = snapshot?.privateContent
    if (typeof values?.hi !== 'boolean' || typeof values.large !== 'boolean') return
    prefs.hi = values.hi
    prefs.large = values.large
  }
  readPreferences(window.openai?.widgetState)
  window.addEventListener('openai:set_globals', (event) => {
    const next = event.detail?.globals?.widgetState
    if (!next) return
    readPreferences(next)
    update()
  })
  root.addEventListener('click', (event) => {
    const action = event.target.closest('[data-do]')?.dataset.do
    if (action?.startsWith('lang:') || action === 'toggle:large') {
      window.openai
        ?.setWidgetState?.({ modelContent: null, privateContent: { hi: prefs.hi, large: prefs.large } })
        ?.catch(() => {})
    }
  })
  render()
  if (globalThis.Tweak) {
    const look = { width: 398, curve: 21, sun: '#ffcb29' }
    const controls = new Tweak({
      container: $('.phone'),
      onChange: () => {
        root.style.setProperty('--phone', look.width + 'px')
        root.style.setProperty('--curve', look.curve + 'px')
        root.style.setProperty('--sun', look.sun)
      },
    })
    controls.addSlider(look, 'width', { min: 360, max: 412, step: 2, unit: 'px', label: 'Phone width' })
    controls.addSlider(look, 'curve', { min: 8, max: 30, unit: 'px', label: 'Summary corners' })
    controls.addColorPicker(look, 'sun', { label: 'Storely yellow' })
  }
})()
