// The same conversion code runs in the page and the optional Discord content script.
const Piccolo = (() => {
  const max = 20_000_000, target = 19_800_000
  const pause = () => new Promise(resolve => setTimeout(resolve, 0))
  const wav = file => /\.wave?$/i.test(file.name)
  const photo = file => /\.(png|jpe?g|bmp|webp|heic|heif|avif)$/i.test(file.name)
  function output(file, parts, type, suffix) {
    const name = file.name.replace(/\.[^.]+$/, '') + '-piccolo.' + suffix
    const result = new File(parts, name, {type})
    if (!result.size || result.size > target) throw Error('File troppo grande. Prova a dividerlo.')
    return result
  }

  async function image(file) {
    const bitmap = await createImageBitmap(file).catch(() => {
      throw Error('Il browser non legge questa foto. Prova con JPEG o PNG.')
    })
    const canvas = document.createElement('canvas')
    const ctx = canvas.getContext('2d')
    const jpeg = /\.jpe?g$/i.test(file.name)
    const type = jpeg ? 'image/jpeg' : 'image/webp'
    try {
      let scale = Math.min(1, 8192 / Math.max(bitmap.width, bitmap.height))
      for (let i = 0; i < 10; i++, scale *= .78) {
        canvas.width = Math.max(1, Math.round(bitmap.width * scale))
        canvas.height = Math.max(1, Math.round(bitmap.height * scale))
        ctx.drawImage(bitmap, 0, 0, canvas.width, canvas.height)
        for (const quality of [.95, .86, .76]) {
          const blob = await new Promise(resolve => canvas.toBlob(resolve, type, quality))
          if (!blob) break
          if (blob.size <= target) return output(file, [blob], blob.type,
            {'image/jpeg':'jpg','image/webp':'webp','image/png':'png'}[blob.type])
          if (blob.type === 'image/png') break
        }
      }
      throw Error('Impossibile ridurre questa foto.')
    } finally { bitmap.close(); canvas.width = 0 }
  }

  // Read integer PCM directly so FLAC preserves the source sample rate and precision.
  async function lossless(file, source) {
    if (typeof Flac === 'undefined' || !Flac.isReady()) return
    const view = new DataView(source)
    const u32 = n => view.getUint32(n,true), u16 = n => view.getUint16(n,true)
    if (u32(0) !== 0x46464952 || u32(8) !== 0x45564157) return
    let fmt, data, length
    for (let p = 12; p + 8 <= source.byteLength;) {
      const size = u32(p+4)
      if (p + 8 + size > source.byteLength) return
      if (u32(p) === 0x20746d66 && size >= 16) fmt = p+8
      if (u32(p) === 0x61746164) { if (data) return; data = p+8; length = size }
      p += 8 + size + size%2
    }
    if (!fmt || !length || ![1,65534].includes(u16(fmt))) return
    if (u16(fmt) === 65534 && (fmt+40 > source.byteLength || u32(fmt+24) !== 1)) return
    const channels = u16(fmt+2), bits = u16(fmt+14), stride = bits/8
    const frames = length / stride / channels
    if (![16,24].includes(bits) || ![1,2].includes(channels) || !Number.isInteger(frames)) return
    const id = Flac.create_libflac_encoder(u32(fmt+4),channels,bits,4,frames)
    if (!id) return
    const parts = []
    let size = 0
    try {
      if (Flac.init_encoder_stream(id, chunk => { parts.push(chunk.slice()); size += chunk.length }) !== 0) return
      for (let start=0; start<frames; start+=65536) {
        const count = Math.min(frames-start,65536)
        const pcm = new Int32Array(count*channels)
        for (let i=0, p=data+start*channels*stride; i<pcm.length; i++,p+=stride)
          pcm[i] = bits === 16 ? view.getInt16(p,true) : u16(p) | (view.getInt8(p+2)<<16)
        if (!Flac.FLAC__stream_encoder_process_interleaved(id,pcm,count) || size > target) return
        if (start % 524288 === 0) await pause()
      }
      if (Flac.FLAC__stream_encoder_finish(id) && size <= target)
        return output(file,parts,'audio/flac','flac')
    } finally { Flac.FLAC__stream_encoder_delete(id) }
  }

  async function audio(file, status) {
    if (file.size > 512*1024*1024) throw Error('WAV oltre 512 MiB. Dividilo prima di continuare.')
    const source = await file.arrayBuffer()
    status('Provo il FLAC senza perdita…')
    const flac = await lossless(file, source)
    if (flac) return flac
    status('Preparo l’MP3…')
    const decoded = await new OfflineAudioContext(2,1,44100).decodeAudioData(source)
    if (decoded.numberOfChannels > 2) throw Error('Usa un WAV mono o stereo.')
    const rate = [320,256,224,192,160,128,112,96,80,64,56,48,40,32]
      .find(k => decoded.duration*k*125 < target-16384)
    if (!rate) throw Error('Audio troppo lungo. Dividilo in più parti.')
    const channels = decoded.numberOfChannels
    const enc = new lamejs.Mp3Encoder(channels,44100,rate)
    const samples = Array.from({length:channels},(_,i) => decoded.getChannelData(i))
    const parts = []
    for (let i=0; i<decoded.length; i+=1152*16) {
      const block = samples.map(s => Int16Array.from(s.subarray(i,i+1152*16),
        x => Math.max(-32768, Math.min(32767, Math.round(x*32768)))))
      parts.push(enc.encodeBuffer(...block))
      if (i % (1152*16*8) === 0) {
        status('MP3 · '+ Math.floor(100*i/decoded.length)+'%')
        await pause()
      }
    }
    parts.push(enc.flush())
    return output(file,parts,'audio/mpeg','mp3')
  }

  async function prepare(file,status = () => {}) {
    if (!file.size) throw Error('File vuoto.')
    if (file.size <= max) return file
    if (wav(file)) return audio(file,status)
    if (photo(file)) return image(file)
    throw Error('Scegli una foto o un WAV.')
  }
  return {prepare, needs: file => file.size > max && (wav(file) || photo(file))}
})()
