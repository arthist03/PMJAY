import{u as w,j as e,z as x,d as A}from"./index-Bd0WW0V5.js";import{b as d}from"./charts-DfZyhr68.js";import{u as q,d as C,j as g}from"./firebase-CIpdghYP.js";import{L as M,B as S}from"./Layout-DdXz_6jo.js";import{D as z,a as I,M as D,u as _}from"./useExport-DgfLLS2r.js";import{u as E}from"./useFirestore-BQ6D7964.js";import{g as O,G as P,a as $}from"./aiUsage-CWMbm6Aw.js";import{c as B}from"./icon-AMQit6jK.js";import{f as l}from"./format-BoZgcMxb.js";import"./excel-VTUIx_NK.js";const F=B("RotateCcw",[["path",{d:"M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8",key:"1357e3"}],["path",{d:"M3 3v5h5",key:"1xhq8a"}]]),ee=()=>{const{data:j,loading:b}=E("users"),{exportToExcel:U}=_(),{user:f}=w(),[u,k]=d.useState(""),[c,R]=d.useState(""),[h,y]=d.useState(null),i=d.useMemo(()=>j.filter(a=>a.role!=="super_admin").map(a=>{const s=O(a);return{...a,aiToday:s.todayUsed,aiTokensToday:s.todayTokensUsed,aiTotalRequestsUsed:s.totalRequestsUsed,aiTotalTokensUsed:s.totalTokensUsed,aiPromptTokensUsed:s.promptTokensUsed,aiCompletionTokensUsed:s.completionTokensUsed,aiSmartSearchRequests:s.smartSearchRequests,aiOcrRequests:s.ocrRequests,aiLimit:s.dailyLimit,aiRemaining:s.remaining,aiResetCount:s.resetCount,aiLastUsedAt:s.lastUsedAt,aiUtilization:s.dailyLimit>0?Math.round(s.todayUsed/s.dailyLimit*100):0}}),[j]),v=async a=>{if(f?.role!=="super_admin"){x.error("Only Super Admin can reset tokens.");return}const s=20,r=a.fullName||a.email||"this user";if(window.confirm(`Reset tokens for ${r}? This will add +${s} bonus tokens.`))try{const n=$();await q(C(A,"users",a.id),{[`aiUsage.daily.${n}.bonusRequests`]:g(s),"aiUsage.resetCount":g(1),aiResetCount:g(1)}),x.success(`Token reset applied (+${s})`)}catch(n){console.error("Failed to reset tokens:",n),x.error("Failed to reset tokens.")}},T=d.useMemo(()=>i.filter(a=>{const s=u.toLowerCase(),r=(a.fullName||"").toLowerCase().includes(s)||(a.email||"").toLowerCase().includes(s)||(a.department||"").toLowerCase().includes(s),n=c===""?!0:c==="at_limit"?a.aiRemaining===0:c==="under_50"?a.aiUtilization<50:a.aiUtilization>=50;return r&&n}),[i,u,c]),t=d.useMemo(()=>h&&i.find(a=>a.id===h)||null,[i,h]),p=d.useMemo(()=>{const a=i.reduce((o,m)=>o+m.aiTotalRequestsUsed,0),s=i.reduce((o,m)=>o+m.aiTotalTokensUsed,0),r=i.reduce((o,m)=>o+m.aiLimit,0),n=i.filter(o=>o.aiRemaining===0).length;return{totalRequests:a,totalTokens:s,totalLimit:r,atLimit:n,utilization:r>0?Math.round(a/r*100):0}},[i]),N=async()=>{const a=T.map(s=>({Name:s.fullName||"-",Email:s.email||"-",Department:s.department||"-",Role:s.role||"user","AI Requests Today":s.aiToday,"AI Tokens Today":s.aiTokensToday,"AI Total Requests":s.aiTotalRequestsUsed,"AI Total Tokens Used":s.aiTotalTokensUsed,"AI Prompt Tokens":s.aiPromptTokensUsed,"AI Completion Tokens":s.aiCompletionTokensUsed,"AI Smart Search Requests":s.aiSmartSearchRequests,"AI OCR Requests":s.aiOcrRequests,"AI Daily Limit":s.aiLimit,"AI Utilization %":s.aiUtilization,"AI Reset Count":s.aiResetCount,LastLogin:s.lastLogin&&typeof s.lastLogin.toDate=="function"?l(s.lastLogin.toDate(),"dd MMM yyyy, h:mm a"):"-"}));await U(a,`MediPackages_AI_Usage_${l(new Date,"yyyy-MM-dd")}`)},L=[{header:"#",width:"50px",render:(a,s)=>s+1},{header:"Name",accessor:"fullName",render:a=>a.fullName||"-"},{header:"Role",accessor:"role",render:a=>a.role||"user"},{header:"Total Requests",accessor:"aiTotalRequestsUsed"},{header:"Total Tokens Used",accessor:"aiTotalTokensUsed"},{header:"Last Used",accessor:"aiLastUsedAt",render:a=>{const s=a.aiLastUsedAt;if(!s)return"-";if(typeof s.toDate=="function")return l(s.toDate(),"dd MMM, hh:mm:ss a");try{return l(new Date(s),"dd MMM, hh:mm:ss a")}catch{return"-"}}},{header:"Utilization",accessor:"aiUtilization",render:a=>`${a.aiUtilization}%`},{header:"Action",accessor:"action",render:a=>e.jsxs("div",{style:{display:"flex",gap:"0.4rem"},children:[e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:()=>y(a.id),title:"View AI details",children:"Details"}),f?.role==="super_admin"&&e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:()=>v(a),title:"Reset tokens",children:"Reset"})]})}];return e.jsxs(M,{children:[e.jsxs("div",{className:"page-header",children:[e.jsx("div",{children:e.jsx("h1",{children:"AI Usage"})}),e.jsxs("button",{className:"btn btn-success",onClick:N,children:[e.jsx(z,{size:16,style:{marginRight:8}})," Export AI Report"]})]}),e.jsxs("div",{className:"stats-grid",children:[e.jsxs("div",{className:"card mini-stat",children:[e.jsx(S,{size:20}),e.jsxs("div",{children:[e.jsx("p",{children:"Total AI Requests (All Time)"}),e.jsx("h3",{children:p.totalRequests})]})]}),e.jsxs("div",{className:"card mini-stat",children:[e.jsx(P,{size:20}),e.jsxs("div",{children:[e.jsx("p",{children:"Total Tokens Used (All Time)"}),e.jsx("h3",{children:p.totalTokens})]})]}),e.jsxs("div",{className:"card mini-stat",children:[e.jsx(F,{size:20}),e.jsxs("div",{children:[e.jsx("p",{children:"Users At Limit"}),e.jsx("h3",{children:p.atLimit})]})]})]}),e.jsxs("div",{className:"toolbar card",style:{marginBottom:"1rem"},children:[e.jsx("div",{className:"search-box",children:e.jsx("input",{type:"text",placeholder:"Search by name, email, department",value:u,onChange:a=>k(a.target.value)})}),e.jsxs("select",{value:c,onChange:a=>R(a.target.value),children:[e.jsx("option",{value:"",children:"All Usage States"}),e.jsx("option",{value:"at_limit",children:"At Limit"}),e.jsx("option",{value:"under_50",children:"Under 50%"}),e.jsx("option",{value:"over_50",children:"50% and Above"})]})]}),e.jsxs("div",{className:"card",children:[e.jsx(I,{columns:L,data:T}),b&&e.jsx("div",{style:{padding:"1rem"},children:"Loading AI usage..."})]}),e.jsx(D,{isOpen:!!h,onClose:()=>y(null),title:"AI Usage Details",children:t&&e.jsxs("div",{className:"details-wrap",children:[e.jsxs("div",{className:"details-identity",children:[e.jsx("h3",{children:t.fullName||"Unknown User"}),e.jsx("p",{children:t.email||"-"}),e.jsxs("div",{className:"identity-tags",children:[e.jsx("span",{className:"tag",children:t.role||"user"}),e.jsx("span",{className:"tag",children:t.department||"No Department"})]})]}),e.jsxs("div",{className:"details-grid",children:[e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Total Requests"}),e.jsx("strong",{children:t.aiTotalRequestsUsed})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Total Tokens"}),e.jsx("strong",{children:t.aiTotalTokensUsed})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Requests Today"}),e.jsx("strong",{children:t.aiToday})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Tokens Today"}),e.jsx("strong",{children:t.aiTokensToday})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Daily Limit"}),e.jsx("strong",{children:t.aiLimit})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Remaining"}),e.jsx("strong",{children:t.aiRemaining})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Prompt Tokens"}),e.jsx("strong",{children:t.aiPromptTokensUsed})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Completion Tokens"}),e.jsx("strong",{children:t.aiCompletionTokensUsed})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Smart Searches"}),e.jsx("strong",{children:t.aiSmartSearchRequests})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"OCR Requests"}),e.jsx("strong",{children:t.aiOcrRequests})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Reset Count"}),e.jsx("strong",{children:t.aiResetCount})]}),e.jsxs("div",{className:"metric-card wide",children:[e.jsx("label",{children:"Last Used"}),e.jsx("strong",{children:(()=>{const a=t.aiLastUsedAt;if(!a)return"-";if(typeof a.toDate=="function")return l(a.toDate(),"dd MMM yyyy, hh:mm:ss a");try{return l(new Date(a),"dd MMM yyyy, hh:mm:ss a")}catch{return"-"}})()})]})]})]})}),e.jsx("style",{children:`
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
