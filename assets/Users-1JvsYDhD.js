import{j as e,u as xe,z as c}from"./index-Bk409Rww.js";import{b as i}from"./charts-DfZyhr68.js";import{L as he,U as ge}from"./Layout-C8N9UTrp.js";import{D as be,a as ve,M as P,u as je}from"./useExport-Bth3uMiR.js";import{u as ye,a as Ne}from"./useFirestore-BrrM-GNU.js";import{c as z}from"./icon-AMQit6jK.js";import{S as H}from"./search-Br_ZoLhK.js";import{E as we}from"./eye-B0sM3O2T.js";import{a as ke,U as Se}from"./user-x-BIhnMrPh.js";import{f as A}from"./format-DkB8xYvv.js";import"./firebase-CxJuFEAJ.js";import"./excel-VTUIx_NK.js";const Ae=z("Pen",[["path",{d:"M17 3a2.85 2.83 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5Z",key:"5qss01"}]]);const J=z("Send",[["path",{d:"m22 2-7 20-4-9-9-4Z",key:"1q3vgg"}],["path",{d:"M22 2 11 13",key:"nzbqef"}]]);const U=z("Sparkles",[["path",{d:"m12 3-1.912 5.813a2 2 0 0 1-1.275 1.275L3 12l5.813 1.912a2 2 0 0 1 1.275 1.275L12 21l1.912-5.813a2 2 0 0 1 1.275-1.275L21 12l-5.813-1.912a2 2 0 0 1-1.275-1.275L12 3Z",key:"17u4zn"}],["path",{d:"M5 3v4",key:"bklmnn"}],["path",{d:"M19 17v4",key:"iiml17"}],["path",{d:"M3 5h4",key:"nem4j1"}],["path",{d:"M17 19h4",key:"lbex7p"}]]);const ze=z("Target",[["circle",{cx:"12",cy:"12",r:"10",key:"1mglay"}],["circle",{cx:"12",cy:"12",r:"6",key:"1vlfrh"}],["circle",{cx:"12",cy:"12",r:"2",key:"1c9p78"}]]),Ce=({type:n,text:o})=>{const p=(()=>{switch(n){case"active":case"success":return{bg:"#E6F6ED",color:"#009C46"};case"inactive":case"error":case"danger":return{bg:"#FEF2F2",color:"#D90000"};case"warning":return{bg:"#FFFBE6",color:"#FFA600"};default:return{bg:"#E0F2FE",color:"#0080FF"}}})();return e.jsxs("span",{className:"badge",style:{backgroundColor:p.bg,color:p.color},children:[o,e.jsx("style",{children:`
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
      `})]})},Ve=()=>{const{user:n}=xe(),{data:o,loading:M}=ye("users"),{updateDocument:p}=Ne("users"),{exportToExcel:W}=je(),[x,X]=i.useState(""),[v,G]=i.useState(""),[j,Q]=i.useState(""),[y,ee]=i.useState(""),[l,ae]=i.useState(null),[r,u]=i.useState(null),[se,N]=i.useState(!1),[re,O]=i.useState(!1),[te,w]=i.useState(!1),[d,C]=i.useState("all"),[h,$]=i.useState([]),[k,I]=i.useState(""),[Ee,ie]=i.useState(null),[B,E]=i.useState(""),[_,D]=i.useState(""),[L,Y]=i.useState(!1),[De,Le]=i.useState(null),q=i.useMemo(()=>[...new Set(o.map(a=>a.department).filter(Boolean))],[o]),R=i.useMemo(()=>[...new Set(o.map(a=>a.position).filter(a=>!!a&&a!=="Admin"))],[o]),V=i.useMemo(()=>o.filter(a=>{if(a.role==="super_admin")return!1;const s=(a.fullName||"").toLowerCase().includes(x.toLowerCase())||(a.email||"").toLowerCase().includes(x.toLowerCase())||(a.department||"").toLowerCase().includes(x.toLowerCase()),t=v?a.department===v:!0,f=j?a.position===j:!0,g=y?y==="active"?a.isActive!==!1:a.isActive===!1:!0;return s&&t&&f&&g}),[o,x,v,j,y]),S=i.useMemo(()=>(o||[]).filter(a=>a.isActive!==!1&&a.role!=="super_admin"),[o]),ne=i.useMemo(()=>{let a=[...S||[]];if(k.trim()){const s=k.toLowerCase();a=a.filter(t=>(t.fullName||"").toLowerCase().includes(s)||(t.email||"").toLowerCase().includes(s))}return a.sort((s,t)=>(t.fcmToken?1:0)-(s.fcmToken?1:0))},[S,k]),le=a=>{const s=o.find(t=>t.id===a);!s||!s.fcmToken||$(t=>t.includes(a)?t.filter(f=>f!==a):[...t,a])},oe=async()=>{const a=V.map(s=>({Name:s.fullName,Email:s.email,Department:s.department,Position:s.position,Experience:s.yearsOfExperience||s.experience,LastLogin:s.lastLogin&&typeof s.lastLogin.toDate=="function"?A(s.lastLogin.toDate(),"dd MMM yyyy, h:mm a"):"-",Status:s.isActive!==!1?"Active":"Deactivated"}));await W(a,`MediPackages_Users_${A(new Date,"yyyy-MM-dd")}`)},ce=async a=>{a.preventDefault();try{const s={fullName:r.fullName,department:r.department,position:r.position,yearsOfExperience:r.yearsOfExperience||r.experience};if(n&&n.role==="super_admin"){s.role=r.role;const t=parseInt(r.aiLimit);!isNaN(t)&&t>=1e3&&(s.aiLimit=t)}await p(r.id,s),c.success("User updated successfully"),N(!1)}catch{}},de=async a=>{if(!n||n.role!=="super_admin")return;const s=a.aiEnabled!==!0;try{await p(a.id,{aiEnabled:s}),c.success(s?`✅ AI access granted to ${a.fullName}`:`🔒 AI access revoked from ${a.fullName}`)}catch{c.error("Failed to update AI access.")}},me=async a=>{if(!n||n.role!=="super_admin")return;const s=!a.isSecurityExempt;try{await p(a.id,{isSecurityExempt:s}),c.success(s?`🛡️ Security Bypass GRANTED for ${a.fullName}`:`🔐 Security Bypass REVOKED for ${a.fullName}`)}catch{c.error("Failed to update Security Bypass.")}},pe=async a=>{const s=a.isActive===!1,t=s?"Activate":"Deactivate";if(window.confirm(`Are you sure you want to ${t.toLowerCase()} ${a.fullName}?`))try{await p(a.id,{isActive:s}),c.success(`User ${t}d successfully`)}catch{}},ue=async a=>{a.preventDefault();let s=[];if(d==="selected"){if(s=o.filter(m=>h.includes(m.id)&&m.fcmToken),s.length===0){c.error("Please explicitly select at least one user to broadcast to.");return}}else if(s=o.filter(m=>m.fcmToken&&m.isActive!==!1),s.length===0){c.error("No active users have a registered Push Token.");return}const t="https://medipackages.vercel.app",f="maa_yojana_secret_token_123";Y(!0);const g=c.loading(`Broadcasting via secure backend to ${s.length} user(s)...`);try{const m=s.map(b=>({token:b.fcmToken,title:B.replace(/{{name}}/g,b.fullName?.split(" ")[0]||"User"),body:_.replace(/{{name}}/g,b.fullName?.split(" ")[0]||"User"),icon:"not_icon",color:"#0052D4"})),F=await fetch(`${t}/send-push`,{method:"POST",headers:{"Content-Type":"application/json","X-API-Key":f},body:JSON.stringify({messages:m})});if(!F.ok){const b=await F.json().catch(()=>({}));throw new Error(b.detail||"Backend proxy failed")}const Z=(await F.json()).sent||0;Z===0?c.error("All push notifications failed. Check Server Key.",{id:g}):(c.success(`Push Complete: ${Z}/${s.length} sent!`,{id:g}),w(!1),E(""),D(""))}catch(m){console.error(m),c.error("Critical error while sending: "+m.message,{id:g})}finally{Y(!1)}},K=n&&n.role==="super_admin",T=a=>{if(!a.isOnline)return!1;if(!a.lastActiveAt)return!0;const s=typeof a.lastActiveAt.toDate=="function"?a.lastActiveAt.toDate().getTime():new Date(a.lastActiveAt).getTime();return Date.now()-s<=18e4},fe=[{header:"#",width:"50px",render:(a,s)=>s+1},{header:"User / Email",accessor:"fullName",render:a=>e.jsxs("div",{style:{display:"flex",flexDirection:"column"},children:[e.jsxs("div",{className:"font-medium",style:{display:"flex",alignItems:"center",gap:"8px"},children:[T(a)&&e.jsx("div",{style:{width:"8px",height:"8px",borderRadius:"50%",backgroundColor:"#10B981",boxShadow:"0 0 6px #10B981",flexShrink:0},title:"Online"}),a.fullName||"N/A"]}),e.jsx("span",{style:{color:"#64748b",fontSize:"0.80rem",marginTop:"2px",marginLeft:T(a)?"16px":"0"},children:a.email||"N/A"})]})},{header:"Department",accessor:"department"},{header:"Position / Exp.",accessor:"position",render:a=>e.jsxs("div",{style:{display:"flex",flexDirection:"column"},children:[e.jsx("span",{className:"font-medium",children:a.position||"N/A"}),e.jsx("span",{style:{color:"#64748b",fontSize:"0.80rem",marginTop:"2px"},children:a.yearsOfExperience||a.experience?`${a.yearsOfExperience||a.experience} Years`:"-"})]})},{header:"Last Login",accessor:"lastLogin",render:a=>a.lastLogin&&typeof a.lastLogin.toDate=="function"?A(a.lastLogin.toDate(),"dd MMM, h:mm a"):"-"},{header:"Status",accessor:"isActive",render:a=>e.jsx(Ce,{type:a.isActive!==!1?"success":"error",text:a.isActive!==!1?"Active":"Deactivated"})},...K?[{header:"AI Access",width:"120px",render:a=>e.jsx("div",{className:"ai-toggle-wrapper",onClick:()=>de(a),title:a.aiEnabled===!0?"AI enabled — click to revoke":"AI disabled — click to grant",children:e.jsx("button",{className:`modern-toggle ${a.aiEnabled===!0?"on":"off"}`,children:e.jsx("span",{className:"modern-toggle-thumb"})})})},{header:"Security Bypass",width:"130px",render:a=>e.jsx("div",{className:"ai-toggle-wrapper",onClick:()=>me(a),title:a.isSecurityExempt?"Security Bypassed — click to secure":"Secured — click to bypass (allows sideloaded APK)",children:e.jsx("button",{className:`modern-toggle ${a.isSecurityExempt?"on":"off"}`,children:e.jsx("span",{className:"modern-toggle-thumb"})})})}]:[],{header:"Actions",width:"150px",render:a=>e.jsxs("div",{className:"action-buttons",children:[e.jsx("button",{className:"icon-btn",onClick:()=>{ae(a),O(!0)},children:e.jsx(we,{size:16})}),e.jsx("button",{className:"icon-btn",onClick:()=>{u(a),N(!0)},children:e.jsx(Ae,{size:16})}),e.jsx("button",{className:`icon-btn ${a.isActive!==!1?"text-red":"text-green"}`,onClick:()=>pe(a),title:a.isActive!==!1?"Deactivate":"Activate",children:a.isActive!==!1?e.jsx(ke,{size:16}):e.jsx(Se,{size:16})})]})}];return e.jsxs(he,{children:[e.jsxs("div",{className:"page-header",children:[e.jsx("div",{style:{minWidth:0},children:e.jsx("h1",{style:{fontSize:"clamp(1.1rem, 4vw, 1.75rem)",whiteSpace:"nowrap",overflow:"hidden",textOverflow:"ellipsis"},children:"Users Management"})}),e.jsxs("div",{className:"page-header-actions",children:[n&&n.role==="super_admin"&&e.jsx(e.Fragment,{children:e.jsxs("button",{className:"btn btn-broadcast",onClick:()=>{C("all"),$([]),I(""),ie(null),E(""),D(""),w(!0)},children:[e.jsx(J,{size:15,className:"icon-lift"})," ",e.jsx("span",{children:"Broadcast Push"})]})}),e.jsxs("button",{className:"btn btn-success btn-export",onClick:oe,children:[e.jsx(be,{size:15})," ",e.jsx("span",{children:"Export"})]})]})]}),e.jsxs("div",{className:"toolbar",children:[e.jsxs("div",{className:"search-box",children:[e.jsx(H,{size:18,className:"search-icon"}),e.jsx("input",{type:"text",placeholder:"Search by name, email, or department...",value:x,onChange:a=>X(a.target.value)})]}),e.jsxs("div",{className:"filters",children:[e.jsxs("select",{value:v,onChange:a=>G(a.target.value),children:[e.jsx("option",{value:"",children:"All Departments"}),q.map(a=>e.jsx("option",{value:a,children:a},a))]}),e.jsxs("select",{value:j,onChange:a=>Q(a.target.value),children:[e.jsx("option",{value:"",children:"All Positions"}),R.map(a=>e.jsx("option",{value:a,children:a},a))]}),e.jsxs("select",{value:y,onChange:a=>ee(a.target.value),children:[e.jsx("option",{value:"",children:"All Status"}),e.jsx("option",{value:"active",children:"Active"}),e.jsx("option",{value:"deactivated",children:"Deactivated"})]})]})]}),e.jsxs("div",{className:"card",children:[e.jsx(ve,{columns:fe,data:V,rowClassName:a=>T(a)?"online-row":""}),M&&e.jsx("div",{style:{padding:"1rem"},children:e.jsx("p",{children:"Loading..."})})]}),e.jsx(P,{isOpen:re,onClose:()=>O(!1),title:"User Details",children:l&&e.jsxs("div",{className:"user-details-grid",children:[e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Full Name"}),e.jsx("p",{children:l.fullName})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Email"}),e.jsx("p",{children:l.email||"N/A"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Department"}),e.jsx("p",{children:l.department})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Position"}),e.jsx("p",{children:l.position})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Experience"}),e.jsx("p",{children:l.yearsOfExperience||l.experience?`${l.yearsOfExperience||l.experience} Years`:"-"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Role"}),e.jsx("p",{className:"badge-role",children:l.role||"User"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Status"}),e.jsx("p",{children:l.isActive!==!1?"Active":"Deactivated"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Date Joined"}),e.jsx("p",{children:l.createdAt&&typeof l.createdAt.toDate=="function"?A(l.createdAt.toDate(),"PPP"):"-"})]}),K&&e.jsxs(e.Fragment,{children:[e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"AI Access"}),e.jsx("div",{className:"ai-toggle-wrapper",style:{cursor:"default"},children:e.jsx("button",{className:`modern-toggle ${l.aiEnabled===!0?"on":"off"}`,style:{cursor:"default"},children:e.jsx("span",{className:"modern-toggle-thumb"})})})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Security Bypass"}),e.jsx("div",{className:"ai-toggle-wrapper",style:{cursor:"default"},children:e.jsx("button",{className:`modern-toggle ${l.isSecurityExempt?"on":"off"}`,style:{cursor:"default"},children:e.jsx("span",{className:"modern-toggle-thumb"})})})]})]})]})}),e.jsx(P,{isOpen:se,onClose:()=>N(!1),title:"Edit User",children:r&&e.jsxs("form",{onSubmit:ce,className:"edit-form-modern",children:[e.jsxs("div",{className:"form-grid",children:[e.jsxs("div",{className:"form-group full-width",children:[e.jsx("label",{children:"Full Name"}),e.jsx("input",{type:"text",value:r.fullName||"",onChange:a=>u({...r,fullName:a.target.value}),className:"form-input-modern"})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Department"}),e.jsxs("select",{value:r.department||"",onChange:a=>u({...r,department:a.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"",children:"Select Department"}),q.map(a=>e.jsx("option",{value:a,children:a},a))]})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Position"}),e.jsxs("select",{value:r.position||"",onChange:a=>u({...r,position:a.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"",children:"Select Position"}),R.map(a=>e.jsx("option",{value:a,children:a},a))]})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Experience (Years)"}),e.jsx("input",{type:"number",value:r.yearsOfExperience||r.experience||"",onChange:a=>u({...r,yearsOfExperience:a.target.value}),className:"form-input-modern"})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Role"}),n&&n.role==="super_admin"?e.jsxs("select",{value:r.role||"user",onChange:a=>u({...r,role:a.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"user",children:"User"}),e.jsx("option",{value:"admin",children:"Admin"})]}):e.jsxs("div",{className:"form-input-modern readonly",style:{backgroundColor:"#f3f4f6",color:"#6b7280"},children:[r.role==="admin"?"Admin":"User",e.jsx("span",{style:{marginLeft:"8px",fontSize:"0.75rem",color:"#ef4444"},children:"(Only Super Admin can change roles)"})]})]}),n&&n.role==="super_admin"&&e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"AI Token Limit / Day"}),e.jsx("input",{type:"number",min:"1000",step:"1000",value:r.aiLimit??1e5,onChange:a=>u({...r,aiLimit:a.target.value}),className:"form-input-modern",placeholder:"e.g. 100000"}),e.jsx("span",{style:{fontSize:"0.72rem",color:"#64748b"},children:"Min 1,000 tokens. Default is 100,000."})]})]}),e.jsxs("div",{className:"modal-actions-modern",children:[e.jsx("button",{type:"button",className:"btn btn-secondary",onClick:()=>N(!1),children:"Cancel"}),e.jsx("button",{type:"submit",className:"btn btn-primary",children:"Save Changes"})]})]})}),n&&n.role==="super_admin"&&e.jsx(P,{isOpen:te,onClose:()=>w(!1),title:"Broadcast Push",size:"lg",children:e.jsxs("form",{onSubmit:ue,className:"push-form-premium",children:[e.jsxs("div",{className:"section-modern",children:[e.jsx("label",{className:"section-label",children:"Target Audience"}),e.jsxs("div",{className:"audience-cards",children:[e.jsxs("label",{className:`audience-card ${d==="all"?"active":""}`,children:[e.jsx("input",{type:"radio",name:"target",value:"all",checked:d==="all",onChange:()=>C("all"),hidden:!0}),e.jsx("div",{className:"card-icon-wrap all",children:e.jsx(ge,{size:20})}),e.jsxs("div",{className:"card-content",children:[e.jsx("div",{className:"card-title",children:"All Active Users"}),e.jsxs("div",{className:"card-subtitle",children:[e.jsx("span",{className:"badge-pulse"}),"Broadcast to ",S.length," active devices"]})]}),d==="all"&&e.jsx("div",{className:"card-check",children:e.jsx(U,{size:12})})]}),e.jsxs("label",{className:`audience-card ${d==="selected"?"active":""}`,children:[e.jsx("input",{type:"radio",name:"target",value:"selected",checked:d==="selected",onChange:()=>C("selected"),hidden:!0}),e.jsx("div",{className:"card-icon-wrap selected",children:e.jsx(ze,{size:20})}),e.jsxs("div",{className:"card-content",children:[e.jsx("div",{className:"card-title",children:"Specific Users"}),e.jsx("div",{className:"card-subtitle",children:"Choose manually from list"})]}),d==="selected"&&e.jsx("div",{className:"card-check",children:e.jsx(U,{size:12})})]})]}),d==="selected"&&e.jsxs("div",{className:"modern-user-selector",children:[e.jsxs("div",{className:"selector-header",children:[e.jsx(H,{size:14,className:"selector-icon"}),e.jsx("input",{type:"text",placeholder:"Search users...",value:k,onChange:a=>I(a.target.value)}),e.jsxs("div",{className:"selection-count",children:[h.length," ",e.jsx("span",{style:{opacity:.7},children:"Selected"})]})]}),e.jsx("div",{className:"user-list-scroller",children:ne.map(a=>e.jsxs("label",{className:`user-item-row ${h.includes(a.id)?"selected":""} ${a.fcmToken?"":"row-disabled"}`,children:[e.jsx("div",{className:"checkbox-wrap",children:e.jsx("input",{type:"checkbox",checked:h.includes(a.id),onChange:()=>le(a.id),disabled:!a.fcmToken})}),e.jsxs("div",{className:"user-info",children:[e.jsxs("span",{className:"user-name",children:[a.fullName," ",a.department&&`• ${a.department}`]}),e.jsx("span",{className:"user-email",children:a.email})]}),!a.fcmToken&&e.jsx("span",{className:"no-device-tag",children:"No Device"})]},a.id))})]}),e.jsxs("div",{className:"personalization-alert",children:[e.jsx("div",{className:"alert-icon-wrap",children:e.jsx(U,{size:16})}),e.jsxs("div",{className:"alert-text",children:["Use ",e.jsx("code",{className:"tag-code",children:"{{name}}"})," in your message to insert the user's name automatically."]})]})]}),e.jsxs("div",{className:"form-group-modern",children:[e.jsx("label",{children:"Message Title"}),e.jsx("input",{type:"text",value:B,onChange:a=>E(a.target.value),placeholder:"e.g. Healthcare update for {{name}}",className:"premium-input",required:!0})]}),e.jsxs("div",{className:"form-group-modern",style:{marginTop:"1rem"},children:[e.jsx("label",{children:"Content Description"}),e.jsx("textarea",{value:_,onChange:a=>D(a.target.value),placeholder:"Write your announcement here...",className:"premium-input textarea",rows:4,required:!0})]}),e.jsxs("div",{className:"premium-modal-actions",children:[e.jsx("button",{type:"button",className:"btn-cancel",onClick:()=>w(!1),disabled:L,children:"Cancel"}),e.jsx("button",{type:"submit",className:"btn-send-premium",disabled:L||d==="all"&&S.length===0||d==="selected"&&h.length===0,children:L?e.jsx(e.Fragment,{children:"Processing..."}):e.jsxs(e.Fragment,{children:["Send Broadcast ",e.jsx(J,{size:16,className:"icon-lift"})]})})]})]})}),e.jsx("style",{children:`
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
        }
      `})]})};export{Ve as default};
