import{u as L,j as e,z as u,d as N}from"./index-64friYcj.js";import{b as l}from"./charts-DfZyhr68.js";import{u as z,d as w,j as y}from"./firebase-CxJuFEAJ.js";import{L as C,B as M}from"./Layout-ByaDDseU.js";import{D as q,a as D,M as I,u as _}from"./useExport-CfZ3hv9D.js";import{u as O}from"./useFirestore-DKW-C8fM.js";import{g as W,G as E,a as P}from"./aiUsage-HnbpuUTv.js";import{c as $}from"./icon-AMQit6jK.js";import{f as d}from"./format-DkB8xYvv.js";import"./excel-VTUIx_NK.js";const B=$("RotateCcw",[["path",{d:"M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8",key:"1357e3"}],["path",{d:"M3 3v5h5",key:"1xhq8a"}]]),ee=()=>{const{data:f,loading:b}=O("users"),{exportToExcel:v}=_(),{user:g}=L(),[x,k]=l.useState(""),[c,U]=l.useState(""),[h,j]=l.useState(null),r=l.useMemo(()=>f.filter(t=>t.role!=="super_admin").map(t=>{const s=W(t);return{...t,aiToday:s.todayUsed,aiTokensToday:s.todayTokensUsed,aiTotalRequestsUsed:s.totalRequestsUsed,aiTotalTokensUsed:s.totalTokensUsed,aiPromptTokensUsed:s.promptTokensUsed,aiCompletionTokensUsed:s.completionTokensUsed,aiSmartSearchRequests:s.smartSearchRequests,aiOcrRequests:s.ocrRequests,aiLimit:s.dailyLimit,aiRemaining:s.remaining,aiResetCount:s.resetCount,aiLastUsedAt:s.lastUsedAt,aiUtilization:s.dailyLimit>0?Math.round(s.todayUsed/s.dailyLimit*100):0}}),[f]),R=async t=>{if(g?.role!=="super_admin"){u.error("Only Super Admin can reset tokens.");return}const s=20,i=t.fullName||t.email||"this user";if(window.confirm(`Reset tokens for ${i}? This will add +${s} bonus tokens.`))try{const n=P();await z(w(N,"users",t.id),{[`aiUsage.daily.${n}.bonusRequests`]:y(s),"aiUsage.resetCount":y(1),aiResetCount:y(1)}),u.success(`Token reset applied (+${s})`)}catch(n){console.error("Failed to reset tokens:",n),u.error("Failed to reset tokens.")}},T=l.useMemo(()=>r.filter(t=>{const s=x.toLowerCase(),i=(t.fullName||"").toLowerCase().includes(s)||(t.email||"").toLowerCase().includes(s)||(t.department||"").toLowerCase().includes(s),n=c===""?!0:c==="at_limit"?t.aiRemaining===0:c==="under_50"?t.aiUtilization<50:t.aiUtilization>=50;return i&&n}),[r,x,c]),a=l.useMemo(()=>h&&r.find(t=>t.id===h)||null,[r,h]),p=l.useMemo(()=>{const t=r.reduce((o,m)=>o+m.aiTotalRequestsUsed,0),s=r.reduce((o,m)=>o+m.aiTotalTokensUsed,0),i=r.reduce((o,m)=>o+m.aiLimit,0),n=r.filter(o=>o.aiRemaining===0).length;return{totalRequests:t,totalTokens:s,totalLimit:i,atLimit:n,utilization:i>0?Math.round(t/i*100):0}},[r]),S=async()=>{const t=T.map(s=>({Name:s.fullName||"-",Email:s.email||"-",Department:s.department||"-",Role:s.role||"user","AI Requests Today":s.aiToday,"AI Tokens Today":s.aiTokensToday,"AI Total Requests":s.aiTotalRequestsUsed,"AI Total Tokens Used":s.aiTotalTokensUsed,"AI Prompt Tokens":s.aiPromptTokensUsed,"AI Completion Tokens":s.aiCompletionTokensUsed,"AI Smart Search Requests":s.aiSmartSearchRequests,"AI OCR Requests":s.aiOcrRequests,"AI Daily Limit":s.aiLimit,"AI Utilization %":s.aiUtilization,"AI Reset Count":s.aiResetCount,LastLogin:s.lastLogin&&typeof s.lastLogin.toDate=="function"?d(s.lastLogin.toDate(),"dd MMM yyyy, h:mm a"):"-"}));await v(t,`MediPackages_AI_Usage_${d(new Date,"yyyy-MM-dd")}`)},A=[{header:"#",width:"40px",render:(t,s)=>e.jsx("span",{style:{color:"var(--text-secondary)",fontSize:"0.85rem"},children:s+1})},{header:"User Info",accessor:"fullName",render:t=>e.jsxs("div",{style:{display:"flex",flexDirection:"column",gap:"2px"},children:[e.jsx("strong",{style:{fontSize:"0.92rem"},children:t.fullName||"-"}),e.jsx("span",{style:{fontSize:"0.78rem",color:"var(--text-secondary)"},children:t.email||"-"}),e.jsx("span",{style:{fontSize:"0.68rem",color:"var(--primary-blue)",fontWeight:700,textTransform:"uppercase",letterSpacing:"0.05em"},children:t.role||"user"})]})},{header:"AI Requests",accessor:"aiToday",render:t=>e.jsxs("div",{style:{display:"flex",flexDirection:"column",gap:"3px"},children:[e.jsxs("span",{style:{fontWeight:600,fontSize:"0.95rem",color:"var(--primary-blue)"},children:[t.aiToday," ",e.jsx("span",{style:{fontSize:"0.70rem",color:"var(--text-secondary)",fontWeight:500},children:"TODAY"})]}),e.jsxs("span",{style:{fontSize:"0.8rem",color:"var(--text-secondary)",fontWeight:500},children:[t.aiTotalRequestsUsed," ",e.jsx("span",{style:{fontSize:"0.70rem"},children:"TOTAL"})]})]})},{header:"Tokens Used",accessor:"aiTokensToday",render:t=>e.jsxs("div",{style:{display:"flex",flexDirection:"column",gap:"3px"},children:[e.jsxs("span",{style:{fontWeight:600,fontSize:"0.90rem"},children:[t.aiTokensToday," ",e.jsx("span",{style:{fontSize:"0.70rem",color:"var(--text-secondary)",fontWeight:500},children:"TODAY"})]}),e.jsxs("span",{style:{fontSize:"0.8rem",color:"var(--text-secondary)",fontWeight:500},children:[t.aiTotalTokensUsed," ",e.jsx("span",{style:{fontSize:"0.70rem"},children:"TOTAL"})]})]})},{header:"Daily Limit",accessor:"aiUtilization",render:t=>{const s=t.aiUtilization,i=s>=90?"#ef4444":s>=75?"#f59e0b":"var(--primary-blue)";return e.jsxs("div",{style:{display:"flex",flexDirection:"column",gap:"6px",minWidth:"110px"},children:[e.jsxs("div",{style:{display:"flex",justifyContent:"space-between",alignItems:"baseline"},children:[e.jsxs("span",{style:{fontSize:"0.85rem",fontWeight:700,color:s>=90?"#ef4444":"inherit"},children:[s,"%"]}),e.jsxs("span",{style:{color:"var(--text-secondary)",fontSize:"0.72rem",fontWeight:600},children:[t.aiRemaining," left"]})]}),e.jsx("div",{style:{height:"6px",width:"100%",backgroundColor:"#e2e8f0",borderRadius:"4px",overflow:"hidden"},children:e.jsx("div",{style:{height:"100%",width:`${Math.min(100,s)}%`,backgroundColor:i,transition:"width 0.4s ease"}})})]})}},{header:"Last Used",accessor:"aiLastUsedAt",render:t=>{const s=t.aiLastUsedAt;if(!s)return e.jsx("span",{style:{color:"var(--text-secondary)"},children:"-"});let i="-";if(typeof s.toDate=="function")i=d(s.toDate(),"dd MMM, hh:mm a");else try{i=d(new Date(s),"dd MMM, hh:mm a")}catch{return e.jsx("span",{style:{color:"var(--text-secondary)"},children:"-"})}return e.jsx("span",{style:{fontSize:"0.82rem",color:"var(--text-secondary)",fontWeight:500},children:i})}},{header:"Action",accessor:"action",render:t=>e.jsxs("div",{style:{display:"flex",gap:"0.4rem"},children:[e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:()=>j(t.id),title:"View AI details",children:"Details"}),g?.role==="super_admin"&&e.jsx("button",{className:"btn btn-danger btn-sm",onClick:()=>R(t),title:"Reset tokens",style:{backgroundColor:"transparent",color:"#ef4444",border:"1px solid #fee2e2"},children:"Reset"})]})}];return e.jsxs(C,{children:[e.jsxs("div",{className:"page-header",children:[e.jsx("div",{children:e.jsx("h1",{children:"AI Usage"})}),e.jsxs("button",{className:"btn btn-success",onClick:S,children:[e.jsx(q,{size:16,style:{marginRight:8}})," Export AI Report"]})]}),e.jsxs("div",{className:"stats-grid",children:[e.jsxs("div",{className:"card mini-stat",children:[e.jsx(M,{size:20}),e.jsxs("div",{children:[e.jsx("p",{children:"Total AI Requests (All Time)"}),e.jsx("h3",{children:p.totalRequests})]})]}),e.jsxs("div",{className:"card mini-stat",children:[e.jsx(E,{size:20}),e.jsxs("div",{children:[e.jsx("p",{children:"Total Tokens Used (All Time)"}),e.jsx("h3",{children:p.totalTokens})]})]}),e.jsxs("div",{className:"card mini-stat",children:[e.jsx(B,{size:20}),e.jsxs("div",{children:[e.jsx("p",{children:"Users At Limit"}),e.jsx("h3",{children:p.atLimit})]})]})]}),e.jsxs("div",{className:"toolbar card",style:{marginBottom:"1rem"},children:[e.jsx("div",{className:"search-box",children:e.jsx("input",{type:"text",placeholder:"Search by name, email, department",value:x,onChange:t=>k(t.target.value)})}),e.jsxs("select",{value:c,onChange:t=>U(t.target.value),children:[e.jsx("option",{value:"",children:"All Usage States"}),e.jsx("option",{value:"at_limit",children:"At Limit"}),e.jsx("option",{value:"under_50",children:"Under 50%"}),e.jsx("option",{value:"over_50",children:"50% and Above"})]})]}),e.jsxs("div",{className:"card",children:[e.jsx(D,{columns:A,data:T}),b&&e.jsx("div",{style:{padding:"1rem"},children:"Loading AI usage..."})]}),e.jsx(I,{isOpen:!!h,onClose:()=>j(null),title:"AI Usage Details",children:a&&e.jsxs("div",{className:"details-wrap",children:[e.jsxs("div",{className:"details-identity",children:[e.jsx("h3",{children:a.fullName||"Unknown User"}),e.jsx("p",{children:a.email||"-"}),e.jsxs("div",{className:"identity-tags",children:[e.jsx("span",{className:"tag",children:a.role||"user"}),e.jsx("span",{className:"tag",children:a.department||"No Department"})]})]}),e.jsxs("div",{className:"details-grid",children:[e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Total Requests"}),e.jsx("strong",{children:a.aiTotalRequestsUsed})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Total Tokens"}),e.jsx("strong",{children:a.aiTotalTokensUsed})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Requests Today"}),e.jsx("strong",{children:a.aiToday})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Tokens Today"}),e.jsx("strong",{children:a.aiTokensToday})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Daily Limit"}),e.jsx("strong",{children:a.aiLimit})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Remaining"}),e.jsx("strong",{children:a.aiRemaining})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Prompt Tokens"}),e.jsx("strong",{children:a.aiPromptTokensUsed})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Completion Tokens"}),e.jsx("strong",{children:a.aiCompletionTokensUsed})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Smart Searches"}),e.jsx("strong",{children:a.aiSmartSearchRequests})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"OCR Requests"}),e.jsx("strong",{children:a.aiOcrRequests})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Reset Count"}),e.jsx("strong",{children:a.aiResetCount})]}),e.jsxs("div",{className:"metric-card wide",children:[e.jsx("label",{children:"Last Used"}),e.jsx("strong",{children:(()=>{const t=a.aiLastUsedAt;if(!t)return"-";if(typeof t.toDate=="function")return d(t.toDate(),"dd MMM yyyy, hh:mm:ss a");try{return d(new Date(t),"dd MMM yyyy, hh:mm:ss a")}catch{return"-"}})()})]})]})]})}),e.jsx("style",{children:`
        .page-header {
          display: flex;
          justify-content: space-between;
          align-items: center;
          margin-bottom: 1rem;
          gap: 1rem;
          flex-wrap: wrap;
        }

        .subtitle {
          color: var(--text-secondary);
          margin-top: 0.25rem;
        }

        .stats-grid {
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
          gap: 1rem;
          margin-bottom: 1rem;
        }

        .mini-stat {
          display: flex;
          align-items: center;
          gap: 0.75rem;
        }

        .mini-stat p {
          color: var(--text-secondary);
          font-size: 0.85rem;
          margin: 0;
        }

        .mini-stat h3 {
          margin: 0.15rem 0 0;
        }

        .toolbar {
          display: flex;
          gap: 0.75rem;
          align-items: center;
          flex-wrap: wrap;
        }

        .search-box {
          position: relative;
          flex: 1;
          min-width: 240px;
        }

        .search-box input {
          width: 100%;
          padding: 0.5rem;
          border: 1px solid var(--border-color);
          border-radius: var(--radius-md);
        }

        select {
          padding: 0.5rem;
          border: 1px solid var(--border-color);
          border-radius: var(--radius-md);
          background: white;
        }

        .details-wrap {
          display: flex;
          flex-direction: column;
          gap: 1rem;
        }

        .details-identity {
          background: #f8fafc;
          border: 1px solid #e2e8f0;
          border-radius: 12px;
          padding: 0.9rem 1rem;
        }

        .details-identity h3 {
          margin: 0;
          font-size: 1.1rem;
        }

        .details-identity p {
          margin: 0.25rem 0 0.5rem;
          color: #64748b;
          font-size: 0.92rem;
        }

        .identity-tags {
          display: flex;
          gap: 0.45rem;
          flex-wrap: wrap;
        }

        .tag {
          background: #dbeafe;
          color: #1d4ed8;
          border-radius: 999px;
          padding: 0.2rem 0.55rem;
          font-size: 0.78rem;
          font-weight: 600;
          text-transform: capitalize;
        }

        .details-grid {
          display: grid;
          grid-template-columns: 1fr 1fr;
          gap: 0.7rem;
        }

        .metric-card {
          border: 1px solid #e2e8f0;
          border-radius: 10px;
          padding: 0.65rem 0.75rem;
          background: #ffffff;
          display: flex;
          flex-direction: column;
          gap: 0.3rem;
        }

        .metric-card label {
          font-size: 0.75rem;
          font-weight: 700;
          color: #64748b;
          text-transform: uppercase;
          letter-spacing: 0.03em;
        }

        .metric-card strong {
          font-size: 1rem;
          color: #0f172a;
          line-height: 1.25;
          word-break: break-word;
        }

        .metric-card.wide {
          grid-column: span 2;
        }

        @media (max-width: 768px) {
          .details-grid {
            grid-template-columns: 1fr;
          }

          .metric-card.wide {
            grid-column: span 1;
          }
        }
      `})]})};export{ee as default};
