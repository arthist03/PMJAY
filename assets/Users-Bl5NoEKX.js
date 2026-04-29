import{j as e,u as Ne,z as o}from"./index-C6yhrMk7.js";import{b as n}from"./charts-DfZyhr68.js";import{L as ke,U as Ae}from"./Layout-BqvOq88F.js";import{D as Se,a as ze,M as P,u as Ce}from"./useExport-CMJ8RBhk.js";import{u as H,a as J}from"./useFirestore-CtujQznv.js";import{c as j}from"./icon-AMQit6jK.js";import{S as Q}from"./search-Br_ZoLhK.js";import{Z as De,C as Ee}from"./zap-Blsh1R1n.js";import{C as qe}from"./check-circle-8z23xTfA.js";import{E as Ue}from"./eye-B0sM3O2T.js";import{a as Te,U as Me}from"./user-x-BIhnMrPh.js";import{f as v}from"./format-DkB8xYvv.js";import"./firebase-Bb-xsTMg.js";import"./excel-VTUIx_NK.js";const Ie=j("Pen",[["path",{d:"M17 3a2.85 2.83 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5Z",key:"5qss01"}]]);const ee=j("Send",[["path",{d:"m22 2-7 20-4-9-9-4Z",key:"1q3vgg"}],["path",{d:"M22 2 11 13",key:"nzbqef"}]]);const L=j("Sparkles",[["path",{d:"m12 3-1.912 5.813a2 2 0 0 1-1.275 1.275L3 12l5.813 1.912a2 2 0 0 1 1.275 1.275L12 21l1.912-5.813a2 2 0 0 1 1.275-1.275L21 12l-5.813-1.912a2 2 0 0 1-1.275-1.275L12 3Z",key:"17u4zn"}],["path",{d:"M5 3v4",key:"bklmnn"}],["path",{d:"M19 17v4",key:"iiml17"}],["path",{d:"M3 5h4",key:"nem4j1"}],["path",{d:"M17 19h4",key:"lbex7p"}]]);const Pe=j("Target",[["circle",{cx:"12",cy:"12",r:"10",key:"1mglay"}],["circle",{cx:"12",cy:"12",r:"6",key:"1vlfrh"}],["circle",{cx:"12",cy:"12",r:"2",key:"1c9p78"}]]);const Le=j("XCircle",[["circle",{cx:"12",cy:"12",r:"10",key:"1mglay"}],["path",{d:"m15 9-6 6",key:"1uzhvr"}],["path",{d:"m9 9 6 6",key:"z0biqf"}]]),Fe=({type:t,text:c})=>{const x=(()=>{switch(t){case"active":case"success":return{bg:"#E6F6ED",color:"#009C46"};case"inactive":case"error":case"danger":return{bg:"#FEF2F2",color:"#D90000"};case"warning":return{bg:"#FFFBE6",color:"#FFA600"};default:return{bg:"#E0F2FE",color:"#0080FF"}}})();return e.jsxs("span",{className:"badge",style:{backgroundColor:x.bg,color:x.color},children:[c,e.jsx("style",{children:`
        .badge {
          display: inline-flex;
          align-items: center;
          padding: 0.25rem 0.75rem;
          border-radius: 100px;
          font-size: 0.75rem;
          font-weight: 600;
          text-transform: uppercase;
          letter-spacing: 0.05em;
        }
      `})]})},ra=()=>{const{user:t}=Ne(),{data:c,loading:F}=H("users"),{data:x}=H(t?.role==="super_admin"?"aiAccessRequests":null),{updateDocument:h}=J("users"),{updateDocument:$}=J("aiAccessRequests"),{exportToExcel:ae}=Ce(),[g,se]=n.useState(""),[w,re]=n.useState(""),[N,te]=n.useState(""),[k,ie]=n.useState(""),[l,ne]=n.useState(null),[i,u]=n.useState(null),[oe,A]=n.useState(!1),[le,O]=n.useState(!1),[ce,S]=n.useState(!1),[m,E]=n.useState("all"),[b,B]=n.useState([]),[z,_]=n.useState(""),[$e,de]=n.useState(null),[R,q]=n.useState(""),[Y,U]=n.useState(""),[T,G]=n.useState(!1),[Oe,Be]=n.useState(null),C=n.useMemo(()=>(x||[]).filter(a=>a.status==="pending"),[x]),me=async a=>{if(!(!t||t.role!=="super_admin"))try{await h(a.uid,{aiEnabled:!0}),await $(a.id,{status:"approved",approvedAt:new Date}),o.success(`✅ AI access granted to ${a.userName}`),pe(a)}catch{o.error("Failed to grant AI access.")}},pe=a=>{const r=(a.userName||"User").split(" ")[0],p=a.userEmail,f=encodeURIComponent(`🎉 AI Access Granted — Welcome, ${r}!`),d=encodeURIComponent(`Hi ${r},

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
Team MediPackages 💊`);window.open(`mailto:${p}?subject=${f}&body=${d}`,"_self"),o.success(`Mail client opened for ${r}`)},ue=async a=>{try{await $(a.id,{status:"dismissed",dismissedAt:new Date}),o.success("Request dismissed")}catch{o.error("Failed to dismiss request.")}},V=n.useMemo(()=>[...new Set(c.map(a=>a.department).filter(Boolean))],[c]),K=n.useMemo(()=>[...new Set(c.map(a=>a.position).filter(a=>!!a&&a!=="Admin"))],[c]),Z=n.useMemo(()=>c.filter(a=>{if(a.role==="super_admin")return!1;const s=(a.fullName||"").toLowerCase().includes(g.toLowerCase())||(a.email||"").toLowerCase().includes(g.toLowerCase())||(a.department||"").toLowerCase().includes(g.toLowerCase()),r=w?a.department===w:!0,p=N?a.position===N:!0,f=k?k==="active"?a.isActive!==!1:a.isActive===!1:!0;return s&&r&&p&&f}),[c,g,w,N,k]),D=n.useMemo(()=>(c||[]).filter(a=>a.isActive!==!1&&a.role!=="super_admin"),[c]),fe=n.useMemo(()=>{let a=[...D||[]];if(z.trim()){const s=z.toLowerCase();a=a.filter(r=>(r.fullName||"").toLowerCase().includes(s)||(r.email||"").toLowerCase().includes(s))}return a.sort((s,r)=>(r.fcmToken?1:0)-(s.fcmToken?1:0))},[D,z]),xe=a=>{const s=c.find(r=>r.id===a);!s||!s.fcmToken||B(r=>r.includes(a)?r.filter(p=>p!==a):[...r,a])},he=async()=>{const a=Z.map(s=>({Name:s.fullName,Email:s.email,Department:s.department,Position:s.position,Experience:s.yearsOfExperience||s.experience,LastLogin:s.lastLogin&&typeof s.lastLogin.toDate=="function"?v(s.lastLogin.toDate(),"dd MMM yyyy, h:mm a"):"-",Status:s.isActive!==!1?"Active":"Deactivated"}));await ae(a,`MediPackages_Users_${v(new Date,"yyyy-MM-dd")}`)},ge=async a=>{a.preventDefault();try{const s={fullName:i.fullName,department:i.department,position:i.position,yearsOfExperience:i.yearsOfExperience||i.experience};if(t&&t.role==="super_admin"){s.role=i.role;const r=parseInt(i.aiLimit);!isNaN(r)&&r>=1e3&&(s.aiLimit=r)}await h(i.id,s),o.success("User updated successfully"),A(!1)}catch{}},be=async a=>{if(!t||t.role!=="super_admin")return;const s=a.aiEnabled!==!0;try{await h(a.id,{aiEnabled:s}),o.success(s?`✅ AI access granted to ${a.fullName}`:`🔒 AI access revoked from ${a.fullName}`)}catch{o.error("Failed to update AI access.")}},ye=async a=>{if(!t||t.role!=="super_admin")return;const s=!a.isSecurityExempt;try{await h(a.id,{isSecurityExempt:s}),o.success(s?`🛡️ Security Bypass GRANTED for ${a.fullName}`:`🔐 Security Bypass REVOKED for ${a.fullName}`)}catch{o.error("Failed to update Security Bypass.")}},ve=async a=>{const s=a.isActive===!1,r=s?"Activate":"Deactivate";if(window.confirm(`Are you sure you want to ${r.toLowerCase()} ${a.fullName}?`))try{await h(a.id,{isActive:s}),o.success(`User ${r}d successfully`)}catch{}},je=async a=>{a.preventDefault();let s=[];if(m==="selected"){if(s=c.filter(d=>b.includes(d.id)&&d.fcmToken),s.length===0){o.error("Please explicitly select at least one user to broadcast to.");return}}else if(s=c.filter(d=>d.fcmToken&&d.isActive!==!1),s.length===0){o.error("No active users have a registered Push Token.");return}const r="https://medipackages.vercel.app",p="maa_yojana_secret_token_123";G(!0);const f=o.loading(`Broadcasting via secure backend to ${s.length} user(s)...`);try{const d=s.map(y=>({token:y.fcmToken,title:R.replace(/{{name}}/g,y.fullName?.split(" ")[0]||"User"),body:Y.replace(/{{name}}/g,y.fullName?.split(" ")[0]||"User"),icon:"not_icon",color:"#0052D4"})),I=await fetch(`${r}/send-push`,{method:"POST",headers:{"Content-Type":"application/json","X-API-Key":p},body:JSON.stringify({messages:d})});if(!I.ok){const y=await I.json().catch(()=>({}));throw new Error(y.detail||"Backend proxy failed")}const X=(await I.json()).sent||0;X===0?o.error("All push notifications failed. Check Server Key.",{id:f}):(o.success(`Push Complete: ${X}/${s.length} sent!`,{id:f}),S(!1),q(""),U(""))}catch(d){console.error(d),o.error("Critical error while sending: "+d.message,{id:f})}finally{G(!1)}},W=t&&t.role==="super_admin",M=a=>{if(!a.isOnline)return!1;if(!a.lastActiveAt)return!0;const s=typeof a.lastActiveAt.toDate=="function"?a.lastActiveAt.toDate().getTime():new Date(a.lastActiveAt).getTime();return Date.now()-s<=18e4},we=[{header:"#",width:"50px",render:(a,s)=>s+1},{header:"User / Email",accessor:"fullName",render:a=>e.jsxs("div",{style:{display:"flex",flexDirection:"column"},children:[e.jsxs("div",{className:"font-medium",style:{display:"flex",alignItems:"center",gap:"8px"},children:[M(a)&&e.jsx("div",{style:{width:"8px",height:"8px",borderRadius:"50%",backgroundColor:"#10B981",boxShadow:"0 0 6px #10B981",flexShrink:0},title:"Online"}),a.fullName||"N/A"]}),e.jsx("span",{style:{color:"#64748b",fontSize:"0.80rem",marginTop:"2px",marginLeft:M(a)?"16px":"0"},children:a.email||"N/A"})]})},{header:"Department",accessor:"department"},{header:"Position / Exp.",accessor:"position",render:a=>e.jsxs("div",{style:{display:"flex",flexDirection:"column"},children:[e.jsx("span",{className:"font-medium",children:a.position||"N/A"}),e.jsx("span",{style:{color:"#64748b",fontSize:"0.80rem",marginTop:"2px"},children:a.yearsOfExperience||a.experience?`${a.yearsOfExperience||a.experience} Years`:"-"})]})},{header:"Last Login",accessor:"lastLogin",render:a=>a.lastLogin&&typeof a.lastLogin.toDate=="function"?v(a.lastLogin.toDate(),"dd MMM, h:mm a"):"-"},{header:"Status",accessor:"isActive",render:a=>e.jsx(Fe,{type:a.isActive!==!1?"success":"error",text:a.isActive!==!1?"Active":"Deactivated"})},...W?[{header:"AI Access",width:"120px",render:a=>e.jsx("div",{className:"ai-toggle-wrapper",onClick:()=>be(a),title:a.aiEnabled===!0?"AI enabled — click to revoke":"AI disabled — click to grant",children:e.jsx("button",{className:`modern-toggle ${a.aiEnabled===!0?"on":"off"}`,children:e.jsx("span",{className:"modern-toggle-thumb"})})})},{header:"Security Bypass",width:"130px",render:a=>e.jsx("div",{className:"ai-toggle-wrapper",onClick:()=>ye(a),title:a.isSecurityExempt?"Security Bypassed — click to secure":"Secured — click to bypass (allows sideloaded APK)",children:e.jsx("button",{className:`modern-toggle ${a.isSecurityExempt?"on":"off"}`,children:e.jsx("span",{className:"modern-toggle-thumb"})})})}]:[],{header:"Actions",width:"150px",render:a=>e.jsxs("div",{className:"action-buttons",children:[e.jsx("button",{className:"icon-btn",onClick:()=>{ne(a),O(!0)},children:e.jsx(Ue,{size:16})}),e.jsx("button",{className:"icon-btn",onClick:()=>{u(a),A(!0)},children:e.jsx(Ie,{size:16})}),e.jsx("button",{className:`icon-btn ${a.isActive!==!1?"text-red":"text-green"}`,onClick:()=>ve(a),title:a.isActive!==!1?"Deactivate":"Activate",children:a.isActive!==!1?e.jsx(Te,{size:16}):e.jsx(Me,{size:16})})]})}];return e.jsxs(ke,{children:[e.jsxs("div",{className:"page-header",children:[e.jsx("div",{style:{minWidth:0},children:e.jsx("h1",{style:{fontSize:"clamp(1.1rem, 4vw, 1.75rem)",whiteSpace:"nowrap",overflow:"hidden",textOverflow:"ellipsis"},children:"Users Management"})}),e.jsxs("div",{className:"page-header-actions",children:[t&&t.role==="super_admin"&&e.jsx(e.Fragment,{children:e.jsxs("button",{className:"btn btn-broadcast",onClick:()=>{E("all"),B([]),_(""),de(null),q(""),U(""),S(!0)},children:[e.jsx(ee,{size:15,className:"icon-lift"})," ",e.jsx("span",{children:"Broadcast Push"})]})}),e.jsxs("button",{className:"btn btn-success btn-export",onClick:he,children:[e.jsx(Se,{size:15})," ",e.jsx("span",{children:"Export"})]})]})]}),e.jsxs("div",{className:"toolbar",children:[e.jsxs("div",{className:"search-box",children:[e.jsx(Q,{size:18,className:"search-icon"}),e.jsx("input",{type:"text",placeholder:"Search by name, email, or department...",value:g,onChange:a=>se(a.target.value)})]}),e.jsxs("div",{className:"filters",children:[e.jsxs("select",{value:w,onChange:a=>re(a.target.value),children:[e.jsx("option",{value:"",children:"All Departments"}),V.map(a=>e.jsx("option",{value:a,children:a},a))]}),e.jsxs("select",{value:N,onChange:a=>te(a.target.value),children:[e.jsx("option",{value:"",children:"All Positions"}),K.map(a=>e.jsx("option",{value:a,children:a},a))]}),e.jsxs("select",{value:k,onChange:a=>ie(a.target.value),children:[e.jsx("option",{value:"",children:"All Status"}),e.jsx("option",{value:"active",children:"Active"}),e.jsx("option",{value:"deactivated",children:"Deactivated"})]})]})]}),t&&t.role==="super_admin"&&e.jsxs("div",{className:"ai-requests-section",children:[e.jsxs("div",{className:"ai-requests-header",children:[e.jsxs("div",{className:"ai-requests-title",children:[e.jsx("div",{className:"ai-requests-icon-wrap",children:e.jsx(De,{size:18})}),e.jsx("h2",{children:"AI Access Requests"}),C.length>0&&e.jsx("span",{className:"ai-requests-badge",children:C.length})]}),e.jsx("p",{className:"ai-requests-subtitle",children:"Users requesting AI feature access"})]}),C.length>0?e.jsx("div",{className:"ai-requests-grid",children:C.map((a,s)=>e.jsxs("div",{className:"ai-request-card",style:{animationDelay:`${s*.08}s`},children:[e.jsxs("div",{className:"ai-req-top",children:[e.jsx("div",{className:"ai-req-avatar",children:(a.userName||"?")[0].toUpperCase()}),e.jsxs("div",{className:"ai-req-info",children:[e.jsx("strong",{children:a.userName||"Unknown"}),e.jsx("span",{className:"ai-req-email",children:a.userEmail||"-"})]}),e.jsxs("div",{className:"ai-req-time",children:[e.jsx(Ee,{size:12}),a.requestedAt&&typeof a.requestedAt.toDate=="function"?v(a.requestedAt.toDate(),"dd MMM, h:mm a"):"Just now"]})]}),e.jsxs("div",{className:"ai-req-details",children:[a.hospital&&e.jsxs("span",{className:"ai-req-tag",children:["🏥 ",a.hospital]}),a.position&&e.jsxs("span",{className:"ai-req-tag",children:["💼 ",a.position]}),(a.department||c?.find(r=>r.id===a.uid)?.department)&&e.jsxs("span",{className:"ai-req-tag",children:["🏛️ ",a.department||c?.find(r=>r.id===a.uid)?.department]})]}),e.jsxs("div",{className:"ai-req-actions",children:[e.jsxs("button",{className:"ai-req-btn grant",onClick:()=>me(a),title:"Grant AI Access",children:[e.jsx(qe,{size:15}),e.jsx("span",{children:"Grant Access"})]}),e.jsx("button",{className:"ai-req-btn dismiss",onClick:()=>ue(a),title:"Dismiss request",children:e.jsx(Le,{size:14})})]})]},a.id))}):e.jsx("div",{style:{padding:"2.5rem",textAlign:"center",background:"#f8fafc",borderRadius:"16px",border:"1.5px dashed #cbd5e1",color:"#64748b",fontSize:"0.9rem",fontWeight:"600"},children:"No pending AI access requests at the moment."})]}),e.jsxs("div",{className:"card",children:[e.jsx(ze,{columns:we,data:Z,rowClassName:a=>M(a)?"online-row":""}),F&&e.jsx("div",{style:{padding:"1rem"},children:e.jsx("p",{children:"Loading..."})})]}),e.jsx(P,{isOpen:le,onClose:()=>O(!1),title:"User Details",children:l&&e.jsxs("div",{className:"user-details-grid",children:[e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Full Name"}),e.jsx("p",{children:l.fullName})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Email"}),e.jsx("p",{children:l.email||"N/A"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Department"}),e.jsx("p",{children:l.department})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Position"}),e.jsx("p",{children:l.position})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Experience"}),e.jsx("p",{children:l.yearsOfExperience||l.experience?`${l.yearsOfExperience||l.experience} Years`:"-"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Role"}),e.jsx("p",{className:"badge-role",children:l.role||"User"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Status"}),e.jsx("p",{children:l.isActive!==!1?"Active":"Deactivated"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Date Joined"}),e.jsx("p",{children:l.createdAt&&typeof l.createdAt.toDate=="function"?v(l.createdAt.toDate(),"PPP"):"-"})]}),W&&e.jsxs(e.Fragment,{children:[e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"AI Access"}),e.jsx("div",{className:"ai-toggle-wrapper",style:{cursor:"default"},children:e.jsx("button",{className:`modern-toggle ${l.aiEnabled===!0?"on":"off"}`,style:{cursor:"default"},children:e.jsx("span",{className:"modern-toggle-thumb"})})})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Security Bypass"}),e.jsx("div",{className:"ai-toggle-wrapper",style:{cursor:"default"},children:e.jsx("button",{className:`modern-toggle ${l.isSecurityExempt?"on":"off"}`,style:{cursor:"default"},children:e.jsx("span",{className:"modern-toggle-thumb"})})})]})]})]})}),e.jsx(P,{isOpen:oe,onClose:()=>A(!1),title:"Edit User",children:i&&e.jsxs("form",{onSubmit:ge,className:"edit-form-modern",children:[e.jsxs("div",{className:"form-grid",children:[e.jsxs("div",{className:"form-group full-width",children:[e.jsx("label",{children:"Full Name"}),e.jsx("input",{type:"text",value:i.fullName||"",onChange:a=>u({...i,fullName:a.target.value}),className:"form-input-modern"})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Department"}),e.jsxs("select",{value:i.department||"",onChange:a=>u({...i,department:a.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"",children:"Select Department"}),V.map(a=>e.jsx("option",{value:a,children:a},a))]})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Position"}),e.jsxs("select",{value:i.position||"",onChange:a=>u({...i,position:a.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"",children:"Select Position"}),K.map(a=>e.jsx("option",{value:a,children:a},a))]})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Experience (Years)"}),e.jsx("input",{type:"number",value:i.yearsOfExperience||i.experience||"",onChange:a=>u({...i,yearsOfExperience:a.target.value}),className:"form-input-modern"})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Role"}),t&&t.role==="super_admin"?e.jsxs("select",{value:i.role||"user",onChange:a=>u({...i,role:a.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"user",children:"User"}),e.jsx("option",{value:"admin",children:"Admin"})]}):e.jsxs("div",{className:"form-input-modern readonly",style:{backgroundColor:"#f3f4f6",color:"#6b7280"},children:[i.role==="admin"?"Admin":"User",e.jsx("span",{style:{marginLeft:"8px",fontSize:"0.75rem",color:"#ef4444"},children:"(Only Super Admin can change roles)"})]})]}),t&&t.role==="super_admin"&&e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"AI Token Limit / Day"}),e.jsx("input",{type:"number",min:"1000",step:"1000",value:i.aiLimit??1e5,onChange:a=>u({...i,aiLimit:a.target.value}),className:"form-input-modern",placeholder:"e.g. 100000"}),e.jsx("span",{style:{fontSize:"0.72rem",color:"#64748b"},children:"Min 1,000 tokens. Default is 100,000."})]})]}),e.jsxs("div",{className:"modal-actions-modern",children:[e.jsx("button",{type:"button",className:"btn btn-secondary",onClick:()=>A(!1),children:"Cancel"}),e.jsx("button",{type:"submit",className:"btn btn-primary",children:"Save Changes"})]})]})}),t&&t.role==="super_admin"&&e.jsx(P,{isOpen:ce,onClose:()=>S(!1),title:"Broadcast Push",size:"lg",children:e.jsxs("form",{onSubmit:je,className:"push-form-premium",children:[e.jsxs("div",{className:"section-modern",children:[e.jsx("label",{className:"section-label",children:"Target Audience"}),e.jsxs("div",{className:"audience-cards",children:[e.jsxs("label",{className:`audience-card ${m==="all"?"active":""}`,children:[e.jsx("input",{type:"radio",name:"target",value:"all",checked:m==="all",onChange:()=>E("all"),hidden:!0}),e.jsx("div",{className:"card-icon-wrap all",children:e.jsx(Ae,{size:20})}),e.jsxs("div",{className:"card-content",children:[e.jsx("div",{className:"card-title",children:"All Active Users"}),e.jsxs("div",{className:"card-subtitle",children:[e.jsx("span",{className:"badge-pulse"}),"Broadcast to ",D.length," active devices"]})]}),m==="all"&&e.jsx("div",{className:"card-check",children:e.jsx(L,{size:12})})]}),e.jsxs("label",{className:`audience-card ${m==="selected"?"active":""}`,children:[e.jsx("input",{type:"radio",name:"target",value:"selected",checked:m==="selected",onChange:()=>E("selected"),hidden:!0}),e.jsx("div",{className:"card-icon-wrap selected",children:e.jsx(Pe,{size:20})}),e.jsxs("div",{className:"card-content",children:[e.jsx("div",{className:"card-title",children:"Specific Users"}),e.jsx("div",{className:"card-subtitle",children:"Choose manually from list"})]}),m==="selected"&&e.jsx("div",{className:"card-check",children:e.jsx(L,{size:12})})]})]}),m==="selected"&&e.jsxs("div",{className:"modern-user-selector",children:[e.jsxs("div",{className:"selector-header",children:[e.jsx(Q,{size:14,className:"selector-icon"}),e.jsx("input",{type:"text",placeholder:"Search users...",value:z,onChange:a=>_(a.target.value)}),e.jsxs("div",{className:"selection-count",children:[b.length," ",e.jsx("span",{style:{opacity:.7},children:"Selected"})]})]}),e.jsx("div",{className:"user-list-scroller",children:fe.map(a=>e.jsxs("label",{className:`user-item-row ${b.includes(a.id)?"selected":""} ${a.fcmToken?"":"row-disabled"}`,children:[e.jsx("div",{className:"checkbox-wrap",children:e.jsx("input",{type:"checkbox",checked:b.includes(a.id),onChange:()=>xe(a.id),disabled:!a.fcmToken})}),e.jsxs("div",{className:"user-info",children:[e.jsxs("span",{className:"user-name",children:[a.fullName," ",a.department&&`• ${a.department}`]}),e.jsx("span",{className:"user-email",children:a.email})]}),!a.fcmToken&&e.jsx("span",{className:"no-device-tag",children:"No Device"})]},a.id))})]}),e.jsxs("div",{className:"personalization-alert",children:[e.jsx("div",{className:"alert-icon-wrap",children:e.jsx(L,{size:16})}),e.jsxs("div",{className:"alert-text",children:["Use ",e.jsx("code",{className:"tag-code",children:"{{name}}"})," in your message to insert the user's name automatically."]})]})]}),e.jsxs("div",{className:"form-group-modern",children:[e.jsx("label",{children:"Message Title"}),e.jsx("input",{type:"text",value:R,onChange:a=>q(a.target.value),placeholder:"e.g. Healthcare update for {{name}}",className:"premium-input",required:!0})]}),e.jsxs("div",{className:"form-group-modern",style:{marginTop:"1rem"},children:[e.jsx("label",{children:"Content Description"}),e.jsx("textarea",{value:Y,onChange:a=>U(a.target.value),placeholder:"Write your announcement here...",className:"premium-input textarea",rows:4,required:!0})]}),e.jsxs("div",{className:"premium-modal-actions",children:[e.jsx("button",{type:"button",className:"btn-cancel",onClick:()=>S(!1),disabled:T,children:"Cancel"}),e.jsx("button",{type:"submit",className:"btn-send-premium",disabled:T||m==="all"&&D.length===0||m==="selected"&&b.length===0,children:T?e.jsx(e.Fragment,{children:"Processing..."}):e.jsxs(e.Fragment,{children:["Send Broadcast ",e.jsx(ee,{size:16,className:"icon-lift"})]})})]})]})}),e.jsx("style",{children:`
        .push-form-premium {
            display: flex;
            flex-direction: column;
            gap: 1.25rem;
        }

        .section-label {
            font-size: 0.8rem;
            font-weight: 700;
            color: #64748b;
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
            background: #ffffff;
            border: 1.5px solid #e2e8f0;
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
            border-color: #3b82f6;
            background: #eff6ff;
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

        .card-title { font-weight: 700; font-size: 0.95rem; color: #1e293b; }
        .card-subtitle { font-size: 0.75rem; color: #64748b; margin-top: 2px; display: flex; align-items: center; gap: 6px; }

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
            border: 1.5px solid #e2e8f0;
            border-radius: 12px;
            background: white;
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
            background: #f8fafc;
            border-bottom: 1.5px solid #e2e8f0;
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
            color: #1e293b;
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

        .user-item-row {
            display: flex;
            align-items: center;
            padding: 0.75rem 1rem;
            border-bottom: 1px solid #f1f5f9;
            cursor: pointer;
            transition: background 0.2s;
        }

        .user-item-row:last-child { border-bottom: none; }
        .user-item-row:hover { background: #f8fafc; }
        .user-item-row.selected { background: #eff6ff; }

        .checkbox-wrap { margin-right: 12px; }
        .checkbox-wrap input { width: 16px; height: 16px; border-radius: 4px; pointer-events: none; }

        .user-info { display: flex; flex-direction: column; flex: 1; }
        .user-name { font-size: 0.85rem; font-weight: 600; color: #1e293b; }
        .user-email { font-size: 0.75rem; color: #64748b; }

        .row-disabled {
            opacity: 0.5;
            background: #f8fafc;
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
            background: #f0f9ff;
            border: 1px solid #bae6fd;
            padding: 12px 16px;
            border-radius: 12px;
            margin-bottom: 1.25rem;
        }

        .alert-icon-wrap { color: #0ea5e9; flex-shrink: 0; }
        .alert-text { font-size: 0.85rem; color: #0369a1; line-height: 1.4; }
        .tag-code { background: #ffffff; border: 1px solid #bae6fd; padding: 2px 6px; border-radius: 6px; font-weight: 700; color: #0284c7; font-family: ui-monospace, monospace; }

        .form-group-modern label {
            font-size: 0.85rem;
            font-weight: 700;
            color: #1e293b;
            margin-bottom: 0.5rem;
            display: block;
        }

        .premium-input {
            width: 100%;
            padding: 0.85rem 1rem;
            background: #f8fafc;
            border: 1.5px solid #e2e8f0;
            border-radius: 10px;
            font-size: 0.95rem;
            transition: all 0.2s;
            color: #1e293b;
        }

        .premium-input:focus {
            background: #ffffff;
            border-color: #3b82f6;
            box-shadow: 0 0 0 4px rgba(59, 130, 246, 0.1);
            outline: none;
        }

        .premium-input::placeholder { color: #94a3b8; }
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
            background: white;
            border: 1.5px solid #e2e8f0;
            border-radius: 10px;
            font-weight: 600;
            color: #64748b;
            transition: all 0.2s;
        }

        .btn-cancel:hover { background: #f8fafc; color: #1e293b; }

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
           background: white;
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
           background: white;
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
            gap: 1rem;
        }

        .form-group {
            display: flex;
            flex-direction: column;
            gap: 0.5rem;
        }

        .full-width {
            grid-column: span 2;
        }

        .form-group label {
             font-size: 0.875rem;
             font-weight: 600;
             color: var(--text-main);
        }

        .form-input-modern {
            padding: 0.75rem;
            border: 1px solid var(--border-color);
            border-radius: var(--radius-md);
            font-size: 0.95rem;
            transition: all 0.2s;
            width: 100%;
        }

        .form-input-modern:focus {
            border-color: var(--primary-blue);
            outline: none;
            box-shadow: 0 0 0 2px rgba(0, 128, 255, 0.1);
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
            color: #0f172a;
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
            color: #64748b;
            margin: 4px 0 0 42px;
        }

        .ai-requests-grid {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(360px, 1fr));
            gap: 1rem;
        }

        .ai-request-card {
            background: linear-gradient(135deg, #ffffff 0%, #f8faff 100%);
            border: 1.5px solid #e0e7ff;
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
            color: #0f172a;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .ai-req-email {
            font-size: 0.78rem;
            color: #64748b;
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
      `})]})};export{ra as default};
