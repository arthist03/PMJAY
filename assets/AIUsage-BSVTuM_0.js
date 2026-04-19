import{u as E,j as e,z as i,d as u}from"./index-Bk409Rww.js";import{b as l}from"./charts-DfZyhr68.js";import{u as f,d as y,j}from"./firebase-CxJuFEAJ.js";import{L as O,B}from"./Layout-C8N9UTrp.js";import{D as F,a as $,M as P,u as G}from"./useExport-Bth3uMiR.js";import{u as V}from"./useFirestore-BrrM-GNU.js";import{g as K,G as Y,a as H}from"./aiUsage-De3EY9ic.js";import{c as J}from"./icon-AMQit6jK.js";import{f as m}from"./format-DkB8xYvv.js";import"./excel-VTUIx_NK.js";const Q=J("RotateCcw",[["path",{d:"M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8",key:"1357e3"}],["path",{d:"M3 3v5h5",key:"1xhq8a"}]]),le=()=>{const{data:v,loading:N}=V("users"),{exportToExcel:L}=G(),{user:h}=E(),[b,z]=l.useState(""),[x,C]=l.useState(""),[n,S]=l.useState(null),[w,g]=l.useState(!1),[k,R]=l.useState(""),o=l.useMemo(()=>v.filter(t=>t.role!=="super_admin").map(t=>{const s=K(t);return{...t,aiToday:s.todayUsed,aiTokensToday:s.todayTokensUsed,aiTotalRequestsUsed:s.totalRequestsUsed,aiTotalTokensUsed:s.totalTokensUsed,aiPromptTokensUsed:s.promptTokensUsed,aiCompletionTokensUsed:s.completionTokensUsed,aiSmartSearchRequests:s.smartSearchRequests,aiOcrRequests:s.ocrRequests,aiLimit:s.dailyLimit,aiRemaining:s.remaining,aiResetCount:s.resetCount,aiLastUsedAt:s.lastUsedAt,aiUtilization:s.dailyLimit>0?Math.round(s.todayTokensUsed/s.dailyLimit*100):0,streakData:t.streak||{}}}),[v]),A=async t=>{if(h?.role!=="super_admin"){i.error("Only Super Admin can reset tokens.");return}const s=5e4,a=t.fullName||t.email||"this user";if(window.confirm(`Reset tokens for ${a}? This will add +${s} bonus tokens.`))try{const d=H();await f(y(u,"users",t.id),{[`aiUsage.daily.${d}.bonusRequests`]:j(s),"aiUsage.resetCount":j(1),aiResetCount:j(1)}),i.success(`Token reset applied (+${s})`)}catch(d){console.error("Failed to reset tokens:",d),i.error("Failed to reset tokens.")}},D=async()=>{if(!n||k==="")return;const t=parseInt(k,10);if(isNaN(t)||t<1){i.error("Enter a valid limit greater than 0.");return}try{await f(y(u,"users",n),{aiLimit:t}),i.success(`User AI limit updated to ${t}`),g(!1)}catch(s){console.error(s),i.error("Failed to update limit.")}},I=async()=>{if(window.confirm("Reset this user's streak to 0?"))try{await f(y(u,"users",n),{"streak.currentStreak":0}),i.success("Streak reset to 0")}catch{i.error("Failed to reset streak")}},M=async()=>{const t=prompt("Enter bonus tokens to grant (e.g. 5000):","5000");if(!t)return;const s=parseInt(t,10);if(isNaN(s)||s<=0){i.error("Invalid amount");return}try{await f(y(u,"users",n),{"streak.bonusTokens":j(s)}),i.success(`Granted ${s} bonus tokens`)}catch{i.error("Failed to grant bonus")}},q=async()=>{const t=prompt("Enter new streak days (0-3):","3");if(!t)return;const s=parseInt(t,10);if(isNaN(s)||s<0){i.error("Invalid days");return}try{await f(y(u,"users",n),{"streak.currentStreak":s}),i.success(`Streak set to ${s} days`)}catch{i.error("Failed to update streak")}},U=l.useMemo(()=>o.filter(t=>{const s=b.toLowerCase(),a=(t.fullName||"").toLowerCase().includes(s)||(t.email||"").toLowerCase().includes(s)||(t.department||"").toLowerCase().includes(s),d=x===""?!0:x==="at_limit"?t.aiRemaining===0:x==="under_50"?t.aiUtilization<50:t.aiUtilization>=50;return a&&d}),[o,b,x]),r=l.useMemo(()=>n&&o.find(t=>t.id===n)||null,[o,n]),T=l.useMemo(()=>{const t=o.reduce((c,p)=>c+p.aiTotalRequestsUsed,0),s=o.reduce((c,p)=>c+p.aiTotalTokensUsed,0),a=o.reduce((c,p)=>c+p.aiLimit,0),d=o.filter(c=>c.aiRemaining===0).length;return{totalRequests:t,totalTokens:s,totalLimit:a,atLimit:d,utilization:a>0?Math.round(s/a*100):0}},[o]),W=async()=>{const t=U.map(s=>({Name:s.fullName||"-",Email:s.email||"-",Department:s.department||"-",Role:s.role||"user","AI Requests Today":s.aiToday,"AI Tokens Today":s.aiTokensToday,"AI Total Requests":s.aiTotalRequestsUsed,"AI Total Tokens Used":s.aiTotalTokensUsed,"AI Prompt Tokens":s.aiPromptTokensUsed,"AI Completion Tokens":s.aiCompletionTokensUsed,"AI Smart Search Requests":s.aiSmartSearchRequests,"AI OCR Requests":s.aiOcrRequests,"AI Daily Limit":s.aiLimit,"AI Utilization %":s.aiUtilization,"AI Reset Count":s.aiResetCount,LastLogin:s.lastLogin&&typeof s.lastLogin.toDate=="function"?m(s.lastLogin.toDate(),"dd MMM yyyy, h:mm a"):"-"}));await L(t,`MediPackages_AI_Usage_${m(new Date,"yyyy-MM-dd")}`)},_=[{header:"#",width:"40px",render:(t,s)=>e.jsx("span",{style:{color:"var(--text-secondary)",fontSize:"0.85rem"},children:s+1})},{header:"User Info",accessor:"fullName",render:t=>e.jsxs("div",{style:{display:"flex",flexDirection:"column",gap:"2px"},children:[e.jsx("strong",{style:{fontSize:"0.92rem"},children:t.fullName||"-"}),e.jsx("span",{style:{fontSize:"0.78rem",color:"var(--text-secondary)"},children:t.email||"-"}),e.jsx("span",{style:{fontSize:"0.68rem",color:"var(--primary-blue)",fontWeight:700,textTransform:"uppercase",letterSpacing:"0.05em"},children:t.role||"user"})]})},{header:"AI Requests",accessor:"aiToday",render:t=>e.jsxs("div",{style:{display:"flex",flexDirection:"column",gap:"3px"},children:[e.jsxs("span",{style:{fontWeight:600,fontSize:"0.95rem",color:"var(--primary-blue)"},children:[t.aiToday," ",e.jsx("span",{style:{fontSize:"0.70rem",color:"var(--text-secondary)",fontWeight:500},children:"TODAY"})]}),e.jsxs("span",{style:{fontSize:"0.8rem",color:"var(--text-secondary)",fontWeight:500},children:[t.aiTotalRequestsUsed," ",e.jsx("span",{style:{fontSize:"0.70rem"},children:"TOTAL"})]})]})},{header:"Tokens Used",accessor:"aiTokensToday",render:t=>e.jsxs("div",{style:{display:"flex",flexDirection:"column",gap:"3px"},children:[e.jsxs("span",{style:{fontWeight:600,fontSize:"0.90rem"},children:[t.aiTokensToday," ",e.jsx("span",{style:{fontSize:"0.70rem",color:"var(--text-secondary)",fontWeight:500},children:"TODAY"})]}),e.jsxs("span",{style:{fontSize:"0.8rem",color:"var(--text-secondary)",fontWeight:500},children:[t.aiTotalTokensUsed," ",e.jsx("span",{style:{fontSize:"0.70rem"},children:"TOTAL"})]})]})},{header:"Daily Limit",accessor:"aiUtilization",render:t=>{const s=t.aiUtilization,a=s>=90?"#ef4444":s>=75?"#f59e0b":"var(--primary-blue)";return e.jsxs("div",{style:{display:"flex",flexDirection:"column",gap:"6px",minWidth:"110px"},children:[e.jsxs("div",{style:{display:"flex",justifyContent:"space-between",alignItems:"baseline"},children:[e.jsxs("span",{style:{fontSize:"0.85rem",fontWeight:700,color:s>=90?"#ef4444":"inherit"},children:[s,"%"]}),e.jsxs("span",{style:{color:"var(--text-secondary)",fontSize:"0.72rem",fontWeight:600},children:[t.aiRemaining," left"]})]}),e.jsx("div",{style:{height:"6px",width:"100%",backgroundColor:"#e2e8f0",borderRadius:"4px",overflow:"hidden"},children:e.jsx("div",{style:{height:"100%",width:`${Math.min(100,s)}%`,backgroundColor:a,transition:"width 0.4s ease"}})})]})}},{header:"Last Used",accessor:"aiLastUsedAt",render:t=>{const s=t.aiLastUsedAt;if(!s)return e.jsx("span",{style:{color:"var(--text-secondary)"},children:"-"});let a="-";if(typeof s.toDate=="function")a=m(s.toDate(),"dd MMM, hh:mm a");else try{a=m(new Date(s),"dd MMM, hh:mm a")}catch{return e.jsx("span",{style:{color:"var(--text-secondary)"},children:"-"})}return e.jsx("span",{style:{fontSize:"0.82rem",color:"var(--text-secondary)",fontWeight:500},children:a})}},{header:"Action",accessor:"action",render:t=>e.jsxs("div",{style:{display:"flex",gap:"0.4rem"},children:[e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:()=>S(t.id),title:"View AI details",children:"Details"}),h?.role==="super_admin"&&e.jsx("button",{className:"btn btn-danger btn-sm",onClick:()=>A(t),title:"Reset tokens",style:{backgroundColor:"transparent",color:"#ef4444",border:"1px solid #fee2e2"},children:"Reset"})]})}];return e.jsxs(O,{children:[e.jsxs("div",{className:"page-header",children:[e.jsx("div",{children:e.jsx("h1",{children:"AI Usage"})}),e.jsxs("button",{className:"btn btn-success",onClick:W,children:[e.jsx(F,{size:16,style:{marginRight:8}})," Export AI Report"]})]}),e.jsxs("div",{className:"stats-grid",children:[e.jsxs("div",{className:"card mini-stat",children:[e.jsx(B,{size:20}),e.jsxs("div",{children:[e.jsx("p",{children:"Total AI Requests (All Time)"}),e.jsx("h3",{children:T.totalRequests})]})]}),e.jsxs("div",{className:"card mini-stat",children:[e.jsx(Y,{size:20}),e.jsxs("div",{children:[e.jsx("p",{children:"Total Tokens Used (All Time)"}),e.jsx("h3",{children:T.totalTokens})]})]}),e.jsxs("div",{className:"card mini-stat",children:[e.jsx(Q,{size:20}),e.jsxs("div",{children:[e.jsx("p",{children:"Users At Limit"}),e.jsx("h3",{children:T.atLimit})]})]})]}),e.jsxs("div",{className:"toolbar card",style:{marginBottom:"1rem"},children:[e.jsx("div",{className:"search-box",children:e.jsx("input",{type:"text",placeholder:"Search by name, email, department",value:b,onChange:t=>z(t.target.value)})}),e.jsxs("select",{value:x,onChange:t=>C(t.target.value),children:[e.jsx("option",{value:"",children:"All Usage States"}),e.jsx("option",{value:"at_limit",children:"At Limit"}),e.jsx("option",{value:"under_50",children:"Under 50%"}),e.jsx("option",{value:"over_50",children:"50% and Above"})]})]}),e.jsxs("div",{className:"card",children:[e.jsx($,{columns:_,data:U}),N&&e.jsx("div",{style:{padding:"1rem"},children:"Loading AI usage..."})]}),e.jsx(P,{isOpen:!!n,onClose:()=>{S(null),g(!1)},title:"AI Usage Details",children:r&&e.jsxs("div",{className:"details-wrap",children:[e.jsxs("div",{className:"details-identity",children:[e.jsx("h3",{children:r.fullName||"Unknown User"}),e.jsx("p",{children:r.email||"-"}),e.jsxs("div",{className:"identity-tags",children:[e.jsx("span",{className:"tag",children:r.role||"user"}),e.jsx("span",{className:"tag",children:r.department||"No Department"})]})]}),e.jsxs("div",{className:"details-grid",children:[e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Total Requests"}),e.jsx("strong",{children:r.aiTotalRequestsUsed})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Total Tokens"}),e.jsx("strong",{children:r.aiTotalTokensUsed})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Requests Today"}),e.jsx("strong",{children:r.aiToday})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Tokens Today"}),e.jsx("strong",{children:r.aiTokensToday})]}),e.jsx("div",{className:"metric-card",style:h?.role==="super_admin"?{gridColumn:"1 / -1",padding:"0.85rem"}:{},children:h?.role==="super_admin"?e.jsxs(e.Fragment,{children:[e.jsx("label",{style:{marginBottom:"6px"},children:"Daily Limit Override"}),w?e.jsxs("div",{style:{display:"flex",gap:"0.5rem",marginTop:"4px"},children:[e.jsx("input",{type:"number",value:k,onChange:t=>R(t.target.value),style:{width:"80px",padding:"0.35rem",borderRadius:"6px",border:"1px solid var(--border-color)"}}),e.jsx("button",{onClick:D,className:"btn btn-success btn-sm",children:"Save"}),e.jsx("button",{onClick:()=>g(!1),className:"btn btn-secondary btn-sm",style:{background:"#f1f5f9",color:"#475569"},children:"Cancel"})]}):e.jsxs("div",{style:{display:"flex",gap:"0.75rem",alignItems:"center",marginTop:"2px"},children:[e.jsxs("strong",{style:{fontSize:"1.1rem"},children:[r.aiLimit," ",e.jsx("span",{style:{fontSize:"0.75rem",color:"#64748b",fontWeight:500},children:"tokens/day"})]}),e.jsx("button",{onClick:()=>{R(r.aiLimit),g(!0)},className:"btn btn-secondary btn-sm",style:{padding:"0.2rem 0.5rem",background:"#e0e7ff",color:"#4338ca",border:"none"},children:"Edit"})]})]}):e.jsxs(e.Fragment,{children:[e.jsx("label",{children:"Daily Limit"}),e.jsx("strong",{children:r.aiLimit})]})}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Remaining"}),e.jsx("strong",{children:r.aiRemaining})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Prompt Tokens"}),e.jsx("strong",{children:r.aiPromptTokensUsed})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Completion Tokens"}),e.jsx("strong",{children:r.aiCompletionTokensUsed})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Smart Searches"}),e.jsx("strong",{children:r.aiSmartSearchRequests})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"OCR Requests"}),e.jsx("strong",{children:r.aiOcrRequests})]}),e.jsxs("div",{className:"metric-card",children:[e.jsx("label",{children:"Reset Count"}),e.jsx("strong",{children:r.aiResetCount})]}),e.jsxs("div",{className:"metric-card wide",children:[e.jsx("label",{children:"Last Used"}),e.jsx("strong",{children:(()=>{const t=r.aiLastUsedAt;if(!t)return"-";if(typeof t.toDate=="function")return m(t.toDate(),"dd MMM yyyy, hh:mm:ss a");try{return m(new Date(t),"dd MMM yyyy, hh:mm:ss a")}catch{return"-"}})()})]})]}),h?.role==="super_admin"&&e.jsxs("div",{style:{marginTop:"1.5rem",background:"#f8fafc",padding:"1rem",borderRadius:"12px",border:"1px solid #e2e8f0"},children:[e.jsx("h4",{style:{margin:"0 0 1rem 0",display:"flex",alignItems:"center",gap:"0.5rem",fontSize:"1rem",color:"#0f172a"},children:"🔥 Streak & Bonus Management"}),e.jsxs("div",{style:{display:"grid",gridTemplateColumns:"1fr 1fr",gap:"1rem",marginBottom:"1rem"},children:[e.jsxs("div",{style:{display:"flex",flexDirection:"column"},children:[e.jsx("span",{style:{fontSize:"0.75rem",fontWeight:600,color:"#64748b",textTransform:"uppercase"},children:"Current Streak"}),e.jsxs("strong",{style:{fontSize:"1.1rem"},children:[r.streakData?.currentStreak||0," days"]})]}),e.jsxs("div",{style:{display:"flex",flexDirection:"column"},children:[e.jsx("span",{style:{fontSize:"0.75rem",fontWeight:600,color:"#64748b",textTransform:"uppercase"},children:"Bonus Tokens"}),e.jsx("strong",{style:{fontSize:"1.1rem",color:"#f59e0b"},children:r.streakData?.bonusTokens||0})]}),e.jsxs("div",{style:{display:"flex",flexDirection:"column"},children:[e.jsx("span",{style:{fontSize:"0.75rem",fontWeight:600,color:"#64748b",textTransform:"uppercase"},children:"Claims This Week"}),e.jsxs("strong",{style:{fontSize:"1.1rem"},children:[r.streakData?.claimsThisWeek||0," / 2"]})]}),e.jsxs("div",{style:{display:"flex",flexDirection:"column"},children:[e.jsx("span",{style:{fontSize:"0.75rem",fontWeight:600,color:"#64748b",textTransform:"uppercase"},children:"Last Active"}),e.jsx("strong",{style:{fontSize:"1.1rem"},children:r.streakData?.lastActiveDate||"-"})]})]}),e.jsxs("div",{style:{display:"flex",gap:"0.5rem",flexWrap:"wrap"},children:[e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:M,children:"Grant Bonus Tokens"}),e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:q,children:"Override Streak Days"}),e.jsx("button",{className:"btn btn-danger btn-sm",onClick:I,style:{background:"transparent",color:"#ef4444",border:"1px solid #fee2e2"},children:"Reset Streak to 0"})]})]})]})}),e.jsx("style",{children:`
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
      `})]})};export{le as default};
