import{j as e,d as I}from"./index-DygVkkt1.js";import{b as m}from"./charts-DfZyhr68.js";import{T as R,q as W,l as Y,k as V,m as P,n as H,p as Q}from"./firebase-Bl7PDDMX.js";import{L as Z,U as G,A as y}from"./Layout-BwXvMNdT.js";import{t as J,c as K,s as A,f as X}from"./format-DkB8xYvv.js";import{Z as ee}from"./zap-BDoQlaQk.js";import{C as w}from"./clock-DAfm3SCk.js";import{S as T}from"./search-Br_ZoLhK.js";import{c as z}from"./icon-AMQit6jK.js";const te=z("ArrowRight",[["path",{d:"M5 12h14",key:"1ays0h"}],["path",{d:"m12 5 7 7-7 7",key:"xquz4c"}]]);const ae=z("BarChart3",[["path",{d:"M3 3v18h18",key:"1s2lah"}],["path",{d:"M18 17V9",key:"2bz60n"}],["path",{d:"M13 17V5",key:"1frdt8"}],["path",{d:"M8 17v-3",key:"17ska0"}]]);const re=z("TrendingDown",[["polyline",{points:"22 17 13.5 8.5 8.5 13.5 2 7",key:"1r2t7k"}],["polyline",{points:"16 17 22 17 22 11",key:"11uiuu"}]]);function se(c,l){const d=J(c);return isNaN(l)?K(c,NaN):(l&&d.setDate(d.getDate()+l),d)}function ne(c,l){return se(c,-l)}const ce=(c=7)=>{const[l,d]=m.useState([]),[f,o]=m.useState(!0);return m.useEffect(()=>{const x=R.fromDate(A(ne(new Date,c))),g=W(H(I,"app_events"),P("timestamp",">=",x),V("timestamp","desc"),Y(5e3)),r=Q(g,j=>{const v=j.docs.map(t=>({id:t.id,...t.data()}));d(v),o(!1)},()=>o(!1));return()=>r()},[c]),{events:l,loading:f}},be=()=>{const[c,l]=m.useState(7),[d,f]=m.useState(!1),{events:o,loading:x}=ce(c),g=m.useCallback(t=>{t!==c&&(f(!0),setTimeout(()=>{l(t),setTimeout(()=>f(!1),50)},180))},[c]),r=m.useMemo(()=>{if(!o.length)return null;const t={},s={},i={},u=new Set;let k=0;const D=A(new Date).getTime();let N=0,b=0;o.forEach(a=>{t[a.event]=(t[a.event]||0)+1,a.screen&&(s[a.screen]=(s[a.screen]||0)+1),a.userId&&u.add(a.userId);const n=a.timestamp?.toDate?.()??(a.timestamp?.seconds?new Date(a.timestamp.seconds*1e3):null);if(n&&n.getTime()>=D&&k++,(a.event==="search"||a.event==="smart_search_start")&&a.metadata?.query){const p=a.metadata.query.toLowerCase().trim();p&&(i[p]=(i[p]||0)+1)}a.event==="session_end"&&a.metadata?.duration_seconds&&(N+=a.metadata.duration_seconds,b++)});const S=b>0?Math.round(N/b):0,_=Math.floor(S/60),C=S%60,M=_>0?`${_}m ${C}s`:`${C}s`,F=t.smart_search_start||0,E=o.filter(a=>a.event==="smart_search_step"),L=t.smart_search_complete||0,U=t.smart_search_abandon||0,B=t.use_selection||0,h={};E.forEach(a=>{const n=`Step ${a.metadata?.stepNumber??"?"}: ${a.metadata?.stepName??"Unknown"}`;h[n]||(h[n]={total:0,skip:0,select:0,manual:0}),h[n].total++;const p=a.metadata?.action||"select";h[n][p]!==void 0&&h[n][p]++});const $=Object.entries(i).sort((a,n)=>n[1]-a[1]).slice(0,10),q=Object.entries({search:"Normal Search",smart_search_start:"Smart Search",package_view:"Package Views",cart_add:"Cart Add",ocr_scan:"OCR Scan",feedback_submit:"Feedback"}).map(([a,n])=>({label:n,count:t[a]||0})).sort((a,n)=>n.count-a.count),O=Object.entries(s).map(([a,n])=>({screen:a,count:n})).sort((a,n)=>n.count-a.count);return{totalEvents:o.length,todayCount:k,uniqueUsers:u.size,byCat:t,featureUsage:q,screenTraffic:O,topSearches:$,sessionCount:b,avgSessionDurationStr:M,funnel:{starts:F,completed:L,abandoned:U,used:B},stepBreakdown:h}},[o]),j=m.useMemo(()=>o.slice(0,50),[o]),v=t=>{if(!t)return"-";const s=t.toDate?.()??(t.seconds?new Date(t.seconds*1e3):null);if(!s)return"-";try{return X(s,"dd MMM, hh:mm a")}catch{return"-"}};return e.jsxs(Z,{children:[e.jsxs("div",{className:"act-header",children:[e.jsxs("div",{children:[e.jsx("h1",{children:"Activity"}),e.jsx("p",{style:{color:"var(--text-secondary)",marginTop:4},children:"App-wide user behavior & funnel analytics"})]}),e.jsx("div",{className:"act-range-pills",children:[1,7,14,30].map(t=>e.jsx("button",{className:`act-pill ${c===t?"active":""}`,onClick:()=>g(t),children:t===1?"Today":`${t}D`},t))})]}),x&&e.jsxs("div",{style:{padding:"2rem",textAlign:"center",color:"var(--text-secondary)"},children:[e.jsxs("div",{className:"act-loading-dots",children:[e.jsx("span",{}),e.jsx("span",{}),e.jsx("span",{})]}),e.jsx("p",{style:{marginTop:"0.75rem",fontSize:"0.9rem"},children:"Loading events…"})]}),e.jsxs("div",{className:`act-content ${d?"act-fade-out":"act-fade-in"}`,children:[!x&&r&&e.jsxs(e.Fragment,{children:[e.jsxs("div",{className:"act-cards",children:[e.jsxs("div",{className:"act-stat-card",children:[e.jsx(ee,{size:20,color:"var(--primary-blue)"}),e.jsxs("div",{children:[e.jsx("p",{children:"Total Events"}),e.jsx("h3",{children:r.totalEvents.toLocaleString()})]})]}),e.jsxs("div",{className:"act-stat-card",children:[e.jsx(w,{size:20,color:"#10b981"}),e.jsxs("div",{children:[e.jsx("p",{children:"Events Today"}),e.jsx("h3",{children:r.todayCount.toLocaleString()})]})]}),e.jsxs("div",{className:"act-stat-card",children:[e.jsx(G,{size:20,color:"#8b5cf6"}),e.jsxs("div",{children:[e.jsx("p",{children:"Active Users"}),e.jsx("h3",{children:r.uniqueUsers})]})]}),e.jsxs("div",{className:"act-stat-card",children:[e.jsx(y,{size:20,color:"#ec4899"}),e.jsxs("div",{children:[e.jsx("p",{children:"Total Sessions"}),e.jsx("h3",{children:r.sessionCount.toLocaleString()})]})]}),e.jsxs("div",{className:"act-stat-card",children:[e.jsx(w,{size:20,color:"#f43f5e"}),e.jsxs("div",{children:[e.jsx("p",{children:"Avg Duration"}),e.jsx("h3",{children:r.avgSessionDurationStr})]})]}),e.jsxs("div",{className:"act-stat-card",children:[e.jsx(T,{size:20,color:"#f59e0b"}),e.jsxs("div",{children:[e.jsx("p",{children:"Searches"}),e.jsx("h3",{children:(r.byCat.search||0)+(r.byCat.smart_search_start||0)})]})]})]}),e.jsxs("div",{className:"act-row",children:[e.jsxs("div",{className:"card act-section",children:[e.jsxs("h2",{children:[e.jsx(ae,{size:18})," Feature Usage"]}),e.jsx("div",{className:"act-bar-chart",children:r.featureUsage.map(t=>{const s=r.featureUsage[0]?.count||1,i=Math.round(t.count/s*100);return e.jsxs("div",{className:"act-bar-row",children:[e.jsx("span",{className:"act-bar-label",children:t.label}),e.jsx("div",{className:"act-bar-track",children:e.jsx("div",{className:"act-bar-fill",style:{width:`${i}%`}})}),e.jsx("span",{className:"act-bar-count",children:t.count})]},t.label)})})]}),e.jsxs("div",{className:"card act-section",children:[e.jsxs("h2",{children:[e.jsx(y,{size:18})," Screen Traffic"]}),e.jsxs("table",{className:"act-table",children:[e.jsx("thead",{children:e.jsxs("tr",{children:[e.jsx("th",{children:"Screen"}),e.jsx("th",{children:"Visits"}),e.jsx("th",{children:"%"})]})}),e.jsx("tbody",{children:r.screenTraffic.map(t=>{const s=r.screenTraffic.reduce((i,u)=>i+u.count,0);return e.jsxs("tr",{children:[e.jsx("td",{style:{fontWeight:600,textTransform:"capitalize"},children:t.screen.replace("_"," ")}),e.jsx("td",{children:t.count}),e.jsxs("td",{children:[s>0?Math.round(t.count/s*100):0,"%"]})]},t.screen)})})]})]})]}),e.jsxs("div",{className:"card act-section",children:[e.jsxs("h2",{children:[e.jsx(re,{size:18})," Smart Search Funnel"]}),r.funnel.starts===0?e.jsx("p",{style:{color:"var(--text-secondary)",padding:"1rem 0"},children:"No smart search data for this period."}):e.jsxs(e.Fragment,{children:[e.jsx("div",{className:"act-funnel",children:[{label:"Started",value:r.funnel.starts,color:"#3b82f6"},{label:"Completed",value:r.funnel.completed,color:"#10b981"},{label:"Used Selection",value:r.funnel.used,color:"#8b5cf6"},{label:"Abandoned",value:r.funnel.abandoned,color:"#ef4444"}].map((t,s,i)=>e.jsxs("div",{className:"act-funnel-stage",children:[e.jsx("div",{className:"act-funnel-bar",style:{width:`${Math.max(8,t.value/r.funnel.starts*100)}%`,backgroundColor:t.color},children:e.jsx("span",{children:t.value})}),e.jsxs("div",{className:"act-funnel-label",children:[t.label,e.jsxs("span",{className:"act-funnel-pct",children:[r.funnel.starts>0?Math.round(t.value/r.funnel.starts*100):0,"%"]})]}),s<i.length-1&&s<2&&e.jsx("div",{className:"act-funnel-arrow",children:e.jsx(te,{size:14})})]},t.label))}),Object.keys(r.stepBreakdown).length>0&&e.jsxs(e.Fragment,{children:[e.jsx("h3",{style:{margin:"1.2rem 0 0.5rem",fontSize:"0.95rem",fontWeight:700},children:"Step Breakdown"}),e.jsx("div",{style:{maxHeight:"230px",overflowY:"auto",borderRadius:"8px",border:"1px solid #e2e8f0"},children:e.jsxs("table",{className:"act-table",style:{marginBottom:0},children:[e.jsx("thead",{style:{position:"sticky",top:0,background:"var(--bg-surface)",zIndex:1},children:e.jsxs("tr",{children:[e.jsx("th",{children:"Step"}),e.jsx("th",{children:"Interactions"}),e.jsx("th",{children:"Selected"}),e.jsx("th",{children:"Skipped"}),e.jsx("th",{children:"Manual"})]})}),e.jsx("tbody",{children:Object.entries(r.stepBreakdown).map(([t,s])=>e.jsxs("tr",{children:[e.jsx("td",{style:{fontWeight:600},children:t}),e.jsx("td",{children:s.total}),e.jsx("td",{style:{color:"#10b981"},children:s.select}),e.jsx("td",{style:{color:"#f59e0b"},children:s.skip}),e.jsx("td",{style:{color:"#8b5cf6"},children:s.manual})]},t))})]})})]})]})]}),e.jsxs("div",{className:"act-row",children:[e.jsxs("div",{className:"card act-section",children:[e.jsxs("h2",{children:[e.jsx(T,{size:18})," Top Searches"]}),r.topSearches.length===0?e.jsx("p",{style:{color:"var(--text-secondary)",padding:"1rem 0"},children:"No search data."}):e.jsxs("table",{className:"act-table",children:[e.jsx("thead",{children:e.jsxs("tr",{children:[e.jsx("th",{children:"#"}),e.jsx("th",{children:"Query"}),e.jsx("th",{children:"Count"})]})}),e.jsx("tbody",{children:r.topSearches.map(([t,s],i)=>e.jsxs("tr",{children:[e.jsx("td",{style:{color:"var(--text-secondary)",fontWeight:700},children:i+1}),e.jsx("td",{style:{fontWeight:600},children:t}),e.jsx("td",{children:s})]},t))})]})]}),e.jsxs("div",{className:"card act-section",children:[e.jsxs("h2",{children:[e.jsx(w,{size:18})," Recent Activity"]}),e.jsx("div",{className:"act-feed",children:j.map(t=>e.jsxs("div",{className:"act-feed-item",children:[e.jsx("span",{className:`act-event-badge ${t.event?.includes("abandon")?"danger":t.event?.includes("complete")||t.event?.includes("use_selection")?"success":""}`,children:t.event}),e.jsx("span",{className:"act-feed-screen",children:t.screen}),t.metadata?.query&&e.jsxs("span",{className:"act-feed-meta",children:['"',t.metadata.query,'"']}),t.metadata?.packageCode&&e.jsx("span",{className:"act-feed-meta",children:t.metadata.packageCode}),e.jsx("span",{className:"act-feed-time",children:v(t.timestamp)})]},t.id))})]})]})]}),!x&&!r&&e.jsxs("div",{style:{padding:"3rem",textAlign:"center",color:"var(--text-secondary)"},children:[e.jsx(y,{size:48,style:{marginBottom:16,opacity:.3}}),e.jsx("p",{children:"No activity data yet. Events will appear here as users interact with the app."})]})]}),e.jsx("style",{children:`
        /* ── Fade transition ─────────────────────────────────── */
        .act-content {
          will-change: opacity, transform;
        }
        @keyframes actFadeIn {
          from { opacity: 0; transform: translateY(6px); }
          to   { opacity: 1; transform: translateY(0); }
        }
        @keyframes actFadeOut {
          from { opacity: 1; transform: translateY(0); }
          to   { opacity: 0; transform: translateY(-4px); }
        }
        .act-fade-in  { animation: actFadeIn  0.22s cubic-bezier(0.4,0,0.2,1) both; }
        .act-fade-out { animation: actFadeOut 0.18s cubic-bezier(0.4,0,0.2,1) both; }

        /* ── Loading dots ────────────────────────────────────── */
        .act-loading-dots { display: flex; justify-content: center; gap: 6px; }
        .act-loading-dots span {
          width: 8px; height: 8px; border-radius: 50%;
          background: var(--primary-blue); opacity: 0.3;
          animation: dotPulse 1.2s ease-in-out infinite;
        }
        .act-loading-dots span:nth-child(2) { animation-delay: 0.2s; }
        .act-loading-dots span:nth-child(3) { animation-delay: 0.4s; }
        @keyframes dotPulse {
          0%, 80%, 100% { opacity: 0.3; transform: scale(0.8); }
          40%            { opacity: 1;   transform: scale(1);   }
        }

        /* ── Header ──────────────────────────────────────────── */
        .act-header {
          display: flex;
          justify-content: space-between;
          align-items: center;
          margin-bottom: 1.25rem;
          flex-wrap: wrap;
          gap: 0.75rem;
        }
        .act-header h1 { font-size: 1.5rem; }

        /* ── Range pills ─────────────────────────────────────── */
        .act-range-pills {
          display: flex;
          gap: 0.35rem;
          flex-wrap: wrap;
        }
        .act-pill {
          padding: 0.45rem 1rem;
          border-radius: 999px;
          border: 1.5px solid var(--border-color);
          background: var(--bg-surface-hover);
          color: var(--text-main);
          font-size: 0.85rem;
          font-weight: 600;
          cursor: pointer;
          min-width: 52px;
          text-align: center;
          transition:
            background 0.25s cubic-bezier(0.4,0,0.2,1),
            border-color 0.25s cubic-bezier(0.4,0,0.2,1),
            color 0.25s cubic-bezier(0.4,0,0.2,1),
            box-shadow 0.25s cubic-bezier(0.4,0,0.2,1),
            transform 0.15s cubic-bezier(0.4,0,0.2,1);
        }
        .act-pill:hover:not(.active) {
          border-color: var(--primary-blue);
          color: var(--primary-blue);
          background: var(--sidebar-hover);
        }
        .act-pill:active { transform: scale(0.94); }
        .act-pill.active {
          background: var(--primary-blue);
          color: white;
          border-color: var(--primary-blue);
          box-shadow: 0 2px 8px rgba(37,99,235,0.25);
        }

        /* ── Summary cards ───────────────────────────────────── */
        .act-cards {
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(160px, 1fr));
          gap: 0.85rem;
          margin-bottom: 1.25rem;
        }
        .act-stat-card {
          display: flex;
          align-items: center;
          gap: 0.75rem;
          padding: 1rem 1.15rem;
          background: var(--bg-surface);
          border: 1px solid var(--border-color);
          border-radius: var(--radius-lg, 12px);
          box-shadow: 0 1px 3px rgba(0,0,0,0.04);
        }
        .act-stat-card p { color: var(--text-secondary); font-size: 0.8rem; margin: 0; }
        .act-stat-card h3 { margin: 0.15rem 0 0; font-size: 1.35rem; }

        /* ── Two-column row ──────────────────────────────────── */
        .act-row {
          display: grid;
          grid-template-columns: 1fr 1fr;
          gap: 1rem;
          margin-bottom: 1rem;
        }

        /* ── Section cards ───────────────────────────────────── */
        .act-section { padding: 1.15rem; }
        .act-section h2 {
          display: flex; align-items: center; gap: 0.5rem;
          font-size: 1rem; font-weight: 700; margin: 0 0 0.85rem;
        }

        /* ── Bar chart ───────────────────────────────────────── */
        .act-bar-chart { display: flex; flex-direction: column; gap: 0.55rem; }
        .act-bar-row  { display: flex; align-items: center; gap: 0.5rem; }
        .act-bar-label { width: 110px; font-size: 0.8rem; font-weight: 600; flex-shrink: 0; }
        .act-bar-track { flex: 1; height: 18px; background: var(--sidebar-hover); border-radius: 6px; overflow: hidden; }
        .act-bar-fill  { height: 100%; background: var(--primary-blue); border-radius: 6px; transition: width 0.45s cubic-bezier(0.4,0,0.2,1); min-width: 2px; }
        .act-bar-count { width: 36px; text-align: right; font-weight: 700; font-size: 0.82rem; color: var(--text-secondary); }

        /* ── Tables ──────────────────────────────────────────── */
        .act-table { width: 100%; border-collapse: collapse; font-size: 0.85rem; }
        .act-table th {
          text-align: left; padding: 0.5rem 0.6rem;
          border-bottom: 2px solid var(--border-color);
          color: var(--text-secondary); font-size: 0.72rem;
          font-weight: 700; text-transform: uppercase; letter-spacing: 0.04em;
        }
        .act-table td { padding: 0.5rem 0.6rem; border-bottom: 1px solid var(--border-color); }

        /* ── Funnel ──────────────────────────────────────────── */
        .act-funnel { display: flex; flex-direction: column; gap: 0.65rem; margin-top: 0.5rem; }
        .act-funnel-stage { position: relative; }
        .act-funnel-bar {
          height: 32px; border-radius: 8px;
          display: flex; align-items: center; padding: 0 12px;
          color: white; font-weight: 700; font-size: 0.85rem;
          transition: width 0.5s cubic-bezier(0.4,0,0.2,1);
        }
        .act-funnel-label {
          display: flex; align-items: center; gap: 0.4rem;
          margin-top: 2px; font-size: 0.8rem; font-weight: 600; color: #334155;
        }
        .act-funnel-pct { color: var(--text-secondary); font-weight: 500; }
        .act-funnel-arrow { display: none; }

        /* ── Activity feed ───────────────────────────────────── */
        .act-feed {
          display: flex; flex-direction: column; gap: 0.35rem;
          max-height: 230px; overflow-y: auto;
          border: 1px solid var(--border-color); border-radius: 8px; padding: 0.25rem 0;
        }
        .act-feed-item {
          display: flex; align-items: center; gap: 0.45rem;
          padding: 0.4rem 0.6rem;
          border-bottom: 1px solid var(--border-color); flex-wrap: wrap;
        }
        .act-event-badge {
          display: inline-block; padding: 0.15rem 0.55rem;
          border-radius: 999px; font-size: 0.72rem; font-weight: 700;
          background: rgba(59, 130, 246, 0.15); color: #60A5FA; white-space: nowrap;
        }
        .act-event-badge.danger  { background: rgba(239, 68, 68, 0.15); color: #FCA5A5; }
        .act-event-badge.success { background: rgba(16, 185, 129, 0.15); color: #34D399; }
        .act-feed-screen { font-size: 0.75rem; color: var(--text-secondary); font-weight: 600; text-transform: capitalize; }
        .act-feed-meta {
          font-size: 0.74rem; color: #64748b; font-style: italic;
          max-width: 120px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap;
        }
        .act-feed-time { margin-left: auto; font-size: 0.7rem; color: var(--text-secondary); white-space: nowrap; }

        /* ══════════════════════════════════════════════════════
           MOBILE  (≤ 640px)
           ══════════════════════════════════════════════════════ */
        @media (max-width: 640px) {
          .act-header {
            flex-direction: column;
            align-items: flex-start;
            gap: 0.6rem;
            margin-bottom: 1rem;
          }
          .act-header h1 { font-size: 1.25rem; }
          .act-header p  { font-size: 0.82rem; }

          .act-range-pills { width: 100%; justify-content: space-between; gap: 0.25rem; }
          .act-pill { flex: 1; padding: 0.5rem 0.4rem; font-size: 0.8rem; min-width: 0; }

          .act-cards {
            grid-template-columns: 1fr 1fr;
            gap: 0.6rem;
          }
          .act-stat-card { padding: 0.75rem 0.85rem; gap: 0.55rem; }
          .act-stat-card h3 { font-size: 1.15rem; }
          .act-stat-card p  { font-size: 0.73rem; }

          .act-row { grid-template-columns: 1fr; gap: 0.75rem; }

          .act-section { padding: 0.85rem; }
          .act-section h2 { font-size: 0.92rem; }

          .act-bar-label { width: 85px; font-size: 0.75rem; }
          .act-bar-track { height: 14px; }
          .act-bar-count { font-size: 0.75rem; width: 28px; }

          .act-table { font-size: 0.78rem; }
          .act-table th { font-size: 0.68rem; padding: 0.4rem 0.45rem; }
          .act-table td { padding: 0.4rem 0.45rem; }

          .act-funnel-bar { height: 26px; font-size: 0.78rem; }
          .act-funnel-label { font-size: 0.75rem; }

          .act-feed { max-height: 200px; }
          .act-feed-item { gap: 0.35rem; padding: 0.35rem 0.5rem; }
          .act-event-badge { font-size: 0.68rem; padding: 0.1rem 0.4rem; }
          .act-feed-meta { max-width: 90px; }
          .act-feed-time { font-size: 0.65rem; }
        }

        /* ══════════════════════════════════════════════════════
           TABLET  (641px – 900px)
           ══════════════════════════════════════════════════════ */
        @media (min-width: 641px) and (max-width: 900px) {
          .act-row { grid-template-columns: 1fr; }
          .act-cards { grid-template-columns: repeat(2, 1fr); }
          .act-bar-label { width: 100px; }
        }
      `})]})};export{be as default};
