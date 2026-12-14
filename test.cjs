const { chromium } = require('playwright')
const { execFileSync } = require('node:child_process')
const fs = require('node:fs')
const assert = require('node:assert/strict')
const http = require('node:http')
const dir = fs.mkdtempSync(require('node:path').join(require('node:os').tmpdir(), 'piccolo-'))
const server = http.createServer((req,res) => {
  const name = req.url === '/' ? 'index.html' : req.url.slice(1)
  if (!/^[\w.\/-]+$/.test(name) || name.includes('..') || !fs.existsSync('docs/'+name)) return res.writeHead(404).end()
  res.setHeader('Content-Type', ({js:'text/javascript',wasm:'application/wasm',css:'text/css',html:'text/html'})[name.split('.').pop()] || 'text/plain')
  fs.createReadStream('docs/'+name).pipe(res)
})
async function run(){
 const gen = (src,args,name) => execFileSync('ffmpeg',['-v','error','-f','lavfi','-i',src,...args,dir+'/'+name])
 gen('sine=frequency=440:duration=120',['-ac','2'],'tone.wav')
 gen('anoisesrc=d=250:r=48000',['-ac','2','-c:a','pcm_s24le'],'noise.wav')
 gen('nullsrc=s=4500x3500,format=rgb24,geq=r=random(1)*255:g=random(2)*255:b=random(3)*255',['-frames:v','1'],'photo.png')
 fs.writeFileSync(dir+'/small.wav','test')
 await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
 const browser = await chromium.launch({channel:process.env.CHANNEL || 'chrome'})
 try {
  const page = await browser.newPage()
  page.on('pageerror',err=>console.error(err))
  page.on('console',m=>console.log(m.text().slice(0,200)))
  await page.goto('http://127.0.0.1:'+server.address().port)
  await page.waitForFunction(()=>Flac.isReady(),null,{timeout:5000})
  for(const [name,ext] of [['tone.wav','flac'],['noise.wav','mp3'],['photo.png','webp'],['small.wav','wav']]){
   await page.locator('#picker').setInputFiles(dir+'/'+name)
   const row = page.locator('article').last()
   await row.locator('button').waitFor({timeout:120000})
   console.log(await row.innerText())
   const dl = page.waitForEvent('download')
   await row.locator('a').click({timeout:2000})
   const result = await dl
   assert(result.suggestedFilename().endsWith('.'+ext))
   const path = await result.path()
   assert(fs.statSync(path).size <= 20000000)
   if(name === 'small.wav') assert.equal(fs.readFileSync(path,'utf8'),'test')
   else if(ext === 'webp') execFileSync('ffmpeg',['-v','error','-i',path,'-f','null','-'])
   else {
     const duration = Number(execFileSync('ffprobe',['-v','error','-show_entries','format=duration','-of','csv=p=0',path]))
     assert(Math.abs(duration-(ext==='flac'?120:250))<0.2)
     const hash = p => execFileSync('ffmpeg',['-v','error','-i',p,'-f','md5','-']).toString()
     if(ext==='flac') assert.equal(hash(path), hash(dir+'/'+name))
   }
  }
  await page.setViewportSize({width:375,height:720})
  assert(await page.evaluate(()=>document.documentElement.scrollWidth <= innerWidth))
  // Deliver trusted browser drops to a local stand-in for Discord, without network access.
  const chat = await browser.newPage()
  await chat.route('https://discord.com/**',r=>r.fulfill({contentType:'text/html',body:'<body style="height:100vh">Chat</body>'}))
  await chat.goto('https://discord.com/channels/1/2')
  for (const script of require('./extension/manifest.json').content_scripts[0].js)
    await chat.addScriptTag({path:'extension/'+script})
  await chat.evaluate(()=>{
    window.received=[]
    window.addEventListener('dragover',e=>e.preventDefault())
    window.addEventListener('drop',e=>{
      e.preventDefault()
      window.received.push(e.dataTransfer.files[0].name)
    })
  })
  const cdp = await chat.context().newCDPSession(chat)
  for(const name of ['small.wav','photo.png']) {
    for(const type of ['dragEnter','dragOver','drop'])
      await cdp.send('Input.dispatchDragEvent',{type,x:120,y:140,data:{items:[],files:[dir+'/'+name],dragOperationsMask:1}})
  }
  await chat.waitForFunction(()=>window.received.length===2,null,{timeout:15000})
  assert.deepEqual(await chat.evaluate(()=>window.received),['small.wav','photo-piccolo.webp'])
  console.log('Drop OK')
 } finally {await browser.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>{server.close();fs.rmSync(dir,{recursive:true,force:true})})
