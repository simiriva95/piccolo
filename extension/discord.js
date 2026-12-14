let busy = false
window.addEventListener('drop', async event => {
  if (!event.isTrusted || !location.pathname.startsWith('/channels/') || event.altKey) return
  const files = Array.from(event.dataTransfer.files)
  if (!files.some(Piccolo.needs)) return
  event.preventDefault()
  event.stopImmediatePropagation()
  if (busy) return
  busy = true
  const target = event.target, channel = location.href
  const box = document.createElement('aside')
  box.style.cssText = 'position:fixed;bottom:80px;right:24px;z-index:2147483647;background:#302878;color:white;padding:18px;border-radius:14px;font:16px system-ui;max-width:320px'
  const note = document.createElement('div')
  note.textContent = 'Piccolo · Preparazione…'
  box.append(note)
  document.body.append(box)
  try {
    const transfer = new DataTransfer()
    for (const file of files) {
      const result = await Piccolo.prepare(file, s => note.textContent = 'Piccolo · '+s)
      transfer.items.add(result)
      const download = document.createElement('a')
      download.style.cssText = 'color:white;display:block;text-decoration:underline;overflow-wrap:anywhere;margin-top:8px'
      download.href = URL.createObjectURL(result)
      download.download = result.name
      download.textContent = 'Scarica '+result.name
      box.append(download)
    }
    note.textContent = 'Se manca l’allegato, scaricalo e trascinalo nella chat.'
    if (location.href === channel && target.isConnected && document.hasFocus()) {
      target.dispatchEvent(new DragEvent('drop',{bubbles:true,cancelable:true,dataTransfer:transfer}))
    } else note.textContent = 'Chat cambiata. Scarica i file e trascinali nella chat giusta.'
  } catch (error) {
    note.textContent = 'Piccolo · '+error.message
  } finally {
    busy = false
    const close = document.createElement('button')
    close.textContent = 'Chiudi'
    close.style.cssText = 'margin-top:12px;color:white;cursor:pointer'
    close.onclick = () => {
      for (const link of box.querySelectorAll('a')) URL.revokeObjectURL(link.href)
      box.remove()
    }
    box.append(close)
  }
}, true)
