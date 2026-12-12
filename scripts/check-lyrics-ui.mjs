// Browser-only fixtures: never send music commands to the current vehicle.
import {mkdir,writeFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
const {chromium}=await import(process.env.PLAYWRIGHT_MODULE??'playwright');
const base=process.env.LAB_URL??'http://127.0.0.1:17818';
const output=fileURLToPath(new URL('../analysis/lyrics-ui/',import.meta.url));await mkdir(output,{recursive:true});
const browser=await chromium.launch({channel:'chrome',headless:true});
const errors=[],posts=[];
const texts=['风从远方吹来','街灯慢慢亮起','沿着熟悉的路','听见城市的声音','让旅途慢一点','下一站是温柔'];
let position=100,lyrics=texts.map((text,n)=>({at:n*2000,text})),trackId='fixture-song',startedAt=0;
const basic={connection:'ready',mode:'demo',connectionId:'lyric-fixture',devices:[{did:'fixture-car',deviceType:'carDevice',status:1}],ddfs:{},records:[],seq:1};
const music=()=>({did:'fixture-car',connected:true,active:true,track:{id:trackId,name:'歌词滚动测试',author:'本地测试数据',duration:16000,playable:true},playState:startedAt?1:2,position,positionAt:startedAt||Date.now(),lyrics,lyricState:'ready',playlist:[],coverState:'empty',controls:{}});
async function fixtures(page){
  page.on('pageerror',e=>errors.push(e.message));
  await page.route('**/api/**',async route=>{
    const request=route.request(),url=new URL(request.url());
    if(request.method()!=='GET'){posts.push(url.pathname);await route.fulfill({status:400,json:{error:'Test blocks vehicle requests'}});return;}
    const data=url.pathname==='/api/bootstrap'?{token:'fixture-token',state:basic}:url.pathname==='/api/state'?basic:url.pathname==='/api/music'?music():{};
    await route.fulfill({json:data});
  });
}
const activeIndex=()=>[...document.querySelectorAll('#lyrics li')].findIndex(n=>n.classList.contains('current'));
const centered=()=>{const scroller=document.getElementById('lyric-scroll'),line=scroller.querySelector('.current');if(!line)return false;const s=scroller.getBoundingClientRect(),r=line.getBoundingClientRect();return Math.abs(r.top+r.height/2-s.top-scroller.clientHeight/2)<2;};
try{
  const page=await browser.newPage({viewport:{width:1440,height:1100},reducedMotion:'no-preference'});await fixtures(page);await page.goto(base+'/music');
  await page.waitForFunction(centered);
  if(await page.evaluate(activeIndex)!==0)throw new Error('First line not active');
  // Six short lines used to fit with no scrolling. First and last must now center.
  const initialTop=await page.locator('#lyric-scroll').evaluate(n=>n.scrollTop);
  await page.evaluate(()=>scrollTo(0,180));const pageTop=await page.evaluate(()=>scrollY);
  position=4500;await page.waitForFunction(()=>[...document.querySelectorAll('#lyrics li')].findIndex(n=>n.classList.contains('current'))===2);
  const middleTop=await page.locator('#lyric-scroll').evaluate(n=>n.scrollTop);
  await page.waitForFunction(centered);const finalTop=await page.locator('#lyric-scroll').evaluate(n=>n.scrollTop);
  if(finalTop<=initialTop+50||middleTop>=finalTop-1)throw new Error('Expected a progressive smooth scroll');
  if(await page.evaluate(()=>scrollY)!==pageTop)throw new Error('Lyric scroll moved the page');
  const fill=()=>[...document.querySelectorAll('#lyrics .current .syllable')].map(el=>parseFloat(el.style.getPropertyValue('--sung')));
  if((await page.evaluate(fill))[0]!==25)throw new Error('Expected 25% fill after seeking forward');
  await page.waitForTimeout(360);
  if((await page.evaluate(fill))[0]!==25)throw new Error('Paused highlight moved');
  position=4200;
  await page.waitForFunction(()=>parseFloat(document.querySelector('.syllable').style.getPropertyValue('--sung'))===10);
  startedAt=Date.now();
  await page.waitForFunction(()=>document.querySelector('#play-state').textContent==='车机正在播放');
  const samples=await page.evaluate(async()=>{
    const values=[];
    for(let i=0;i<5;i++){
      await new Promise(requestAnimationFrame);
      values.push(parseFloat(document.querySelector('.syllable').style.getPropertyValue('--sung')));
    }
    return values;
  });
  if(samples.some((v,i)=>i&&v<=samples[i-1]))throw new Error('Expected continuous playback fill: '+samples);
  startedAt=0;
  position=11000;await page.waitForFunction(()=>document.querySelector('#lyrics li:last-child').classList.contains('current'));await page.waitForFunction(centered);
  await page.locator('#lyric-scroll').focus();await page.keyboard.press('Home');
  await page.waitForFunction(()=>document.getElementById('follow').getAttribute('aria-pressed')==='false'&&document.getElementById('lyric-scroll').scrollTop<2);
  position=7100;await page.waitForFunction(()=>document.querySelector('#lyrics li:nth-child(4)').classList.contains('current'));
  if(await page.locator('#lyric-scroll').evaluate(n=>n.scrollTop)>2)throw new Error('Automatic follow interrupted manual browsing');
  await page.getByRole('button',{name:'恢复跟随',exact:true}).click();await page.waitForFunction(centered);
  await page.screenshot({path:output+'/desktop.png',fullPage:true,animations:'disabled'});
  await page.setViewportSize({width:414,height:896});await page.waitForFunction(centered);await page.waitForTimeout(300);
  if(!await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1))throw new Error('Mobile overflow');
  await page.screenshot({path:output+'/mobile.png',fullPage:true,animations:'disabled'});
  lyrics=[{at:0,text:'迎着风',words:[{text:'迎',at:0,end:300},{text:'着',at:600,end:1000},{text:'风',at:1000,end:2000}]},
    {at:2000,text:'这一行歌词很长很长会在窄屏上自动换行继续从左向右逐渐点亮'},{at:4000,text:'结束'}];
  position=800;
  await page.waitForFunction(()=>document.querySelectorAll('.syllable').length===3);
  if((await page.evaluate(fill)).join(',')!=='100,50,0')throw new Error('Word timing lost');
  const style=await page.locator('.syllable').nth(1).evaluate(n=>getComputedStyle(n).backgroundImage);
  if(!style.includes('50%')||!style.includes('linear-gradient'))throw new Error('No rendered fill: '+style);
  position=400;
  await page.waitForFunction(()=>document.querySelectorAll('.syllable')[1].style.getPropertyValue('--sung')==='0.00%');
  if((await page.evaluate(fill)).join(',')!=='100,0,0')throw new Error('No gap between syllables');
  position=3000;
  await page.waitForFunction(()=>document.querySelector('.current .syllable').getClientRects().length>1);
  await page.waitForFunction(centered);
  await page.locator('#lyric-scroll').screenshot({path:output+'/wrapped.png'});
  lyrics=texts.map((text,n)=>({at:n*2000,text}));
  await page.emulateMedia({reducedMotion:'reduce'});
  position=100;await page.waitForFunction(()=>document.querySelectorAll('#lyrics li').length===6&&document.querySelector('#lyrics li:first-child').classList.contains('current'));await page.waitForFunction(centered);
  if(await page.locator('.current .syllable').evaluate(n=>getComputedStyle(n).backgroundImage!=='none'))throw new Error('Sweep still visible in reduced motion');
  const top=await page.locator('#lyric-scroll').evaluate(n=>n.scrollTop);
  position=8500;await page.waitForFunction(()=>document.querySelector('#lyrics li:nth-child(5)').classList.contains('current'));
  if(!await page.evaluate(centered))throw new Error('Reduced motion should position immediately');
  if(await page.locator('#lyric-scroll').evaluate(n=>n.scrollTop)<=top)throw new Error('Reduced-motion position did not change');
  lyrics=[{at:null,text:'没有时间标签的纯文本歌词'},{at:null,text:'保留手动阅读，不猜测滚动时间'}];trackId='plain-text';
  await page.waitForFunction(()=>document.querySelectorAll('#lyrics li').length===2&&!document.getElementById('lyric-scroll').classList.contains('timed'));
  if(await page.evaluate(activeIndex)!==-1)throw new Error('Untimed lyrics should not infer a current line');
  if(errors.length||posts.length)throw new Error(JSON.stringify({errors,posts}));
  const result={passed:true,date:'2026-12-12',checks:['short lyrics scroll','first/middle/last centered','progressive smooth movement','outer page unchanged','manual keyboard browsing pauses follow','resume follows current line','resize preserves center','reduced-motion instant positioning and static highlight','plain lyrics stay manual','left-to-right fill on consecutive frames','pause freezes fill','seek backwards','word timing and gaps','wrapped line'],browserErrors:errors,vehiclePostRequests:posts.length};
  await writeFile(output+'/result.json',JSON.stringify(result,null,2)+'\n');console.log(JSON.stringify(result,null,2));
}finally{await browser.close();}
