const picker = document.querySelector('#picker')
const results = document.querySelector('#results')
const help = document.querySelector('#help')
const mb = file => (file.size/1e6).toLocaleString('it-IT',{maximumFractionDigits:2})+' MB'
let queue = Promise.resolve()
function add(files) {
  for (const file of files) {
    const row = document.createElement('article')
    const info = document.createElement('div')
    const status = document.createElement('small')
    info.append(file.name,status)
    status.textContent = 'In attesa…'
    row.append(info)
    results.append(row)
    queue = queue.then(async () => {
      let url
      try {
        const ready = await Piccolo.prepare(file,s => status.textContent=s)
        const link = document.createElement('a')
        link.href = url = URL.createObjectURL(ready)
        link.download = ready.name
        link.textContent = 'Scarica'
        row.append(link)
        status.textContent = ready === file ? mb(file)+' · Già pronto' :
          mb(file)+' → '+mb(ready)+' · '+ready.name.split('.').pop().toUpperCase()
        help.hidden = false
      } catch (error) {
        status.textContent = error instanceof DOMException ? 'File illeggibile. Verifica il formato.' : error.message
      }
      const close = document.createElement('button')
      close.textContent = '×'
      close.setAttribute('aria-label','Rimuovi '+file.name)
      close.onclick = () => {
        if (url) URL.revokeObjectURL(url)
        row.remove()
        help.hidden = !results.querySelector('a')
      }
      row.append(close)
    })
  }
}
document.querySelector('#drop').onclick = () => picker.click()
picker.onchange = () => { add(picker.files); picker.value='' }
window.ondragover = e => { e.preventDefault(); document.body.classList.add('over') }
window.ondragleave = () => document.body.classList.remove('over')
window.ondrop = e => { e.preventDefault(); window.ondragleave(); add(e.dataTransfer.files) }
window.onpaste = e => add(e.clipboardData.files)
