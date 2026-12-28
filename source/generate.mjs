// Node 22+; no dependencies. Never serialize the config, credentials or response body to logs.
import { readFileSync, writeFileSync, mkdirSync, existsSync, copyFileSync, renameSync } from 'node:fs'
import { dirname, resolve, join } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'
import { isIP } from 'node:net'
const home=dirname(fileURLToPath(import.meta.url))

export const ids=['04','06','08','12']
const names=ids.map(i=>i+' 帧重拳')
const studies={idle_a:'静止架势',idle_b:'呼吸起伏',idle_c:'左右换重',idle_d:'发梢与裙摆',force_a:'手臂直伸',force_b:'送肩前倾',force_c:'蹬地转髋',force_d:'踏步爆发'}
for(const [prefix,title] of Object.entries({
  forward:'前进',backward:'后退',turn:'转身',crouch:'下蹲',rise:'起身',run:'奔跑',brake:'奔跑急停',dash:'向前冲刺',retreat:'向后撤步',pivot:'奔跑转身',
  jump_up:'原地跳跃',jump_fwd:'向前跳跃',jump_back:'向后跳跃',fall:'空中下落',land:'落地缓冲'
})){
  for(const c of (prefix==='turn'?'bcd':'abcd')) studies[prefix+'_'+c]=title+' '+c.toUpperCase()
}
export const techniques='jab straight swing hook upper low_punch air_punch light_kick heavy_kick sweep side_kick spin fly low_kick knee guard low_guard block parry broken dodge_in dodge_out roll tail tide geyser charge throw finisher super_wave'.split(' ').map(k=>'act_'+k)
for (const id of techniques) studies[id]=id
const known=id=>ids.includes(id)||Object.hasOwn(studies,id)
function fail(reason){throw new Error(reason)}
export function parseConfig(src){
  const cfg={}
  for(const line of src.split(/\r?\n/)){
    const m=line.trim().match(/^([A-Z_]+)\s*=\s*(.*)$/)
    if(m) cfg[m[1]]=m[2].trim().replace(/^(['"])(.*)\1$/,'$2')
  }
  return cfg
}
function local(u){return ['localhost','127.0.0.1','[::1]'].includes(u.hostname)}
export function endpoint(cfg){
  if(!cfg.IMAGE_API_BASE_URL) fail('请填写 IMAGE_API_BASE_URL')
  let u
  try {u=new URL(cfg.IMAGE_API_BASE_URL)}catch{fail('中转站地址格式不对')}
  if((u.protocol!=='https:' && !(local(u)&&u.protocol==='http:'))||u.username||u.password||u.search||u.hash)
    fail('请使用 HTTPS 地址，密钥请单独填写')
  const mode=cfg.IMAGE_MODE||'edits'
  if(!['edits','generations'].includes(mode)) fail('IMAGE_MODE 仅支持 edits 或 generations')
  let p=u.pathname.replace(/\/+$/,'')
  if(cfg.IMAGE_API_PATH){
    const part='/'+cfg.IMAGE_API_PATH.replace(/^\/+/,'')
    if(!p.endsWith(part)) p=p.replace(/\/v1$/,part.startsWith('/v1/')?'':'/v1')+part
  }else if(!/\/images\/(edits|generations)$/.test(p)){
    p+=(p.endsWith('/v1')?'':'/v1')+'/images/'+mode
  }
  u.pathname=p
  return {url:u,edits:p.endsWith('/images/edits')||(!p.endsWith('/images/generations')&&mode==='edits')}
}
async function bytes(res,limit){
  if(!res.ok) fail('HTTP '+res.status+({'401':'，检查密钥','403':'，检查权限','404':'，检查接口路径','429':'，降低并发后重试','400':'，检查模型、尺寸和接口类型'}[res.status]||''))
  let len=0;const parts=[]
  for await (const chunk of res.body){
    len+=chunk.length
    if(len>limit) fail('响应过大，已停止')
    parts.push(chunk)
  }
  return Buffer.concat(parts)
}
function checkImage(data){
  const t=data.subarray(0,12).toString('hex')
  if(!(t.startsWith('89504e470d0a1a0a')||t.startsWith('ffd8ff')||t.startsWith('52494646')&&t.endsWith('57454250'))) fail('回复中没有 PNG、JPEG 或 WebP 图片')
  return data
}
async function imageResult(res,signal){
  const raw=await bytes(res,32*1024*1024)
  if((res.headers.get('content-type')||'').startsWith('image/')) return checkImage(raw)
  let j
  try{j=JSON.parse(raw)}catch{fail('需要兼容的图片 JSON 或直接图片响应')}
  const item=j?.data?.[0]??j
  const s=item?.b64_json||item?.url
  if(typeof s!=='string') fail('接口未返回 data[0].b64_json 或 data[0].url')
  if(/^https:\/\//i.test(s)){
    const u=new URL(s)
    if(local(u)||isIP(u.hostname.replace(/^\[|\]$/g,''))||u.username||u.password)fail('不接受本机或裸 IP 的图片地址')
    // Never forward the API token to an image host.
    return checkImage(await bytes(await fetch(u,{signal,redirect:'error'}),24*1024*1024))
  }
  return checkImage(Buffer.from(s.replace(/^data:image\/\w+;base64,/,''),'base64'))
}
export async function batch(cfg,selected,dir=home){
  const {url,edits}=endpoint(cfg)
  if(!cfg.IMAGE_MODEL||!cfg.IMAGE_API_KEY)fail('请先填写 IMAGE_MODEL 和 IMAGE_API_KEY')
  const concurrency=Number(cfg.CONCURRENCY||5),timeout=Number(cfg.TIMEOUT_SECONDS||240)
  if(!Number.isInteger(concurrency)||concurrency<1||concurrency>5)fail('并发数须为 1 至 5')
  if(!Number.isInteger(timeout)||timeout<5||timeout>1800)fail('超时秒数须为 5 至 1800')
  const ref=edits?new Blob([readFileSync(join(dir,'reference.png'))],{type:'image/png'}):null
  const queue=selected.map(id=>{
    if(!known(id))fail('未知动作')
    const prompt=readFileSync(join(dir,'prompts',id+'.txt'),'utf8').trim()
    if(!prompt)fail('提示词为空')
    return {id,prompt}
  })
  mkdirSync(join(dir,'raw'),{recursive:true})
  const ok=[],failed=[]
  async function worker(){
    while(queue.length){
      const {id,prompt}=queue.shift()
      const label=studies[id]??names[ids.indexOf(id)]
      console.log('发送  '+label)
      const args={model:cfg.IMAGE_MODEL,prompt,n:1}
      if(cfg.IMAGE_SIZE)args.size=cfg.IMAGE_SIZE
      if(cfg.IMAGE_BACKGROUND)args.background=cfg.IMAGE_BACKGROUND
      if(cfg.IMAGE_RESPONSE_FORMAT)args.response_format=cfg.IMAGE_RESPONSE_FORMAT
      const headers={Authorization:'Bearer '+cfg.IMAGE_API_KEY}
      let body
      if(edits){
        body=new FormData()
        for(const [k,v] of Object.entries(args))body.append(k,String(v))
        body.append('image',ref,'reference.png')
      }else{
        headers['Content-Type']='application/json'
        body=JSON.stringify(args)
      }
      try{
        const signal=AbortSignal.timeout(timeout*1000)
        const res=await fetch(url,{method:'POST',headers,body,signal,redirect:'error'})
        const data=await imageResult(res,signal)
        const path=join(dir,'raw',id+'.png')
        const tmp=path+'.'+process.pid+'.partial'
        writeFileSync(tmp,data)
        if(existsSync(path))copyFileSync(path,path+'.'+Date.now()+'.bak')
        renameSync(tmp,path)
        ok.push(id)
        console.log('已收  '+label+'  '+id+'.png')
      }catch(e){
        failed.push(id)
        const msg=e.name==='TimeoutError'?'请求超时，请先查中转站是否已扣费':/^(HTTP |响应过大|接口未返回|回复中没有|需要兼容|不接受)/.test(e.message)?e.message:'网络、图片下载或文件写入失败'
        console.error('失败  '+label+'  '+msg)
      }
    }
  }
  await Promise.all(Array.from({length:Math.min(queue.length,concurrency)},worker))
  return {ok,failed}
}
if(process.argv[1]&&import.meta.url===pathToFileURL(resolve(process.argv[1])).href){
  const [config,...picked]=process.argv.slice(2)
  if(!config || !existsSync(config)) fail('需要指定本机配置文件路径')
  const cfg=parseConfig(readFileSync(config,'utf8'))
  if(!endpoint(cfg).edits)fail('需要支持参考图的 edits 接口')
  cfg.TIMEOUT_SECONDS ||= '600'
  const todo=[...new Set(picked.length?picked:ids)].filter(id=>known(id)&&!existsSync(join(home,'raw',id+'.png')))
  console.log('待生成',todo.length,'张，跳过所有已有文件')
  if(todo.length && (await batch(cfg,todo)).failed.length)process.exitCode=1
}
