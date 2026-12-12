// Keep the original {at,text} shape for plain LRC. All times are absolute milliseconds.
const timestamp = m => Number(m[1])*60000+Number(m[2])*1000+Number((m[3]||'').padEnd(3,'0'));

function enhanced(text, at) {
  const words=[];
  let start=at, index=0;
  for(const tag of text.matchAll(/<(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?>/g)){
    const end=timestamp(tag), part=text.slice(index,tag.index);
    if(end<start || (part && end===start))return null;
    if(part)words.push({text:part,at:start,end});
    start=end;index=tag.index+tag[0].length;
  }
  if(!index)return null;
  if(index<text.length)words.push({text:text.slice(index),at:start});
  return words;
}

function millisecondLine(at,duration,body){
  const end=at+duration;
  // KRC puts relative timing before text. YRC uses absolute times before
  // text, and QRC uses absolute times after it.
  const relative=body.startsWith('<'),prefix=relative||body.startsWith('(');
  const tags=[...body.matchAll(relative?/<(\d{1,8}),(\d{1,8}),\d+>/g:/\((\d{1,8}),(\d{1,8})(?:,\d+)?\)/g)];
  const words=tags.map((tag,i)=>{
    const start=Number(tag[1])+(relative?at:0);
    const text=prefix?body.slice(tag.index+tag[0].length,tags[i+1]?.index):
      body.slice(i?tags[i-1].index+tags[i-1][0].length:0,tag.index);
    return {text,at:start,end:start+Number(tag[2])};
  });
  const text=body.replace(relative?/<\d{1,8},\d{1,8},\d+>/g:/\(\d{1,8},\d{1,8}(?:,\d+)?\)/g,'');
  if(!text.trim())return null;
  const line={at,end,text};
  if(words.length && words.map(w=>w.text).join('')===text &&
    words.every((w,i)=>w.text && w.at>=(words[i-1]?.at??at) && w.end>w.at && w.end<=end+100))
    line.words=words;
  return line;
}

// Vehicle 14.1.17: [time] [line] [tokens] [(start,duration,end),...].
function vehicleLine(line){
  const row=line.match(/^\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]\s*\[([^\]]+)\]\s*\[([^\]]+)\]\s*\[([^\]]+)\]\s*$/);
  if(!row)return null;
  const at=timestamp(row),text=row[4],tags=[...row[6].matchAll(/\((\d{1,8}),\s*(\d{1,8}),\s*(\d{1,8})\)/g)];
  let tokens=row[5].split(',');
  // A literal comma in the lyrics makes comma-separated tokens ambiguous.
  if(tokens.join('')!==text||tokens.length!==tags.length)tokens=Array.from(text);
  if(!tags.length||tokens.length!==tags.length)return {at,text};
  const words=[];
  for(const [i,tag] of tags.entries()){
    const start=Number(tag[1]),duration=Number(tag[2]),end=Number(tag[3]);
    if(start<(words.at(-1)?.at??at)||end<start||Math.abs(start+duration-end)>1)return {at,text};
    words.push({text:tokens[i],at:start,end});
  }
  return {at,text,words,end:words.at(-1).end};
}

export function parseLrc(lyric) {
  if(typeof lyric!=='string')return [];
  const lines=[];
  let remaining=256000;
  for(const line of lyric.slice(0,256000).split(/\r?\n/).slice(0,4000)) {
    const vehicle=vehicleLine(line);
    if(vehicle){lines.push(vehicle);continue;}
    const ms=line.match(/^\s*\[(\d{1,8}),(\d{1,8})\](.*)$/);
    if(ms){
      const parsed=millisecondLine(Number(ms[1]),Number(ms[2]),ms[3].trim());
      if(parsed)lines.push(parsed);
      continue;
    }
    const tags=[...line.matchAll(/\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]/g)];
    const body=line.replace(/\[[^\]\[]*\]/g,'').trim();
    const text=body.replace(/<\d+:\d+(?:[.:]\d+)?>/g,'').trim();
    if(!text)continue;
    if(!tags.length){lines.push({at:null,text});continue;}
    for(const tag of tags){
      if(lines.length>=4000 || (remaining-=text.length)<0)break;
      const at=timestamp(tag),words=tags.length===1?enhanced(body,at):null;
      lines.push(words?.length?{at,text,words}:{at,text});
    }
  }
  return lines.sort((a,b)=>(a.at??Infinity)-(b.at??Infinity)).slice(0,4000);
}

export function parseLyrics(normal,karaoke){
  const rich=parseLrc(karaoke).filter(line=>line.at!==null);
  if(!rich.length)return parseLrc(normal);
  const regular=parseLrc(normal);
  if(!regular.some(line=>line.at!==null))return rich;
  // Partial karaoke data must not erase lines from a complete LRC.
  const byTime=new Map(rich.map(line=>[line.at,line]));
  if(rich.length<regular.filter(l=>l.at!==null).length)
    return regular.map(line=>byTime.get(line.at)?.words?byTime.get(line.at):line);
  return rich.some(l=>l.words||l.end)?rich:regular;
}
