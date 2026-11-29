// Reevu site: the look switch, a live Today page, and a habit grid you can tap.

const $ = (s) => document.querySelector(s)
const store = {
  get(k) { try { return localStorage.getItem(k) } catch { return null } },
  set(k, v) { try { localStorage.setItem(k, v) } catch {} },
}

// Looks: paper, light, dark. With nothing saved, the page follows the device.
const looks = ['paper', 'light', 'dark']
const themeBtn = $('#theme')
function currentLook() {
  return document.documentElement.dataset.theme ||
    (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'paper')
}
function showLook() {
  const look = currentLook()
  themeBtn.textContent = look
  themeBtn.setAttribute('aria-label', `Change the look. Now: ${look}`)
}
themeBtn.addEventListener('click', () => {
  const next = looks[(looks.indexOf(currentLook()) + 1) % looks.length]
  document.documentElement.dataset.theme = next
  store.set('reevu.theme', next)
  showLook()
})
showLook()

// Greeting and today's date, like the app's first page and daily log.
const now = new Date()
const hour = now.getHours()
$('#greeting').textContent = hour < 12 ? 'Good morning' : hour < 18 ? 'Good afternoon' : 'Good evening'
$('#dow').textContent = now.toLocaleDateString('en-US', { weekday: 'long' })
$('#month').textContent = now.toLocaleDateString('en-US', { month: 'short', year: 'numeric' })
$('#daynum').textContent = String(now.getDate()).padStart(2, '0')

// Today page: tap a task to cross it off, tap again to bring it back.
const list = $('#entries')
function wrap(btn) {
  if (btn.querySelector('.txt')) return
  const span = document.createElement('span')
  span.className = 'txt'
  while (btn.firstChild) span.appendChild(btn.firstChild)
  btn.appendChild(span)
}
function tally() {
  const tasks = list.querySelectorAll('[data-kind="task"], [data-kind="done"]').length
  const done = list.querySelectorAll('[data-kind="done"]').length
  $('#tally').innerHTML = `${done}<span>/${tasks}</span>`
}
function label(btn) {
  const kind = btn.dataset.kind
  if (kind === 'task' || kind === 'done') btn.setAttribute('aria-pressed', kind === 'done')
}
list.querySelectorAll('button').forEach((b) => { wrap(b); label(b) })
list.addEventListener('click', (e) => {
  const btn = e.target.closest('button')
  if (!btn) return
  const kind = btn.dataset.kind
  if (kind !== 'task' && kind !== 'done') return
  btn.dataset.kind = kind === 'task' ? 'done' : 'task'
  btn.classList.toggle('just', btn.dataset.kind === 'done')
  setTimeout(() => btn.classList.remove('just'), 400)
  label(btn)
  tally()
})
tally()

// New item: type and press Return.
$('#add').addEventListener('submit', (e) => {
  e.preventDefault()
  const input = $('#new')
  const text = input.value.trim()
  if (!text) return
  const li = document.createElement('li')
  const btn = document.createElement('button')
  btn.type = 'button'
  btn.dataset.kind = 'task'
  btn.textContent = text
  wrap(btn)
  label(btn)
  li.appendChild(btn)
  list.appendChild(li)
  input.value = ''
  tally()
})

// Habit grid: April, with today as the 22nd. Some days already filled in.
const cells = $('#cells')
const today = 22
const filled = new Set([1, 2, 3, 5, 6, 7, 8, 9, 11, 12, 13, 14, 15, 17, 18, 19, 20])
function count() {
  $('#habit-count').textContent = `${filled.size}/${today} · ${Math.round(filled.size / today * 100)}%`
}
for (let d = 1; d <= 30; d++) {
  const b = document.createElement('button')
  b.type = 'button'
  b.textContent = d
  b.setAttribute('aria-label', `April ${d}`)
  b.setAttribute('aria-pressed', filled.has(d))
  if (d === today) b.classList.add('today')
  if (d > today) b.disabled = true
  b.addEventListener('click', () => {
    filled.has(d) ? filled.delete(d) : filled.add(d)
    b.setAttribute('aria-pressed', filled.has(d))
    count()
  })
  cells.appendChild(b)
}
count()
