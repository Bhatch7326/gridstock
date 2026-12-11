// Supabase Edge Function: fetches ESPN weekly PPR projections server-side (avoids browser CORS limits).
const CORS={'access-control-allow-origin':'*','access-control-allow-headers':'authorization, apikey, content-type','content-type':'application/json'};
Deno.serve(async req=>{
  if(req.method==='OPTIONS')return new Response('ok',{headers:CORS});
  const u=new URL(req.url),s=u.searchParams.get('season')||'2026',w=+(u.searchParams.get('week')||'1');
  const filt=JSON.stringify({players:{filterSlotIds:{value:[0,2,4,6]},filterStatsForTopScoringPeriodIds:{value:2,additionalValue:['00'+s,'10'+s,'11'+s+w]},limit:600,sortPercOwned:{sortPriority:1,sortAsc:false}}});
  const r=await fetch(`https://lm-api-reads.fantasy.espn.com/apis/v3/games/ffl/seasons/${s}/segments/0/leaguedefaults/3?view=kona_player_info&scoringPeriodId=${w}`,{headers:{'X-Fantasy-Filter':filt}});
  if(!r.ok)return new Response(JSON.stringify({error:r.status}),{status:502,headers:CORS});
  const j=await r.json();
  const out=(j.players||[]).map((x:any)=>{const p=x.player||{};const st=(p.stats||[]).find((z:any)=>z.scoringPeriodId===w&&z.statSourceId===1);return {n:p.fullName,t:p.proTeamId,pr:st?.appliedTotal??null}}).filter((p:any)=>p.pr!=null);
  return new Response(JSON.stringify(out),{headers:{...CORS,'cache-control':'public, max-age=900'}})});
