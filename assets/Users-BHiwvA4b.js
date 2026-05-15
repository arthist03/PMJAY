import{u as Ce,j as e,z as o}from"./index-zHoSW4VN.js";import{b as i}from"./charts-DfZyhr68.js";import{L as De,U as qe,S as h}from"./Layout-BXE3dblk.js";import{D as Ee,a as Le,M as T,u as Me}from"./useExport-ChEQLKI3.js";import{B as E}from"./Badge-63ZO6LvX.js";import{u as J,a as Q}from"./useFirestore-CoJF0O56.js";import{c as g}from"./icon-AMQit6jK.js";import{M as Pe}from"./mail-Ti5Q_iAS.js";import{S as ee}from"./search-Br_ZoLhK.js";import{Z as Ue}from"./zap-BDoQlaQk.js";import{C as Ie}from"./clock-DAfm3SCk.js";import{C as ae}from"./check-circle-8z23xTfA.js";import{E as Te}from"./eye-B0sM3O2T.js";import{U as Be,M as re}from"./user-check-CNfY2F7L.js";import{f as j}from"./format-DkB8xYvv.js";import"./firebase-Bl7PDDMX.js";import"./excel-VTUIx_NK.js";const $e=g("Pen",[["path",{d:"M17 3a2.85 2.83 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5Z",key:"5qss01"}]]);const se=g("Send",[["path",{d:"m22 2-7 20-4-9-9-4Z",key:"1q3vgg"}],["path",{d:"M22 2 11 13",key:"nzbqef"}]]);const B=g("Sparkles",[["path",{d:"m12 3-1.912 5.813a2 2 0 0 1-1.275 1.275L3 12l5.813 1.912a2 2 0 0 1 1.275 1.275L12 21l1.912-5.813a2 2 0 0 1 1.275-1.275L21 12l-5.813-1.912a2 2 0 0 1-1.275-1.275L12 3Z",key:"17u4zn"}],["path",{d:"M5 3v4",key:"bklmnn"}],["path",{d:"M19 17v4",key:"iiml17"}],["path",{d:"M3 5h4",key:"nem4j1"}],["path",{d:"M17 19h4",key:"lbex7p"}]]);const Fe=g("Target",[["circle",{cx:"12",cy:"12",r:"10",key:"1mglay"}],["circle",{cx:"12",cy:"12",r:"6",key:"1vlfrh"}],["circle",{cx:"12",cy:"12",r:"2",key:"1c9p78"}]]);const Oe=g("UserX",[["path",{d:"M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2",key:"1yyitq"}],["circle",{cx:"9",cy:"7",r:"4",key:"nufk8"}],["line",{x1:"17",x2:"22",y1:"8",y2:"13",key:"3nzzx3"}],["line",{x1:"22",x2:"17",y1:"8",y2:"13",key:"1swrse"}]]);const Re=g("XCircle",[["circle",{cx:"12",cy:"12",r:"10",key:"1mglay"}],["path",{d:"m15 9-6 6",key:"1uzhvr"}],["path",{d:"m9 9 6 6",key:"z0biqf"}]]),da=()=>{const{user:n}=Ce(),{data:d,loading:te}=J("users"),{data:$}=J(n?.role==="super_admin"?"aiAccessRequests":null),{updateDocument:b}=Q("users"),{updateDocument:F}=Q("aiAccessRequests"),{exportToExcel:ie}=Me(),[v,ne]=i.useState(""),[w,oe]=i.useState(""),[k,le]=i.useState(""),[N,ce]=i.useState(""),[c,de]=i.useState(null),[t,x]=i.useState(null),[me,A]=i.useState(!1),[pe,O]=i.useState(!1),[ue,S]=i.useState(!1),[u,L]=i.useState("all"),[f,R]=i.useState([]),[z,_]=i.useState(""),[_e,xe]=i.useState(null),[Y,M]=i.useState(""),[G,P]=i.useState(""),[U,V]=i.useState(!1),[Ye,Ge]=i.useState(null),C=i.useMemo(()=>($||[]).filter(a=>a.status==="pending"),[$]),fe=async a=>{if(!(!n||n.role!=="super_admin"))try{await b(a.uid,{aiEnabled:!0}),await F(a.id,{status:"approved",approvedAt:new Date}),o.success(`✅ AI access granted to ${a.userName}`),he(a)}catch{o.error("Failed to grant AI access.")}},he=a=>{const s=(a.userName||"User").split(" ")[0],l=a.userEmail,m=encodeURIComponent(`🎉 AI Access Granted — Welcome, ${s}!`),p=encodeURIComponent(`Hi ${s},

✨ Great news! Your AI access has been ACTIVATED on MediPackages.

You now have access to:
🧠  Smart Search — AI-powered package recommendations
📷  OCR Scanner — Scan and extract package data instantly

🚀 Getting Started:
1. Open MediPackages app
2. Switch to ✨ Smart Search mode on the home screen
3. Type your query in natural language (e.g. "knee replacement")
4. Let AI guide you step-by-step to the right packages

📊 Your AI Quota:
• Daily Token Limit: 100,000 tokens
• Resets every day at 12:00 AM IST
• Use the Settings screen to monitor your usage

If you have any questions, feel free to reach out.

Best regards,
Team MediPackages 💊`);window.open(`mailto:${l}?subject=${m}&body=${p}`,"_self"),o.success(`Mail client opened for ${s}`)},ge=async a=>{try{await F(a.id,{status:"dismissed",dismissedAt:new Date}),o.success("Request dismissed")}catch{o.error("Failed to dismiss request.")}},W=i.useMemo(()=>[...new Set(d.map(a=>a.department).filter(Boolean))],[d]),K=i.useMemo(()=>[...new Set(d.map(a=>a.position).filter(a=>!!a&&a!=="Admin"))],[d]),D=i.useMemo(()=>d.filter(a=>{if(a.role==="super_admin")return!1;const r=(a.fullName||"").toLowerCase().includes(v.toLowerCase())||(a.email||"").toLowerCase().includes(v.toLowerCase())||(a.department||"").toLowerCase().includes(v.toLowerCase()),s=w?a.department===w:!0,l=k?a.position===k:!0,m=N?N==="active"?a.isActive!==!1:a.isActive===!1:!0;return r&&s&&l&&m}),[d,v,w,k,N]),q=i.useMemo(()=>(d||[]).filter(a=>a.isActive!==!1&&a.role!=="super_admin"),[d]),be=i.useMemo(()=>{let a=[...q||[]];if(z.trim()){const r=z.toLowerCase();a=a.filter(s=>(s.fullName||"").toLowerCase().includes(r)||(s.email||"").toLowerCase().includes(r))}return a.sort((r,s)=>(s.fcmToken?1:0)-(r.fcmToken?1:0))},[q,z]),ve=a=>{const r=d.find(s=>s.id===a);!r||!r.fcmToken||R(s=>s.includes(a)?s.filter(l=>l!==a):[...s,a])},ye=async()=>{const a=D.map(r=>({Name:r.fullName,Email:r.email,Department:r.department,Position:r.position,Experience:r.yearsOfExperience||r.experience,LastLogin:r.lastLogin&&typeof r.lastLogin.toDate=="function"?j(r.lastLogin.toDate(),"dd MMM yyyy, h:mm a"):"-",Status:r.isActive!==!1?"Active":"Deactivated"}));await ie(a,`MediPackages_Users_${j(new Date,"yyyy-MM-dd")}`)},je=()=>{const a=D.map(r=>r.email).filter(Boolean).join(", ");if(!a){o.error("No emails found to copy.");return}navigator.clipboard.writeText(a).then(()=>o.success(`${D.length} emails copied to clipboard!`)).catch(()=>o.error("Failed to copy emails."))},we=async a=>{a.preventDefault();try{const r={fullName:t.fullName,department:t.department,position:t.position,yearsOfExperience:t.yearsOfExperience||t.experience};if(n&&n.role==="super_admin"){r.role=t.role;const s=parseInt(t.aiLimit);!isNaN(s)&&s>=1e3&&(r.aiLimit=s)}await b(t.id,r),o.success("User updated successfully"),A(!1)}catch{}},ke=async a=>{if(!n||n.role!=="super_admin")return;const r=a.aiEnabled!==!0;try{await b(a.id,{aiEnabled:r}),o.success(r?`✅ AI access granted to ${a.fullName}`:`🔒 AI access revoked from ${a.fullName}`)}catch{o.error("Failed to update AI access.")}},Ne=async a=>{if(!n||n.role!=="super_admin")return;const r=!a.isSecurityExempt;try{await b(a.id,{isSecurityExempt:r}),o.success(r?`🛡️ Security Bypass GRANTED for ${a.fullName}`:`🔐 Security Bypass REVOKED for ${a.fullName}`)}catch{o.error("Failed to update Security Bypass.")}},Ae=async a=>{const r=a.isActive===!1,s=r?"Activate":"Deactivate";if(window.confirm(`Are you sure you want to ${s.toLowerCase()} ${a.fullName}?`))try{await b(a.id,{isActive:r}),o.success(`User ${s}d successfully`)}catch{}},Se=async a=>{a.preventDefault();let r=[];if(u==="selected"){if(r=d.filter(p=>f.includes(p.id)&&p.fcmToken),r.length===0){o.error("Please explicitly select at least one user to broadcast to.");return}}else if(r=d.filter(p=>p.fcmToken&&p.isActive!==!1),r.length===0){o.error("No active users have a registered Push Token.");return}const s="https://medipackages.vercel.app",l="maa_yojana_secret_token_123";V(!0);const m=o.loading(`Broadcasting via secure backend to ${r.length} user(s)...`);try{const p=r.map(y=>({token:y.fcmToken,title:Y.replace(/{{name}}/g,y.fullName?.split(" ")[0]||"User"),body:G.replace(/{{name}}/g,y.fullName?.split(" ")[0]||"User"),icon:"not_icon",color:"#0052D4"})),I=await fetch(`${s}/send-push`,{method:"POST",headers:{"Content-Type":"application/json","X-API-Key":l},body:JSON.stringify({messages:p})});if(!I.ok){const y=await I.json().catch(()=>({}));throw new Error(y.detail||"Backend proxy failed")}const H=(await I.json()).sent||0;H===0?o.error("All push notifications failed. Check Server Key.",{id:m}):(o.success(`Push Complete: ${H}/${r.length} sent!`,{id:m}),S(!1),M(""),P(""))}catch(p){console.error(p),o.error("Critical error while sending: "+p.message,{id:m})}finally{V(!1)}},X=n&&n.role==="super_admin",Z=a=>{if(!a.isOnline)return!1;if(!a.lastActiveAt)return!0;const r=typeof a.lastActiveAt.toDate=="function"?a.lastActiveAt.toDate().getTime():new Date(a.lastActiveAt).getTime();return Date.now()-r<=18e4},ze=[{header:"#",width:"50px",render:(a,r)=>r+1},{header:"User / Email",accessor:"fullName",render:a=>{const r=Z(a),s=a.platform||a.activeSession?.platform||"unknown";let l=null;return s==="ios"?l=()=>e.jsx(h,{size:14,style:{marginLeft:"6px",color:"#94A3B8"},title:"iOS"}):s==="android"?l=()=>e.jsx(h,{size:14,style:{marginLeft:"6px",color:"#10B981"},title:"Android"}):s==="web"?l=()=>e.jsx(re,{size:14,style:{marginLeft:"6px",color:"#3B82F6"},title:"Web"}):l=()=>e.jsx(h,{size:14,style:{marginLeft:"6px",color:"#64748B",opacity:.5},title:"Unknown Platform"}),e.jsxs("div",{style:{display:"flex",flexDirection:"column"},children:[e.jsxs("div",{className:"font-medium",style:{display:"flex",alignItems:"center",gap:"8px"},children:[r&&e.jsx("div",{style:{width:"8px",height:"8px",borderRadius:"50%",backgroundColor:"#10B981",boxShadow:"0 0 6px #10B981",flexShrink:0},title:"Online"}),a.fullName||"N/A",l&&e.jsx(l,{})]}),e.jsx("span",{style:{color:"#94A3B8",fontSize:"0.80rem",marginTop:"2px",marginLeft:r?"16px":"0"},children:a.email||"N/A"})]})}},{header:"Dept / Position",accessor:"department",render:a=>e.jsxs("div",{style:{display:"flex",flexDirection:"column"},children:[e.jsx("span",{className:"font-medium",children:a.department||"N/A"}),e.jsxs("span",{style:{color:"var(--text-secondary)",fontSize:"0.80rem",marginTop:"2px"},children:[a.position?`${a.position}`:"N/A",a.yearsOfExperience||a.experience?` • ${a.yearsOfExperience||a.experience} Yrs`:""]})]})},{header:"Last Login",accessor:"lastLogin",render:a=>a.lastLogin&&typeof a.lastLogin.toDate=="function"?j(a.lastLogin.toDate(),"dd MMM, h:mm a"):"-"},{header:"Status & Plan",width:"120px",render:a=>{const r=a.subscription||{},s=r.plan||"free",l=r.grantedBy;let m;return s==="pro"?m=e.jsxs("div",{style:{display:"flex",alignItems:"center",gap:"4px"},children:[e.jsx(E,{type:"info",text:"Pro"}),l==="admin"&&e.jsx("span",{style:{fontSize:"0.6rem",color:"#f59e0b"},children:"🛡️"})]}):s==="trial"?m=e.jsx(E,{type:"warning",text:"Trial"}):m=e.jsx(E,{type:"default",text:"Free"}),e.jsxs("div",{style:{display:"flex",flexDirection:"column",gap:"6px",alignItems:"flex-start"},children:[e.jsx(E,{type:a.isActive!==!1?"success":"error",text:a.isActive!==!1?"Active":"Deactivated"}),m]})}},...X?[{header:"AI Access",width:"120px",render:a=>e.jsx("div",{className:"ai-toggle-wrapper",onClick:()=>ke(a),title:a.aiEnabled===!0?"AI enabled — click to revoke":"AI disabled — click to grant",children:e.jsx("button",{className:`modern-toggle ${a.aiEnabled===!0?"on":"off"}`,children:e.jsx("span",{className:"modern-toggle-thumb"})})})},{header:"Security Bypass",width:"130px",render:a=>e.jsx("div",{className:"ai-toggle-wrapper",onClick:()=>Ne(a),title:a.isSecurityExempt?"Security Bypassed — click to secure":"Secured — click to bypass (allows sideloaded APK)",children:e.jsx("button",{className:`modern-toggle ${a.isSecurityExempt?"on":"off"}`,children:e.jsx("span",{className:"modern-toggle-thumb"})})})}]:[],{header:"Actions",width:"150px",render:a=>e.jsxs("div",{className:"action-buttons",children:[e.jsx("button",{className:"icon-btn",onClick:()=>{de(a),O(!0)},children:e.jsx(Te,{size:16})}),e.jsx("button",{className:"icon-btn",onClick:()=>{x(a),A(!0)},children:e.jsx($e,{size:16})}),e.jsx("button",{className:`icon-btn ${a.isActive!==!1?"text-red":"text-green"}`,onClick:()=>Ae(a),title:a.isActive!==!1?"Deactivate":"Activate",children:a.isActive!==!1?e.jsx(Oe,{size:16}):e.jsx(Be,{size:16})})]})}];return e.jsxs(De,{children:[e.jsxs("div",{className:"page-header",children:[e.jsx("div",{style:{minWidth:0},children:e.jsx("h1",{style:{fontSize:"clamp(1.1rem, 4vw, 1.75rem)",whiteSpace:"nowrap",overflow:"hidden",textOverflow:"ellipsis"},children:"Users Management"})}),e.jsxs("div",{className:"page-header-actions",children:[n&&n.role==="super_admin"&&e.jsx(e.Fragment,{children:e.jsxs("button",{className:"btn btn-broadcast",onClick:()=>{L("all"),R([]),_(""),xe(null),M(""),P(""),S(!0)},children:[e.jsx(se,{size:15,className:"icon-lift"})," ",e.jsx("span",{children:"Broadcast Push"})]})}),e.jsxs("button",{className:"btn btn-primary",onClick:je,style:{marginRight:"10px"},children:[e.jsx(Pe,{size:15})," ",e.jsx("span",{children:"Copy Emails"})]}),e.jsxs("button",{className:"btn btn-success btn-export",onClick:ye,children:[e.jsx(Ee,{size:15})," ",e.jsx("span",{children:"Export"})]})]})]}),e.jsxs("div",{className:"toolbar",children:[e.jsxs("div",{className:"search-box",children:[e.jsx(ee,{size:18,className:"search-icon"}),e.jsx("input",{type:"text",placeholder:"Search by name, email, or department...",value:v,onChange:a=>ne(a.target.value)})]}),e.jsxs("div",{className:"filters",children:[e.jsxs("select",{value:w,onChange:a=>oe(a.target.value),children:[e.jsx("option",{value:"",children:"All Departments"}),W.map(a=>e.jsx("option",{value:a,children:a},a))]}),e.jsxs("select",{value:k,onChange:a=>le(a.target.value),children:[e.jsx("option",{value:"",children:"All Positions"}),K.map(a=>e.jsx("option",{value:a,children:a},a))]}),e.jsxs("select",{value:N,onChange:a=>ce(a.target.value),children:[e.jsx("option",{value:"",children:"All Status"}),e.jsx("option",{value:"active",children:"Active"}),e.jsx("option",{value:"deactivated",children:"Deactivated"})]})]})]}),n&&n.role==="super_admin"&&e.jsxs("div",{className:"ai-requests-section",children:[e.jsxs("div",{className:"ai-requests-header",children:[e.jsxs("div",{className:"ai-requests-title",children:[e.jsx("div",{className:"ai-requests-icon-wrap",children:e.jsx(Ue,{size:18})}),e.jsx("h2",{children:"AI Access Requests"}),C.length>0&&e.jsx("span",{className:"ai-requests-badge",children:C.length})]}),e.jsx("p",{className:"ai-requests-subtitle",children:"Users requesting AI feature access"})]}),C.length>0?e.jsx("div",{className:"ai-requests-grid",children:C.map((a,r)=>e.jsxs("div",{className:"ai-request-card",style:{animationDelay:`${r*.08}s`},children:[e.jsxs("div",{className:"ai-req-top",children:[e.jsx("div",{className:"ai-req-avatar",children:(a.userName||"?")[0].toUpperCase()}),e.jsxs("div",{className:"ai-req-info",children:[e.jsx("strong",{children:a.userName||"Unknown"}),e.jsx("span",{className:"ai-req-email",children:a.userEmail||"-"})]}),e.jsxs("div",{className:"ai-req-time",children:[e.jsx(Ie,{size:12}),a.requestedAt&&typeof a.requestedAt.toDate=="function"?j(a.requestedAt.toDate(),"dd MMM, h:mm a"):"Just now"]})]}),e.jsxs("div",{className:"ai-req-details",children:[a.hospital&&e.jsxs("span",{className:"ai-req-tag",children:["🏥 ",a.hospital]}),a.position&&e.jsxs("span",{className:"ai-req-tag",children:["💼 ",a.position]}),(a.department||d?.find(s=>s.id===a.uid)?.department)&&e.jsxs("span",{className:"ai-req-tag",children:["🏛️ ",a.department||d?.find(s=>s.id===a.uid)?.department]})]}),e.jsxs("div",{className:"ai-req-actions",children:[e.jsxs("button",{className:"ai-req-btn grant",onClick:()=>fe(a),title:"Grant AI Access",children:[e.jsx(ae,{size:15}),e.jsx("span",{children:"Grant Access"})]}),e.jsx("button",{className:"ai-req-btn dismiss",onClick:()=>ge(a),title:"Dismiss request",children:e.jsx(Re,{size:14})})]})]},a.id))}):e.jsx("div",{style:{padding:"2.5rem",textAlign:"center",background:"var(--bg-surface-hover)",borderRadius:"16px",border:"1.5px dashed var(--border-color)",color:"var(--text-secondary)",fontSize:"0.9rem",fontWeight:"600"},children:"No pending AI access requests at the moment."})]}),e.jsxs("div",{className:"card",children:[e.jsx(Le,{columns:ze,data:D,rowClassName:a=>Z(a)?"online-row":""}),te&&e.jsx("div",{style:{padding:"1rem"},children:e.jsx("p",{children:"Loading..."})})]}),e.jsx(T,{isOpen:pe,onClose:()=>O(!1),title:"User Details",children:c&&e.jsxs("div",{className:"user-details-grid",children:[e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Full Name"}),e.jsx("p",{children:c.fullName})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Email"}),e.jsx("p",{children:c.email||"N/A"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Department"}),e.jsx("p",{children:c.department})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Position"}),e.jsx("p",{children:c.position})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Experience"}),e.jsx("p",{children:c.yearsOfExperience||c.experience?`${c.yearsOfExperience||c.experience} Years`:"-"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Role"}),e.jsx("p",{className:"badge-role",children:c.role||"User"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Status"}),e.jsx("p",{children:c.isActive!==!1?"Active":"Deactivated"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Date Joined"}),e.jsx("p",{children:c.createdAt&&typeof c.createdAt.toDate=="function"?j(c.createdAt.toDate(),"PPP"):"-"})]}),X&&e.jsxs(e.Fragment,{children:[e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"AI Access"}),e.jsx("div",{className:"ai-toggle-wrapper",style:{cursor:"default"},children:e.jsx("button",{className:`modern-toggle ${c.aiEnabled===!0?"on":"off"}`,style:{cursor:"default"},children:e.jsx("span",{className:"modern-toggle-thumb"})})})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Security Bypass"}),e.jsx("div",{className:"ai-toggle-wrapper",style:{cursor:"default"},children:e.jsx("button",{className:`modern-toggle ${c.isSecurityExempt?"on":"off"}`,style:{cursor:"default"},children:e.jsx("span",{className:"modern-toggle-thumb"})})})]})]})]})}),e.jsx(T,{isOpen:me,onClose:()=>A(!1),title:"Edit User",children:t&&e.jsxs("form",{onSubmit:we,className:"edit-form-modern",children:[e.jsxs("div",{className:"form-grid",children:[e.jsxs("div",{className:"form-group full-width",children:[e.jsx("label",{children:"Full Name"}),e.jsx("input",{type:"text",value:t.fullName||"",onChange:a=>x({...t,fullName:a.target.value}),className:"form-input-modern"})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Department"}),e.jsxs("select",{value:t.department||"",onChange:a=>x({...t,department:a.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"",children:"Select Department"}),W.map(a=>e.jsx("option",{value:a,children:a},a))]})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Position"}),e.jsxs("select",{value:t.position||"",onChange:a=>x({...t,position:a.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"",children:"Select Position"}),K.map(a=>e.jsx("option",{value:a,children:a},a))]})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Experience (Years)"}),e.jsx("input",{type:"number",value:t.yearsOfExperience||t.experience||"",onChange:a=>x({...t,yearsOfExperience:a.target.value}),className:"form-input-modern"})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Role"}),n&&n.role==="super_admin"?e.jsxs("select",{value:t.role||"user",onChange:a=>x({...t,role:a.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"user",children:"User"}),e.jsx("option",{value:"admin",children:"Admin"})]}):e.jsxs("div",{className:"form-input-modern readonly",children:[t.role==="admin"?"Admin":"User",e.jsx("span",{style:{marginLeft:"8px",fontSize:"0.7rem",color:"var(--text-secondary)"},children:"(Super Admin only)"})]})]}),n&&n.role==="super_admin"&&e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"AI Token Limit / Day"}),e.jsx("input",{type:"number",min:"1000",step:"1000",value:t.aiLimit??1e5,onChange:a=>x({...t,aiLimit:a.target.value}),className:"form-input-modern",placeholder:"e.g. 100000"}),e.jsx("span",{style:{fontSize:"0.72rem",color:"#94A3B8"},children:"Min 1,000 tokens. Default is 100,000."})]})]}),e.jsxs("div",{className:"modal-actions-modern",children:[e.jsx("button",{type:"button",className:"btn btn-secondary",onClick:()=>A(!1),children:"Cancel"}),e.jsx("button",{type:"submit",className:"btn btn-primary",children:"Save Changes"})]})]})}),n&&n.role==="super_admin"&&e.jsx(T,{isOpen:ue,onClose:()=>S(!1),title:"Broadcast Push",size:"lg",children:e.jsxs("form",{onSubmit:Se,className:"push-form-premium",children:[e.jsxs("div",{className:"section-modern",children:[e.jsx("label",{className:"section-label",children:"Target Audience"}),e.jsxs("div",{className:"audience-cards",children:[e.jsxs("label",{className:`audience-card ${u==="all"?"active":""}`,children:[e.jsx("input",{type:"radio",name:"target",value:"all",checked:u==="all",onChange:()=>L("all"),hidden:!0}),e.jsx("div",{className:"card-icon-wrap all",children:e.jsx(qe,{size:20})}),e.jsxs("div",{className:"card-content",children:[e.jsx("div",{className:"card-title",children:"All Active Users"}),e.jsxs("div",{className:"card-subtitle",children:[e.jsx("span",{className:"badge-pulse"}),"Broadcast to ",q.length," active devices"]})]}),u==="all"&&e.jsx("div",{className:"card-check",children:e.jsx(B,{size:12})})]}),e.jsxs("label",{className:`audience-card ${u==="selected"?"active":""}`,children:[e.jsx("input",{type:"radio",name:"target",value:"selected",checked:u==="selected",onChange:()=>L("selected"),hidden:!0}),e.jsx("div",{className:"card-icon-wrap selected",children:e.jsx(Fe,{size:20})}),e.jsxs("div",{className:"card-content",children:[e.jsx("div",{className:"card-title",children:"Specific Users"}),e.jsx("div",{className:"card-subtitle",children:"Choose manually from list"})]}),u==="selected"&&e.jsx("div",{className:"card-check",children:e.jsx(B,{size:12})})]})]}),u==="selected"&&e.jsxs("div",{className:"modern-user-selector",children:[e.jsxs("div",{className:"selector-header",children:[e.jsx(ee,{size:14,className:"selector-icon"}),e.jsx("input",{type:"text",placeholder:"Search users...",value:z,onChange:a=>_(a.target.value)}),e.jsxs("div",{className:"selection-count",children:[f.length," ",e.jsx("span",{style:{opacity:.7},children:"Selected"})]})]}),e.jsx("div",{className:"user-list-scroller",children:be.map(a=>{const r=a.platform||a.activeSession?.platform||"unknown";let s=null;return r==="ios"?s=()=>e.jsx(h,{size:14,style:{marginLeft:"6px",color:"#94A3B8"},title:"iOS"}):r==="android"?s=()=>e.jsx(h,{size:14,style:{marginLeft:"6px",color:"#10B981"},title:"Android"}):r==="web"?s=()=>e.jsx(re,{size:14,style:{marginLeft:"6px",color:"#3B82F6"},title:"Web"}):s=()=>e.jsx(h,{size:14,style:{marginLeft:"6px",color:"#64748B",opacity:.5},title:"Unknown Platform"}),e.jsxs("div",{className:`user-list-item ${f.includes(a.id)?"selected":""} ${a.fcmToken?"":"disabled"}`,onClick:()=>ve(a.id),children:[e.jsx("div",{style:{width:"32px",height:"32px",borderRadius:"8px",background:"var(--bg-surface-hover)",display:"flex",alignItems:"center",justifyContent:"center",flexShrink:0},children:e.jsx(s,{})}),e.jsxs("div",{className:"user-item-info",children:[e.jsx("div",{className:"user-item-name",children:a.fullName}),e.jsx("div",{className:"user-item-email",children:a.email})]}),a.fcmToken?e.jsx("div",{className:`checkbox-circle ${f.includes(a.id)?"checked":""}`,children:f.includes(a.id)&&e.jsx(ae,{size:14})}):e.jsx("span",{className:"no-token-badge",children:"No Device"})]},a.id)})})]}),e.jsxs("div",{className:"personalization-alert",children:[e.jsx("div",{className:"alert-icon-wrap",children:e.jsx(B,{size:16})}),e.jsxs("div",{className:"alert-text",children:["Use ",e.jsx("code",{className:"tag-code",children:"{{name}}"})," in your message to insert the user's name automatically."]})]})]}),e.jsxs("div",{className:"form-group-modern",children:[e.jsx("label",{children:"Message Title"}),e.jsx("input",{type:"text",value:Y,onChange:a=>M(a.target.value),placeholder:"e.g. Healthcare update for {{name}}",className:"premium-input",required:!0})]}),e.jsxs("div",{className:"form-group-modern",style:{marginTop:"1rem"},children:[e.jsx("label",{children:"Content Description"}),e.jsx("textarea",{value:G,onChange:a=>P(a.target.value),placeholder:"Write your announcement here...",className:"premium-input textarea",rows:4,required:!0})]}),e.jsxs("div",{className:"premium-modal-actions",children:[e.jsx("button",{type:"button",className:"btn-cancel",onClick:()=>S(!1),disabled:U,children:"Cancel"}),e.jsx("button",{type:"submit",className:"btn-send-premium",disabled:U||u==="all"&&q.length===0||u==="selected"&&f.length===0,children:U?e.jsx(e.Fragment,{children:"Processing..."}):e.jsxs(e.Fragment,{children:["Send Broadcast ",e.jsx(se,{size:16,className:"icon-lift"})]})})]})]})}),e.jsx("style",{children:`
        .push-form-premium {
            display: flex;
            flex-direction: column;
            gap: 1.25rem;
        }

        .section-label {
            font-size: 0.8rem;
            font-weight: 700;
            color: var(--text-secondary);
            text-transform: uppercase;
            letter-spacing: 0.05em;
            margin-bottom: 0.75rem;
            display: block;
        }

        .audience-cards {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 1rem;
            margin-bottom: 1rem;
        }

        .audience-card {
            position: relative;
            display: flex;
            align-items: center;
            gap: 1rem;
            padding: 1rem;
            background: var(--bg-surface-hover);
            border: 1.5px solid var(--border-color);
            border-radius: 12px;
            cursor: pointer;
            transition: all 0.25s cubic-bezier(0.4, 0, 0.2, 1);
            user-select: none;
        }

        .audience-card:hover {
            border-color: #3b82f6;
            transform: translateY(-2px);
            box-shadow: 0 4px 12px rgba(59, 130, 246, 0.08);
        }

        .audience-card.active {
            border-color: var(--primary-blue);
            background: rgba(59, 130, 246, 0.1);
            box-shadow: 0 4px 20px rgba(59, 130, 246, 0.12);
        }

        .card-icon-wrap {
            width: 44px;
            height: 44px;
            border-radius: 10px;
            display: flex;
            align-items: center;
            justify-content: center;
            flex-shrink: 0;
            transition: all 0.25s;
        }

        .card-icon-wrap.all { background: #dbeafe; color: #2563eb; }
        .card-icon-wrap.selected { background: #fef3c7; color: #d97706; }

        .audience-card.active .card-icon-wrap.all { background: #2563eb; color: #ffffff; }
        .audience-card.active .card-icon-wrap.selected { background: #d97706; color: #ffffff; }

        .card-title { font-weight: 700; font-size: 0.95rem; color: var(--text-main); }
        .card-subtitle { font-size: 0.75rem; color: var(--text-secondary); margin-top: 2px; display: flex; align-items: center; gap: 6px; }

        .badge-pulse {
            width: 6px;
            height: 6px;
            background: #10b981;
            border-radius: 50%;
            display: inline-block;
            box-shadow: 0 0 0 rgba(16, 185, 129, 0.4);
            animation: pulse 2s infinite;
        }

        @keyframes pulse {
            0% { box-shadow: 0 0 0 0 rgba(16, 185, 129, 0.7); }
            70% { box-shadow: 0 0 0 6px rgba(16, 185, 129, 0); }
            100% { box-shadow: 0 0 0 0 rgba(16, 185, 129, 0); }
        }

        .card-check {
            position: absolute;
            top: -8px;
            right: -8px;
            background: #3b82f6;
            color: white;
            width: 22px;
            height: 22px;
            border-radius: 50%;
            display: flex;
            align-items: center;
            justify-content: center;
            border: 2px solid white;
            animation: bounceIn 0.3s cubic-bezier(0.68, -0.55, 0.27, 1.55);
        }

        @keyframes bounceIn {
            from { transform: scale(0); }
            to { transform: scale(1); }
        }

        .modern-user-selector {
            border: 1.5px solid var(--border-color);
            border-radius: 12px;
            background: var(--bg-surface);
            overflow: hidden;
            margin-bottom: 1.25rem;
            animation: slideDown 0.3s ease-out;
        }

        @keyframes slideDown {
            from { opacity: 0; transform: translateY(-10px); }
            to { opacity: 1; transform: translateY(0); }
        }

        .selector-header {
            padding: 0.75rem 1rem;
            background: var(--bg-surface-hover);
            border-bottom: 1.5px solid var(--border-color);
            display: flex;
            align-items: center;
            gap: 10px;
        }

        .selector-header input {
            border: none;
            background: transparent;
            flex: 1;
            font-size: 0.9rem;
            outline: none;
            color: var(--text-main);
        }

        .selection-count {
            background: #dbeafe;
            color: #1e40af;
            font-size: 0.75rem;
            font-weight: 700;
            padding: 4px 10px;
            border-radius: 99px;
            white-space: nowrap;
        }

        .user-list-scroller {
            max-height: 200px;
            overflow-y: auto;
        }

        .user-list-item {
            display: flex;
            align-items: center;
            gap: 10px;
            padding: 0.6rem 1rem;
            border-bottom: 1px solid var(--border-color);
            cursor: pointer;
            transition: background 0.15s;
        }
        .user-list-item:last-child { border-bottom: none; }
        .user-list-item:hover { background: var(--bg-surface-hover); }
        .user-list-item.selected { background: rgba(59, 130, 246, 0.1); }
        .user-list-item.disabled {
            opacity: 0.45;
            cursor: not-allowed;
            filter: grayscale(0.6);
        }

        .user-item-info { display: flex; flex-direction: column; flex: 1; min-width: 0; }
        .user-item-name { font-size: 0.88rem; font-weight: 600; color: var(--text-main); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
        .user-item-email { font-size: 0.72rem; color: var(--text-secondary); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }

        .no-token-badge {
            font-size: 0.62rem;
            font-weight: 700;
            color: #ef4444;
            background: rgba(239, 68, 68, 0.12);
            padding: 3px 8px;
            border-radius: 6px;
            text-transform: uppercase;
            letter-spacing: 0.03em;
            white-space: nowrap;
            flex-shrink: 0;
        }

        .checkbox-circle {
            width: 22px;
            height: 22px;
            border-radius: 50%;
            border: 2px solid var(--border-color);
            display: flex;
            align-items: center;
            justify-content: center;
            flex-shrink: 0;
            transition: all 0.2s;
        }
        .checkbox-circle.checked {
            border-color: #3b82f6;
            background: #3b82f6;
            color: white;
        }

        .user-item-row {
            display: flex;
            align-items: center;
            padding: 0.75rem 1rem;
            border-bottom: 1px solid var(--border-color);
            cursor: pointer;
            transition: background 0.2s;
        }

        .user-item-row:last-child { border-bottom: none; }
        .user-item-row:hover { background: var(--bg-surface-hover); }
        .user-item-row.selected { background: rgba(59, 130, 246, 0.1); }

        .checkbox-wrap { margin-right: 12px; }
        .checkbox-wrap input { width: 16px; height: 16px; border-radius: 4px; pointer-events: none; }

        .user-info { display: flex; flex-direction: column; flex: 1; }
        .user-name { font-size: 0.85rem; font-weight: 600; color: var(--text-main); }
        .user-email { font-size: 0.75rem; color: var(--text-secondary); }

        .row-disabled {
            opacity: 0.5;
            background: var(--bg-surface-hover);
            cursor: not-allowed;
            filter: grayscale(1);
        }

        .row-disabled:hover {
            background: #f8fafc !important;
            transform: none !important;
        }

        .no-device-tag {
            font-size: 0.65rem;
            font-weight: 700;
            color: #ef4444;
            background: #fef2f2;
            padding: 2px 6px;
            border-radius: 4px;
            text-transform: uppercase;
        }

        .personalization-alert {
            display: flex;
            align-items: center;
            gap: 12px;
            background: rgba(14, 165, 233, 0.1);
            border: 1px solid rgba(14, 165, 233, 0.3);
            padding: 12px 16px;
            border-radius: 12px;
            margin-bottom: 1.25rem;
        }

        .alert-icon-wrap { color: #38bdf8; flex-shrink: 0; }
        .alert-text { font-size: 0.85rem; color: var(--text-main); line-height: 1.4; }
        .tag-code { background: var(--bg-surface); border: 1px solid rgba(14, 165, 233, 0.3); padding: 2px 6px; border-radius: 6px; font-weight: 700; color: #38bdf8; font-family: ui-monospace, monospace; }

        .form-group-modern label {
            font-size: 0.85rem;
            font-weight: 700;
            color: var(--text-main);
            margin-bottom: 0.5rem;
            display: block;
        }

        .premium-input {
            width: 100%;
            padding: 0.85rem 1rem;
            background: var(--bg-surface-hover);
            border: 1.5px solid var(--border-color);
            border-radius: 10px;
            font-size: 0.95rem;
            transition: all 0.2s;
            color: var(--text-main);
        }

        .premium-input:focus {
            background: var(--bg-surface);
            border-color: var(--primary-blue);
            box-shadow: 0 0 0 4px rgba(59, 130, 246, 0.1);
            outline: none;
        }

        .premium-input::placeholder { color: var(--text-secondary); }
        .premium-input.textarea { resize: none; min-height: 100px; }

        .premium-modal-actions {
            display: flex;
            gap: 1rem;
            margin-top: 1.5rem;
            padding-top: 1.25rem;
            border-top: 1.5px solid #f1f5f9;
        }

        .btn-cancel {
            flex: 1;
            padding: 0.85rem;
            background: var(--bg-surface);
            border: 1.5px solid var(--border-color);
            border-radius: 10px;
            font-weight: 600;
            color: var(--text-secondary);
            transition: all 0.2s;
            cursor: pointer;
        }

        .btn-cancel:hover { background: var(--bg-surface-hover); color: var(--text-main); }

        .btn-send-premium {
            flex: 2;
            padding: 0.85rem;
            background: #2563eb;
            color: white;
            border: none;
            border-radius: 10px;
            font-weight: 700;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
            transition: all 0.25s cubic-bezier(0.4, 0, 0.2, 1);
            box-shadow: 0 4px 12px rgba(37, 99, 235, 0.2);
        }

        .btn-send-premium:hover {
            background: #1d4ed8;
            transform: translateY(-2px);
            box-shadow: 0 6px 20px rgba(37, 99, 235, 0.3);
        }

        .btn-send-premium:disabled {
            background: #94a3b8;
            box-shadow: none;
            transform: none;
            cursor: not-allowed;
        }

        .icon-lift { transition: transform 0.2s; }
        .btn-send-premium:hover .icon-lift { transform: translate(3px, -3px); }

        .page-header {
           display: flex;
           justify-content: space-between;
           align-items: center;
           margin-bottom: 1.5rem;
           gap: 0.75rem;
           flex-wrap: wrap;
        }

        .page-header-actions {
           display: flex;
           gap: 0.6rem;
           align-items: center;
           flex-shrink: 0;
           flex-wrap: wrap;
        }

        .btn-broadcast {
           background: linear-gradient(135deg, #6366F1, #4F46E5);
           color: white;
           display: inline-flex;
           align-items: center;
           gap: 6px;
           font-size: 0.88rem;
           padding: 0.55rem 0.95rem;
        }

        .btn-export {
           display: inline-flex;
           align-items: center;
           gap: 6px;
           font-size: 0.88rem;
           padding: 0.55rem 0.95rem;
        }

        .toolbar {
           background: var(--bg-surface);
           padding: var(--spacing-md);
           border-radius: var(--radius-lg);
           box-shadow: var(--shadow-sm);
           margin-bottom: var(--spacing-lg);
           display: flex;
           flex-wrap: wrap;
           gap: var(--spacing-md);
           align-items: center;
        }

        .search-box {
           flex: 1;
           min-width: 250px;
           position: relative;
        }

        .search-icon {
           position: absolute;
           left: 10px;
           top: 50%;
           transform: translateY(-50%);
           color: var(--text-secondary);
        }

        .search-box input {
           width: 100%;
           padding: 0.5rem 0.5rem 0.5rem 2.5rem;
           border: 1px solid var(--border-color);
           border-radius: var(--radius-md);
           font-size: 0.875rem;
           background: var(--bg-surface-hover);
           color: var(--text-main);
        }

        .filters {
           display: flex;
           gap: var(--spacing-sm);
           flex-wrap: wrap;
        }

        .filters select {
           padding: 0.5rem;
           border: 1px solid var(--border-color);
           border-radius: var(--radius-md);
           background: var(--bg-surface-hover);
           font-size: 0.875rem;
           color: var(--text-main);
        }

        .action-buttons {
           display: flex;
           gap: 8px;
        }

        .icon-btn {
           background: none;
           border: none;
           padding: 4px;
           border-radius: 4px;
           color: var(--text-secondary);
           transition: color 0.2s;
        }

        .icon-btn:hover {
           color: var(--primary-blue);
           background-color: #F1F5F9;
        }

        .text-red { color: var(--red); }
        .text-green { color: var(--green); }
        .text-red:hover { color: #b91c1c; }
        .text-green:hover { color: #15803d; }

        .user-details-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 1.5rem;
        }
        
        .detail-item {
            display: flex;
            flex-direction: column;
            gap: 0.25rem;
        }

        .detail-item label {
            font-size: 0.75rem;
            text-transform: uppercase;
            color: var(--text-secondary);
            font-weight: 700;
        }

        .detail-item p {
            font-size: 1rem;
            color: var(--text-main);
            font-weight: 500;
        }

        .badge-role {
            display: inline-block;
            background: #EFF6FF;
            color: var(--primary-blue);
            padding: 2px 8px;
            border-radius: 4px;
            font-size: 0.875rem;
            font-weight: 600;
        }

        .edit-form-modern {
            display: flex;
            flex-direction: column;
            gap: 1.5rem;
        }

        .form-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 1.25rem;
        }

        .form-group {
            display: flex;
            flex-direction: column;
            gap: 0.4rem;
        }

        .full-width {
            grid-column: span 2;
        }

        .form-group label {
             font-size: 0.78rem;
             font-weight: 600;
             color: var(--text-secondary);
             text-transform: uppercase;
             letter-spacing: 0.03em;
        }

        .form-input-modern {
            padding: 0.7rem 0.85rem;
            border: 1.5px solid var(--border-color);
            border-radius: 10px;
            font-size: 0.92rem;
            transition: all 0.2s;
            width: 100%;
            background: var(--bg-surface-hover);
            color: var(--text-main);
        }

        .form-input-modern:focus {
            border-color: var(--primary-blue);
            outline: none;
            box-shadow: 0 0 0 3px rgba(59, 130, 246, 0.15);
            background: var(--bg-surface);
        }

        .form-input-modern.readonly {
            background: var(--bg-surface-hover) !important;
            color: var(--text-secondary) !important;
            cursor: not-allowed;
            opacity: 0.7;
        }

        .modal-actions-modern {
            display: flex;
            justify-content: flex-end;
            gap: var(--spacing-md);
            margin-top: 1rem;
            padding-top: 1rem;
            border-top: 1px solid var(--border-color);
        }

        /* ════════════════════════════════════════
           MOBILE  (≤ 640px)
           ════════════════════════════════════════ */
        @media (max-width: 640px) {

          /* Header */
          .page-header { margin-bottom: 1rem; }
          .page-header h1 { font-size: 1.15rem; }
          .btn-broadcast, .btn-export { font-size: 0.78rem; padding: 0.45rem 0.7rem; }
          .btn-broadcast span, .btn-export span { display: inline; }

          /* Toolbar */
          .toolbar {
            flex-direction: column;
            align-items: stretch;
            padding: 0.75rem;
            gap: 0.6rem;
          }
          .search-box { min-width: 0; width: 100%; }
          .filters { flex-direction: column; gap: 0.4rem; }
          .filters select { width: 100%; font-size: 0.82rem; }

          /* Modals — push/edit forms */
          .audience-cards { grid-template-columns: 1fr; gap: 0.6rem; }
          .audience-card { padding: 0.75rem; gap: 0.65rem; }
          .card-icon-wrap { width: 36px; height: 36px; }
          .card-title { font-size: 0.88rem; }

          .form-grid { grid-template-columns: 1fr; }
          .full-width { grid-column: span 1; }
          .user-details-grid { grid-template-columns: 1fr; gap: 0.85rem; }

          .premium-modal-actions { flex-direction: column; gap: 0.6rem; }
          .btn-cancel, .btn-send-premium { flex: unset; width: 100%; }

          .modal-actions-modern { flex-direction: column; gap: 0.5rem; }
          .modal-actions-modern .btn { width: 100%; justify-content: center; }

          .user-list-scroller { max-height: 160px; }
          .personalization-alert { flex-direction: column; gap: 6px; }

          .premium-input { padding: 0.7rem 0.85rem; font-size: 0.88rem; }
          .ai-requests-grid { grid-template-columns: 1fr; }
          .ai-req-actions { flex-direction: column; }
          .ai-req-btn { width: 100%; justify-content: center; }
        }

        /* ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
           AI ACCESS REQUESTS — Premium Glassmorphism 
           ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━ */
        .ai-requests-section {
            margin-bottom: 1.5rem;
            animation: fadeInUp 0.5s ease-out;
        }

        @keyframes fadeInUp {
            from { opacity: 0; transform: translateY(16px); }
            to { opacity: 1; transform: translateY(0); }
        }

        .ai-requests-header {
            margin-bottom: 1rem;
        }

        .ai-requests-title {
            display: flex;
            align-items: center;
            gap: 0.6rem;
        }

        .ai-requests-title h2 {
            font-size: 1.15rem;
            font-weight: 800;
            color: var(--text-main);
            margin: 0;
        }

        .ai-requests-icon-wrap {
            width: 34px;
            height: 34px;
            border-radius: 10px;
            background: linear-gradient(135deg, #6366f1, #8b5cf6);
            color: white;
            display: flex;
            align-items: center;
            justify-content: center;
            box-shadow: 0 4px 12px rgba(99, 102, 241, 0.3);
        }

        .ai-requests-badge {
            background: linear-gradient(135deg, #ef4444, #dc2626);
            color: white;
            font-size: 0.72rem;
            font-weight: 800;
            padding: 2px 8px;
            border-radius: 999px;
            min-width: 22px;
            text-align: center;
            box-shadow: 0 2px 8px rgba(239, 68, 68, 0.35);
            animation: badgePulse 2s infinite;
        }

        @keyframes badgePulse {
            0%, 100% { box-shadow: 0 2px 8px rgba(239, 68, 68, 0.35); }
            50% { box-shadow: 0 2px 16px rgba(239, 68, 68, 0.6); }
        }

        .ai-requests-subtitle {
            font-size: 0.82rem;
            color: #94A3B8;
            margin: 4px 0 0 42px;
        }

        .ai-requests-grid {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(360px, 1fr));
            gap: 1rem;
        }

        .ai-request-card {
            background: var(--bg-surface-hover);
            border: 1.5px solid var(--border-color);
            border-radius: 16px;
            padding: 1.15rem;
            transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
            animation: cardSlideIn 0.4s ease-out both;
            position: relative;
            overflow: hidden;
        }

        .ai-request-card::before {
            content: '';
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            height: 3px;
            background: linear-gradient(90deg, #6366f1, #8b5cf6, #a78bfa);
            border-radius: 16px 16px 0 0;
        }

        @keyframes cardSlideIn {
            from { opacity: 0; transform: translateY(12px) scale(0.97); }
            to { opacity: 1; transform: translateY(0) scale(1); }
        }

        .ai-request-card:hover {
            border-color: #a5b4fc;
            box-shadow: 0 8px 28px rgba(99, 102, 241, 0.12);
            transform: translateY(-2px);
        }

        .ai-req-top {
            display: flex;
            align-items: center;
            gap: 0.75rem;
            margin-bottom: 0.85rem;
        }

        .ai-req-avatar {
            width: 40px;
            height: 40px;
            border-radius: 12px;
            background: linear-gradient(135deg, #6366f1, #8b5cf6);
            color: white;
            display: flex;
            align-items: center;
            justify-content: center;
            font-weight: 800;
            font-size: 1rem;
            flex-shrink: 0;
            box-shadow: 0 3px 10px rgba(99, 102, 241, 0.25);
        }

        .ai-req-info {
            flex: 1;
            min-width: 0;
            display: flex;
            flex-direction: column;
            gap: 1px;
        }

        .ai-req-info strong {
            font-size: 0.92rem;
            font-weight: 700;
            color: var(--text-main);
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .ai-req-email {
            font-size: 0.78rem;
            color: #94A3B8;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .ai-req-time {
            display: flex;
            align-items: center;
            gap: 4px;
            font-size: 0.72rem;
            color: #94a3b8;
            font-weight: 600;
            white-space: nowrap;
            flex-shrink: 0;
        }

        .ai-req-details {
            display: flex;
            flex-wrap: wrap;
            gap: 0.4rem;
            margin-bottom: 0.85rem;
        }

        .ai-req-tag {
            font-size: 0.75rem;
            font-weight: 600;
            padding: 3px 9px;
            border-radius: 8px;
            background: #f1f5f9;
            color: #475569;
            border: 1px solid #e2e8f0;
        }

        .ai-req-actions {
            display: flex;
            gap: 0.45rem;
            flex-wrap: wrap;
        }

        .ai-req-btn {
            display: inline-flex;
            align-items: center;
            gap: 5px;
            padding: 0.45rem 0.75rem;
            border-radius: 10px;
            font-size: 0.8rem;
            font-weight: 700;
            border: 1.5px solid transparent;
            cursor: pointer;
            transition: all 0.25s cubic-bezier(0.4, 0, 0.2, 1);
        }

        .ai-req-btn.grant {
            background: linear-gradient(135deg, #10b981, #059669);
            color: white;
            box-shadow: 0 3px 10px rgba(16, 185, 129, 0.25);
        }

        .ai-req-btn.grant:hover {
            transform: translateY(-1px);
            box-shadow: 0 5px 16px rgba(16, 185, 129, 0.35);
        }

        .ai-req-btn.mail {
            background: linear-gradient(135deg, #6366f1, #4f46e5);
            color: white;
            box-shadow: 0 3px 10px rgba(99, 102, 241, 0.25);
        }

        .ai-req-btn.mail:hover {
            transform: translateY(-1px);
            box-shadow: 0 5px 16px rgba(99, 102, 241, 0.35);
        }

        .ai-req-btn.dismiss {
            background: transparent;
            border-color: #fee2e2;
            color: #ef4444;
            padding: 0.45rem;
        }

        .ai-req-btn.dismiss:hover {
            background: #fef2f2;
            border-color: #fca5a5;
        }
      `})]})};export{da as default};
