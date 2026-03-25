import{j as e,d as M}from"./index-BOi7fKke.js";import{b as p}from"./charts-DfZyhr68.js";import{T as E,q as U,l as q,k as L,w as B,m as F,n as $}from"./firebase-CxJuFEAJ.js";import{L as O,U as R,A as j}from"./Layout-QyFHYUON.js";import{t as W,c as I,s as w,f as V}from"./format-DkB8xYvv.js";import{c as f}from"./icon-AMQit6jK.js";import{S as v}from"./search-Br_ZoLhK.js";const Q=f("ArrowRight",[["path",{d:"M5 12h14",key:"1ays0h"}],["path",{d:"m12 5 7 7-7 7",key:"xquz4c"}]]);const Z=f("BarChart3",[["path",{d:"M3 3v18h18",key:"1s2lah"}],["path",{d:"M18 17V9",key:"2bz60n"}],["path",{d:"M13 17V5",key:"1frdt8"}],["path",{d:"M8 17v-3",key:"17ska0"}]]);const y=f("Clock",[["circle",{cx:"12",cy:"12",r:"10",key:"1mglay"}],["polyline",{points:"12 6 12 12 16 14",key:"68esgv"}]]);const P=f("TrendingDown",[["polyline",{points:"22 17 13.5 8.5 8.5 13.5 2 7",key:"1r2t7k"}],["polyline",{points:"16 17 22 17 22 11",key:"11uiuu"}]]);const G=f("Zap",[["polygon",{points:"13 2 3 14 12 14 11 22 21 10 12 10 13 2",key:"45s27k"}]]);function H(l,o){const c=W(l);return isNaN(o)?I(l,NaN):(o&&c.setDate(c.getDate()+o),c)}function J(l,o){return H(l,-o)}const K=(l=7)=>{const[o,c]=p.useState([]),[x,s]=p.useState(!0);return p.useEffect(()=>{const u=E.fromDate(w(J(new Date,l))),b=U(F(M,"app_events"),B("timestamp",">=",u),L("timestamp","desc"),q(5e3)),t=$(b,r=>{const i=r.docs.map(d=>({id:d.id,...d.data()}));c(i),s(!1)},()=>s(!1));return()=>t()},[l]),{events:o,loading:x}},ce=()=>{const[l,o]=p.useState(7),{events:c,loading:x}=K(l),s=p.useMemo(()=>{if(!c.length)return null;const t={},r={},i={},d=new Set;let g=0;const k=w(new Date).getTime();c.forEach(a=>{t[a.event]=(t[a.event]||0)+1,a.screen&&(r[a.screen]=(r[a.screen]||0)+1),a.userId&&d.add(a.userId);const n=a.timestamp?.toDate?.()??(a.timestamp?.seconds?new Date(a.timestamp.seconds*1e3):null);if(n&&n.getTime()>=k&&g++,(a.event==="search"||a.event==="smart_search_start")&&a.metadata?.query){const m=a.metadata.query.toLowerCase().trim();m&&(i[m]=(i[m]||0)+1)}});const N=t.smart_search_start||0,S=c.filter(a=>a.event==="smart_search_step"),z=t.smart_search_complete||0,_=t.smart_search_abandon||0,C=t.use_selection||0,h={};S.forEach(a=>{const n=`Step ${a.metadata?.stepNumber??"?"}: ${a.metadata?.stepName??"Unknown"}`;h[n]||(h[n]={total:0,skip:0,select:0,manual:0}),h[n].total++;const m=a.metadata?.action||"select";h[n][m]!==void 0&&h[n][m]++});const T=Object.entries(i).sort((a,n)=>n[1]-a[1]).slice(0,10),D=Object.entries({search:"Normal Search",smart_search_start:"Smart Search",package_view:"Package Views",cart_add:"Cart Add",ocr_scan:"OCR Scan",feedback_submit:"Feedback"}).map(([a,n])=>({label:n,count:t[a]||0})).sort((a,n)=>n.count-a.count),A=Object.entries(r).map(([a,n])=>({screen:a,count:n})).sort((a,n)=>n.count-a.count);return{totalEvents:c.length,todayCount:g,uniqueUsers:d.size,byCat:t,featureUsage:D,screenTraffic:A,topSearches:T,funnel:{starts:N,completed:z,abandoned:_,used:C},stepBreakdown:h}},[c]),u=p.useMemo(()=>c.slice(0,50),[c]),b=t=>{if(!t)return"-";const r=t.toDate?.()??(t.seconds?new Date(t.seconds*1e3):null);if(!r)return"-";try{return V(r,"dd MMM, hh:mm a")}catch{return"-"}};return e.jsxs(O,{children:[e.jsxs("div",{className:"act-header",children:[e.jsxs("div",{children:[e.jsx("h1",{children:"Activity"}),e.jsx("p",{style:{color:"var(--text-secondary)",marginTop:4},children:"App-wide user behavior & funnel analytics"})]}),e.jsx("div",{className:"act-range-pills",children:[1,7,14,30].map(t=>e.jsx("button",{className:`act-pill ${l===t?"active":""}`,onClick:()=>o(t),children:t===1?"Today":`${t}D`},t))})]}),x&&e.jsx("div",{style:{padding:"2rem",textAlign:"center",color:"var(--text-secondary)"},children:"Loading events..."}),!x&&s&&e.jsxs(e.Fragment,{children:[e.jsxs("div",{className:"act-cards",children:[e.jsxs("div",{className:"act-stat-card",children:[e.jsx(G,{size:20,color:"var(--primary-blue)"}),e.jsxs("div",{children:[e.jsx("p",{children:"Total Events"}),e.jsx("h3",{children:s.totalEvents.toLocaleString()})]})]}),e.jsxs("div",{className:"act-stat-card",children:[e.jsx(y,{size:20,color:"#10b981"}),e.jsxs("div",{children:[e.jsx("p",{children:"Events Today"}),e.jsx("h3",{children:s.todayCount.toLocaleString()})]})]}),e.jsxs("div",{className:"act-stat-card",children:[e.jsx(R,{size:20,color:"#8b5cf6"}),e.jsxs("div",{children:[e.jsx("p",{children:"Active Users"}),e.jsx("h3",{children:s.uniqueUsers})]})]}),e.jsxs("div",{className:"act-stat-card",children:[e.jsx(v,{size:20,color:"#f59e0b"}),e.jsxs("div",{children:[e.jsx("p",{children:"Searches"}),e.jsx("h3",{children:(s.byCat.search||0)+(s.byCat.smart_search_start||0)})]})]})]}),e.jsxs("div",{className:"act-row",children:[e.jsxs("div",{className:"card act-section",children:[e.jsxs("h2",{children:[e.jsx(Z,{size:18})," Feature Usage"]}),e.jsx("div",{className:"act-bar-chart",children:s.featureUsage.map(t=>{const r=s.featureUsage[0]?.count||1,i=Math.round(t.count/r*100);return e.jsxs("div",{className:"act-bar-row",children:[e.jsx("span",{className:"act-bar-label",children:t.label}),e.jsx("div",{className:"act-bar-track",children:e.jsx("div",{className:"act-bar-fill",style:{width:`${i}%`}})}),e.jsx("span",{className:"act-bar-count",children:t.count})]},t.label)})})]}),e.jsxs("div",{className:"card act-section",children:[e.jsxs("h2",{children:[e.jsx(j,{size:18})," Screen Traffic"]}),e.jsxs("table",{className:"act-table",children:[e.jsx("thead",{children:e.jsxs("tr",{children:[e.jsx("th",{children:"Screen"}),e.jsx("th",{children:"Visits"}),e.jsx("th",{children:"%"})]})}),e.jsx("tbody",{children:s.screenTraffic.map(t=>{const r=s.screenTraffic.reduce((i,d)=>i+d.count,0);return e.jsxs("tr",{children:[e.jsx("td",{style:{fontWeight:600,textTransform:"capitalize"},children:t.screen.replace("_"," ")}),e.jsx("td",{children:t.count}),e.jsxs("td",{children:[r>0?Math.round(t.count/r*100):0,"%"]})]},t.screen)})})]})]})]}),e.jsxs("div",{className:"card act-section",children:[e.jsxs("h2",{children:[e.jsx(P,{size:18})," Smart Search Funnel"]}),s.funnel.starts===0?e.jsx("p",{style:{color:"var(--text-secondary)",padding:"1rem 0"},children:"No smart search data for this period."}):e.jsxs(e.Fragment,{children:[e.jsx("div",{className:"act-funnel",children:[{label:"Started",value:s.funnel.starts,color:"#3b82f6"},{label:"Completed",value:s.funnel.completed,color:"#10b981"},{label:"Used Selection",value:s.funnel.used,color:"#8b5cf6"},{label:"Abandoned",value:s.funnel.abandoned,color:"#ef4444"}].map((t,r,i)=>e.jsxs("div",{className:"act-funnel-stage",children:[e.jsx("div",{className:"act-funnel-bar",style:{width:`${Math.max(8,t.value/s.funnel.starts*100)}%`,backgroundColor:t.color},children:e.jsx("span",{children:t.value})}),e.jsxs("div",{className:"act-funnel-label",children:[t.label,e.jsxs("span",{className:"act-funnel-pct",children:[s.funnel.starts>0?Math.round(t.value/s.funnel.starts*100):0,"%"]})]}),r<i.length-1&&r<2&&e.jsx("div",{className:"act-funnel-arrow",children:e.jsx(Q,{size:14})})]},t.label))}),Object.keys(s.stepBreakdown).length>0&&e.jsxs(e.Fragment,{children:[e.jsx("h3",{style:{margin:"1.2rem 0 0.5rem",fontSize:"0.95rem",fontWeight:700},children:"Step Breakdown"}),e.jsxs("table",{className:"act-table",children:[e.jsx("thead",{children:e.jsxs("tr",{children:[e.jsx("th",{children:"Step"}),e.jsx("th",{children:"Interactions"}),e.jsx("th",{children:"Selected"}),e.jsx("th",{children:"Skipped"}),e.jsx("th",{children:"Manual"})]})}),e.jsx("tbody",{children:Object.entries(s.stepBreakdown).map(([t,r])=>e.jsxs("tr",{children:[e.jsx("td",{style:{fontWeight:600},children:t}),e.jsx("td",{children:r.total}),e.jsx("td",{style:{color:"#10b981"},children:r.select}),e.jsx("td",{style:{color:"#f59e0b"},children:r.skip}),e.jsx("td",{style:{color:"#8b5cf6"},children:r.manual})]},t))})]})]})]})]}),e.jsxs("div",{className:"act-row",children:[e.jsxs("div",{className:"card act-section",children:[e.jsxs("h2",{children:[e.jsx(v,{size:18})," Top Searches"]}),s.topSearches.length===0?e.jsx("p",{style:{color:"var(--text-secondary)",padding:"1rem 0"},children:"No search data."}):e.jsxs("table",{className:"act-table",children:[e.jsx("thead",{children:e.jsxs("tr",{children:[e.jsx("th",{children:"#"}),e.jsx("th",{children:"Query"}),e.jsx("th",{children:"Count"})]})}),e.jsx("tbody",{children:s.topSearches.map(([t,r],i)=>e.jsxs("tr",{children:[e.jsx("td",{style:{color:"var(--text-secondary)",fontWeight:700},children:i+1}),e.jsx("td",{style:{fontWeight:600},children:t}),e.jsx("td",{children:r})]},t))})]})]}),e.jsxs("div",{className:"card act-section",children:[e.jsxs("h2",{children:[e.jsx(y,{size:18})," Recent Activity"]}),e.jsx("div",{className:"act-feed",children:u.map(t=>e.jsxs("div",{className:"act-feed-item",children:[e.jsx("span",{className:`act-event-badge ${t.event?.includes("abandon")?"danger":t.event?.includes("complete")||t.event?.includes("use_selection")?"success":""}`,children:t.event}),e.jsx("span",{className:"act-feed-screen",children:t.screen}),t.metadata?.query&&e.jsxs("span",{className:"act-feed-meta",children:['"',t.metadata.query,'"']}),t.metadata?.packageCode&&e.jsx("span",{className:"act-feed-meta",children:t.metadata.packageCode}),e.jsx("span",{className:"act-feed-time",children:b(t.timestamp)})]},t.id))})]})]})]}),!x&&!s&&e.jsxs("div",{style:{padding:"3rem",textAlign:"center",color:"var(--text-secondary)"},children:[e.jsx(j,{size:48,style:{marginBottom:16,opacity:.3}}),e.jsx("p",{children:"No activity data yet. Events will appear here as users interact with the app."})]}),e.jsx("style",{children:`
        .act-header {
          display: flex;
          justify-content: space-between;
          align-items: center;
          margin-bottom: 1.25rem;
          flex-wrap: wrap;
          gap: 0.75rem;
        }
        .act-range-pills {
          display: flex;
          gap: 0.35rem;
        }
        .act-pill {
          padding: 0.35rem 0.85rem;
          border-radius: 999px;
          border: 1px solid var(--border-color);
          background: var(--bg-secondary, #f8fafc);
          font-size: 0.82rem;
          font-weight: 600;
          cursor: pointer;
          transition: all 0.15s;
        }
        .act-pill:hover { border-color: var(--primary-blue); color: var(--primary-blue); }
        .act-pill.active {
          background: var(--primary-blue);
          color: white;
          border-color: var(--primary-blue);
        }

        .act-cards {
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
          gap: 0.85rem;
          margin-bottom: 1.25rem;
        }
        .act-stat-card {
          display: flex;
          align-items: center;
          gap: 0.75rem;
          padding: 1rem 1.15rem;
          background: white;
          border: 1px solid var(--border-color);
          border-radius: var(--radius-lg, 12px);
          box-shadow: 0 1px 3px rgba(0,0,0,0.04);
        }
        .act-stat-card p {
          color: var(--text-secondary);
          font-size: 0.8rem;
          margin: 0;
        }
        .act-stat-card h3 {
          margin: 0.15rem 0 0;
          font-size: 1.4rem;
        }

        .act-row {
          display: grid;
          grid-template-columns: 1fr 1fr;
          gap: 1rem;
          margin-bottom: 1rem;
        }
        @media (max-width: 900px) {
          .act-row { grid-template-columns: 1fr; }
        }

        .act-section {
          padding: 1.15rem;
        }
        .act-section h2 {
          display: flex;
          align-items: center;
          gap: 0.5rem;
          font-size: 1rem;
          font-weight: 700;
          margin: 0 0 0.85rem;
        }

        /* Bar chart */
        .act-bar-chart { display: flex; flex-direction: column; gap: 0.55rem; }
        .act-bar-row { display: flex; align-items: center; gap: 0.5rem; }
        .act-bar-label { width: 120px; font-size: 0.82rem; font-weight: 600; flex-shrink: 0; }
        .act-bar-track { flex: 1; height: 20px; background: #f1f5f9; border-radius: 6px; overflow: hidden; }
        .act-bar-fill { height: 100%; background: var(--primary-blue); border-radius: 6px; transition: width 0.4s ease; min-width: 2px; }
        .act-bar-count { width: 40px; text-align: right; font-weight: 700; font-size: 0.85rem; color: var(--text-secondary); }

        /* Table */
        .act-table { width: 100%; border-collapse: collapse; font-size: 0.85rem; }
        .act-table th {
          text-align: left;
          padding: 0.5rem 0.6rem;
          border-bottom: 2px solid #e2e8f0;
          color: var(--text-secondary);
          font-size: 0.75rem;
          font-weight: 700;
          text-transform: uppercase;
          letter-spacing: 0.04em;
        }
        .act-table td {
          padding: 0.5rem 0.6rem;
          border-bottom: 1px solid #f1f5f9;
        }

        /* Funnel */
        .act-funnel {
          display: flex;
          flex-direction: column;
          gap: 0.65rem;
          margin-top: 0.5rem;
        }
        .act-funnel-stage { position: relative; }
        .act-funnel-bar {
          height: 32px;
          border-radius: 8px;
          display: flex;
          align-items: center;
          padding: 0 12px;
          color: white;
          font-weight: 700;
          font-size: 0.85rem;
          transition: width 0.5s ease;
        }
        .act-funnel-label {
          display: flex;
          align-items: center;
          gap: 0.4rem;
          margin-top: 2px;
          font-size: 0.8rem;
          font-weight: 600;
          color: #334155;
        }
        .act-funnel-pct {
          color: var(--text-secondary);
          font-weight: 500;
        }
        .act-funnel-arrow {
          display: none;
        }

        /* Activity feed */
        .act-feed {
          display: flex;
          flex-direction: column;
          gap: 0.35rem;
          max-height: 400px;
          overflow-y: auto;
        }
        .act-feed-item {
          display: flex;
          align-items: center;
          gap: 0.45rem;
          padding: 0.4rem 0;
          border-bottom: 1px solid #f8fafc;
          flex-wrap: wrap;
        }
        .act-event-badge {
          display: inline-block;
          padding: 0.15rem 0.55rem;
          border-radius: 999px;
          font-size: 0.72rem;
          font-weight: 700;
          background: #dbeafe;
          color: #1d4ed8;
          white-space: nowrap;
        }
        .act-event-badge.danger { background: #fee2e2; color: #b91c1c; }
        .act-event-badge.success { background: #d1fae5; color: #047857; }
        .act-feed-screen {
          font-size: 0.75rem;
          color: var(--text-secondary);
          font-weight: 600;
          text-transform: capitalize;
        }
        .act-feed-meta {
          font-size: 0.75rem;
          color: #64748b;
          font-style: italic;
          max-width: 130px;
          overflow: hidden;
          text-overflow: ellipsis;
          white-space: nowrap;
        }
        .act-feed-time {
          margin-left: auto;
          font-size: 0.7rem;
          color: var(--text-secondary);
          white-space: nowrap;
        }
      `})]})};export{ce as default};
