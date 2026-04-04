import{j as e,u as he,z as m}from"./index-64friYcj.js";import{b as n}from"./charts-DfZyhr68.js";import{L as ge}from"./Layout-ByaDDseU.js";import{D as xe,a as fe,M as L,u as ve}from"./useExport-CfZ3hv9D.js";import{u as be,a as ye}from"./useFirestore-DKW-C8fM.js";import{c as ee}from"./icon-AMQit6jK.js";import{S as q}from"./search-Br_ZoLhK.js";import{E as je}from"./eye-B0sM3O2T.js";import{a as Se,U as we}from"./user-x-BIhnMrPh.js";import{f as E}from"./format-DkB8xYvv.js";import"./firebase-CxJuFEAJ.js";import"./excel-VTUIx_NK.js";const Ne=ee("Pen",[["path",{d:"M17 3a2.85 2.83 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5Z",key:"5qss01"}]]);const $=ee("Send",[["path",{d:"m22 2-7 20-4-9-9-4Z",key:"1q3vgg"}],["path",{d:"M22 2 11 13",key:"nzbqef"}]]),Ae=({type:o,text:a})=>{const c=(()=>{switch(o){case"active":case"success":return{bg:"#E6F6ED",color:"#009C46"};case"inactive":case"error":case"danger":return{bg:"#FEF2F2",color:"#D90000"};case"warning":return{bg:"#FFFBE6",color:"#FFA600"};default:return{bg:"#E0F2FE",color:"#0080FF"}}})();return e.jsxs("span",{className:"badge",style:{backgroundColor:c.bg,color:c.color},children:[a,e.jsx("style",{children:`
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
      `})]})};function I(o){let a=btoa(o);return a=a.replace(/\+/g,"-").replace(/\//g,"_").replace(/=+$/,""),a}function Z(o){const a=new ArrayBuffer(o.length),x=new Uint8Array(a);for(let c=0,j=o.length;c<j;c++)x[c]=o.charCodeAt(c);return a}async function Ce(o){let a;try{a=JSON.parse(o)}catch{throw new Error("Invalid Service Account JSON format in VITE_FIREBASE_SERVICE_ACCOUNT variable.")}const x={alg:"RS256",typ:"JWT"},c=Math.floor(Date.now()/1e3),j={iss:a.client_email,sub:a.client_email,aud:"https://oauth2.googleapis.com/token",exp:c+3600,iat:c,scope:"https://www.googleapis.com/auth/firebase.messaging"},u=I(JSON.stringify(x)),k=I(JSON.stringify(j)),h=`${u}.${k}`,F=a.private_key.replace(/-----BEGIN PRIVATE KEY-----/g,"").replace(/-----END PRIVATE KEY-----/g,"").replace(/\s+/g,""),f=atob(F),D=Z(f),v=await window.crypto.subtle.importKey("pkcs8",D,{name:"RSASSA-PKCS1-v1_5",hash:"SHA-256"},!1,["sign"]),B=await window.crypto.subtle.sign("RSASSA-PKCS1-v1_5",v,Z(h)),i=I(String.fromCharCode.apply(null,new Uint8Array(B))),P=`${h}.${i}`,r=await fetch("https://oauth2.googleapis.com/token",{method:"POST",headers:{"Content-Type":"application/x-www-form-urlencoded"},body:new URLSearchParams({grant_type:"urn:ietf:params:oauth:grant-type:jwt-bearer",assertion:P})});if(!r.ok)throw new Error("Failed to negotiate FCM OAuth token: "+await r.text());return{token:(await r.json()).access_token,projectId:a.project_id}}const Qe=()=>{const{user:o}=he(),{data:a,loading:x}=be("users"),{updateDocument:c}=ye("users"),{exportToExcel:j}=ve(),[u,k]=n.useState(""),[h,F]=n.useState(""),[f,D]=n.useState(""),[v,B]=n.useState(""),[i,P]=n.useState(null),[r,g]=n.useState(null),[U,N]=n.useState(!1),[te,R]=n.useState(!1),[se,A]=n.useState(!1),[l,z]=n.useState("all"),[S,_]=n.useState([]),[C,K]=n.useState(""),[Ee,ae]=n.useState(null),[Q,T]=n.useState(""),[V,M]=n.useState(""),[O,G]=n.useState(!1),[ke,Fe]=n.useState(null),X=n.useMemo(()=>[...new Set(a.map(t=>t.department).filter(Boolean))],[a]),H=n.useMemo(()=>[...new Set(a.map(t=>t.position).filter(t=>!!t&&t!=="Admin"))],[a]),J=n.useMemo(()=>a.filter(t=>{if(t.role==="super_admin")return!1;const s=(t.fullName||"").toLowerCase().includes(u.toLowerCase())||(t.email||"").toLowerCase().includes(u.toLowerCase())||(t.department||"").toLowerCase().includes(u.toLowerCase()),p=h?t.department===h:!0,b=f?t.position===f:!0,d=v?v==="active"?t.isActive!==!1:t.isActive===!1:!0;return s&&p&&b&&d}),[a,u,h,f,v]),w=n.useMemo(()=>a.filter(t=>t.isActive!==!1&&t.role!=="super_admin"),[a]),Y=n.useMemo(()=>{if(!C.trim())return w;const t=C.toLowerCase();return w.filter(s=>(s.fullName||"").toLowerCase().includes(t)||(s.email||"").toLowerCase().includes(t))},[w,C]),re=t=>{_(s=>s.includes(t)?s.filter(p=>p!==t):[...s,t])},ne=async()=>{const t=J.map(s=>({Name:s.fullName,Email:s.email,Department:s.department,Position:s.position,Experience:s.yearsOfExperience||s.experience,LastLogin:s.lastLogin&&typeof s.lastLogin.toDate=="function"?E(s.lastLogin.toDate(),"dd MMM yyyy, h:mm a"):"-",Status:s.isActive!==!1?"Active":"Deactivated"}));await j(t,`MediPackages_Users_${E(new Date,"yyyy-MM-dd")}`)},oe=async t=>{t.preventDefault();try{const s={fullName:r.fullName,department:r.department,position:r.position,yearsOfExperience:r.yearsOfExperience||r.experience};o&&o.role==="super_admin"&&(s.role=r.role),await c(r.id,s),m.success("User updated successfully"),N(!1)}catch{}},ie=async t=>{const s=t.isActive===!1,p=s?"Activate":"Deactivate";if(window.confirm(`Are you sure you want to ${p.toLowerCase()} ${t.fullName}?`))try{await c(t.id,{isActive:s}),m.success(`User ${p}d successfully`)}catch{}},le=async t=>{t.preventDefault();let s=[];if(l==="selected"){if(s=a.filter(d=>S.includes(d.id)&&d.fcmToken),s.length===0){m.error("Please explicitly select at least one user to broadcast to.");return}}else if(s=a.filter(d=>d.fcmToken&&d.isActive!==!1),s.length===0){m.error("No active users have a registered Push Token.");return}const p='{"type":"service_account","project_id":"findnclaim","private_key_id":"65a805e88ca47a75948b1afab8c3b5643d369414","private_key":"-----BEGIN PRIVATE KEY-----\\nMIIEvwIBADANBgkqhkiG9w0BAQEFAASCBKkwggSlAgEAAoIBAQCf/Vnb5pjsycW3\\nA57Htii/conSSAEQMO4v9WIT15d1ABnkZxHRdow+6d4if4CUSYQ3KCr11ACNX06V\\nXWRNNpned0RhBbSUPxKaWDnX4Q17t5iawzpQ2TmBFCM8wIsQtbD2zve9AIoIPHq+\\nacOtfi4N0YvWz+gly2bON/lWmb0T2d59uR7MLwyB2Vj+LvVBBF2kXpMmBQ+IO86O\\npTlayk2Yeg6CPdHE8j35tUqPHO6Oj6CoxiYtsI0P0cemaHG0mC+nN7X8nXcwcM0S\\nLJmeLDmgF6ONbMjCE1O4WZbAZLxRj7z4BiBmsnn/Eguf2TyG+yr67v+SBVKojc5i\\np97EYnWHAgMBAAECggEABrac1Ktic10sHLfcK8krAI2P1vEKimFjPUPwr6B2TISK\\nkZj5mG5/CAzMM2piPNaw45ed5d7VfxkmtQHMOak236zlg6S3pRjYcP2Ov85DwJM9\\nphDXG5lh3la3+86ghzz4hgK9RoMFR78x71eEzHzk9dN7KLJkrWFRmQmkPswIsRJ8\\nT9uzC+d08C3Ry55Q0JfVyxnq1P5zJG+/Baoi1ix/LOUKFjOioK3Huz0sDoy0gpGF\\numg7PLcdvo+zclIgNCxQVjp0Gjw1LuJ1SSjykF/dvpuCSAitD8T10vhLDTTvCKC1\\nzNP10iYfAcot3MRDIWOBoZYXzFIpXT9wkhO2Xlq7gQKBgQDVBD8+9JlQN5JF4j+l\\nQmHFOvx09XTBMvhgMGrL9ajAcmHq96QpyNz8taQB0rm4NiHqPwedpZe7RqXOs67T\\naRKV16XPAGh2/2V7VwNep7zuzxQOcgu/5T9omyTYpSE2Xuhf1mpfenyRYt4tN5NE\\nfbob8WYZGeMkSL6pFGGV4fg05wKBgQDARecUMjVmri/N5tzXE/xMjGmSSEaQt6u+\\nS4CSOu4KIioba4ii7bWE8PJB34FGbLgoXObIHiBo/tgA87IfSorz31JiLGY09yzQ\\n7cfiB+VSCJDPy/n5Xjjd5tR8DvolLJSFBGZx+LCuV/McIbLlE/5PimX0lJ+CxQRp\\nHvVBDv8GYQKBgQCwuTRLY5wqG+CDj9+jmD4K5hP6aIUzn7jF/IUtryIQfxTTXh5Y\\n+Ca2lW96f7vKo0Zh02bbGD2YhlUa9qFNDXf4zo7l/H2uc9ZajGbkSZ8KNMx764vp\\n6SRBAa2A+wZh2D1K/VUE31anO3H964SHJxOXCR/eJUb3nE5pcdpAAdfs8wKBgQC4\\nqapg9EPjhUH2cFcD3nb/kg/G5dGYJj81edBXIXADnYJxaVsGmGUw9DTH3YCMgdhx\\nM6CW7JBWJwSQDX2yneZMiNzX2yqijg6l7ul9hfXSTtW+LXq87KiTPqIvMDdBQsq1\\n4l798UrHd0LPbvIhH42tGRAI0kFM2Cn/SDNms59toQKBgQDAwxe+G+cGed/44BID\\nWDS9RQhObeOyhpNUUYtuas6rJcExkDSdqKgW0VeOkwSrcp0hVRHo1CaQB8PZS2/W\\nnLwUJAXm5YWN+wZ8wJVMXHCgKEa9aBDyh23210KyiDG81lDeDzgM2VMTl8ugk0fx\\ndvfHXmq7TAGbrlLOeFqR8U8XaQ==\\n-----END PRIVATE KEY-----\\n","client_email":"firebase-adminsdk-fbsvc@findnclaim.iam.gserviceaccount.com","client_id":"117290904273436044459","auth_uri":"https://accounts.google.com/o/oauth2/auth","token_uri":"https://oauth2.googleapis.com/token","auth_provider_x509_cert_url":"https://www.googleapis.com/oauth2/v1/certs","client_x509_cert_url":"https://www.googleapis.com/robot/v1/metadata/x509/firebase-adminsdk-fbsvc%40findnclaim.iam.gserviceaccount.com","universe_domain":"googleapis.com"}';G(!0);const b=m.loading(`Authenticating & Sending to ${s.length} user(s)...`);try{const{token:d,projectId:de}=await Ce(p),pe=s.map(y=>{const me=Q.replace(/{{name}}/g,y.fullName?.split(" ")[0]||"User"),ue=V.replace(/{{name}}/g,y.fullName?.split(" ")[0]||"User");return fetch(`https://fcm.googleapis.com/v1/projects/${de}/messages:send`,{method:"POST",headers:{"Content-Type":"application/json",Authorization:`Bearer ${d}`},body:JSON.stringify({message:{token:y.fcmToken,notification:{title:me,body:ue},android:{notification:{icon:"not_icon",color:"#0052D4"}},apns:{payload:{aps:{sound:"default"}}},data:{click_action:"FLUTTER_NOTIFICATION_CLICK"}}})})}),W=(await Promise.allSettled(pe)).filter(y=>y.status==="fulfilled"&&y.value.ok).length;W===0?m.error("All push notifications failed. Check Server Key.",{id:b}):(m.success(`Push Complete: ${W}/${s.length} sent!`,{id:b}),A(!1),T(""),M(""))}catch(d){console.error(d),m.error("Critical error while sending: "+d.message,{id:b})}finally{G(!1)}},ce=[{header:"#",width:"50px",render:(t,s)=>s+1},{header:"Name",accessor:"fullName",render:t=>e.jsx("div",{className:"font-medium",children:t.fullName||"N/A"})},{header:"Department",accessor:"department"},{header:"Position",accessor:"position"},{header:"Experience",accessor:"yearsOfExperience",render:t=>t.yearsOfExperience||t.experience?`${t.yearsOfExperience||t.experience} Years`:"-"},{header:"Last Login",accessor:"lastLogin",render:t=>t.lastLogin&&typeof t.lastLogin.toDate=="function"?E(t.lastLogin.toDate(),"dd MMM, h:mm a"):"-"},{header:"Status",accessor:"isActive",render:t=>e.jsx(Ae,{type:t.isActive!==!1?"success":"error",text:t.isActive!==!1?"Active":"Deactivated"})},{header:"Actions",width:"150px",render:t=>e.jsxs("div",{className:"action-buttons",children:[e.jsx("button",{className:"icon-btn",onClick:()=>{P(t),R(!0)},children:e.jsx(je,{size:16})}),e.jsx("button",{className:"icon-btn",onClick:()=>{g(t),N(!0)},children:e.jsx(Ne,{size:16})}),e.jsx("button",{className:`icon-btn ${t.isActive!==!1?"text-red":"text-green"}`,onClick:()=>ie(t),title:t.isActive!==!1?"Deactivate":"Activate",children:t.isActive!==!1?e.jsx(Se,{size:16}):e.jsx(we,{size:16})})]})}];return e.jsxs(ge,{children:[e.jsxs("div",{className:"page-header",children:[e.jsx("h1",{children:"Users Management"}),e.jsxs("div",{style:{display:"flex",gap:"12px"},children:[o&&o.role==="super_admin"&&e.jsxs("button",{className:"btn",style:{background:"linear-gradient(135deg, #6366F1, #4F46E5)",color:"white"},onClick:()=>{z("all"),_([]),K(""),ae(null),T(""),M(""),A(!0)},children:[e.jsx($,{size:16,style:{marginRight:"8px"}})," Broadcast Push"]}),e.jsxs("button",{className:"btn btn-success",onClick:ne,children:[e.jsx(xe,{size:16,style:{marginRight:"8px"}})," Export Excel"]})]})]}),e.jsxs("div",{className:"toolbar",children:[e.jsxs("div",{className:"search-box",children:[e.jsx(q,{size:18,className:"search-icon"}),e.jsx("input",{type:"text",placeholder:"Search by name, email, or department...",value:u,onChange:t=>k(t.target.value)})]}),e.jsxs("div",{className:"filters",children:[e.jsxs("select",{value:h,onChange:t=>F(t.target.value),children:[e.jsx("option",{value:"",children:"All Departments"}),X.map(t=>e.jsx("option",{value:t,children:t},t))]}),e.jsxs("select",{value:f,onChange:t=>D(t.target.value),children:[e.jsx("option",{value:"",children:"All Positions"}),H.map(t=>e.jsx("option",{value:t,children:t},t))]}),e.jsxs("select",{value:v,onChange:t=>B(t.target.value),children:[e.jsx("option",{value:"",children:"All Status"}),e.jsx("option",{value:"active",children:"Active"}),e.jsx("option",{value:"deactivated",children:"Deactivated"})]})]})]}),e.jsxs("div",{className:"card",children:[e.jsx(fe,{columns:ce,data:J}),x&&e.jsx("div",{style:{padding:"1rem"},children:e.jsx("p",{children:"Loading..."})})]}),e.jsx(L,{isOpen:te,onClose:()=>R(!1),title:"User Details",children:i&&e.jsxs("div",{className:"user-details-grid",children:[e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Full Name"}),e.jsx("p",{children:i.fullName})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Department"}),e.jsx("p",{children:i.department})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Position"}),e.jsx("p",{children:i.position})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Experience"}),e.jsx("p",{children:i.yearsOfExperience||i.experience?`${i.yearsOfExperience||i.experience} Years`:"-"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Role"}),e.jsx("p",{className:"badge-role",children:i.role||"User"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Status"}),e.jsx("p",{children:i.isActive!==!1?"Active":"Deactivated"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Date Joined"}),e.jsx("p",{children:i.createdAt&&typeof i.createdAt.toDate=="function"?E(i.createdAt.toDate(),"PPP"):"-"})]})]})}),e.jsx(L,{isOpen:U,onClose:()=>N(!1),title:"Edit User",children:r&&e.jsxs("form",{onSubmit:oe,className:"edit-form-modern",children:[e.jsxs("div",{className:"form-grid",children:[e.jsxs("div",{className:"form-group full-width",children:[e.jsx("label",{children:"Full Name"}),e.jsx("input",{type:"text",value:r.fullName||"",onChange:t=>g({...r,fullName:t.target.value}),className:"form-input-modern"})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Department"}),e.jsxs("select",{value:r.department||"",onChange:t=>g({...r,department:t.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"",children:"Select Department"}),X.map(t=>e.jsx("option",{value:t,children:t},t))]})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Position"}),e.jsxs("select",{value:r.position||"",onChange:t=>g({...r,position:t.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"",children:"Select Position"}),H.map(t=>e.jsx("option",{value:t,children:t},t))]})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Experience (Years)"}),e.jsx("input",{type:"number",value:r.yearsOfExperience||r.experience||"",onChange:t=>g({...r,yearsOfExperience:t.target.value}),className:"form-input-modern"})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Role"}),o&&o.role==="super_admin"?e.jsxs("select",{value:r.role||"user",onChange:t=>g({...r,role:t.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"user",children:"User"}),e.jsx("option",{value:"admin",children:"Admin"})]}):e.jsxs("div",{className:"form-input-modern readonly",style:{backgroundColor:"#f3f4f6",color:"#6b7280"},children:[r.role==="admin"?"Admin":"User",e.jsx("span",{style:{marginLeft:"8px",fontSize:"0.75rem",color:"#ef4444"},children:"(Only Super Admin can change roles)"})]})]})]}),e.jsxs("div",{className:"modal-actions-modern",children:[e.jsx("button",{type:"button",className:"btn btn-secondary",onClick:()=>N(!1),children:"Cancel"}),e.jsx("button",{type:"submit",className:"btn btn-primary",children:"Save Changes"})]})]})}),o&&o.role==="super_admin"&&e.jsx(L,{isOpen:se,onClose:()=>A(!1),title:"Broadcast Push",children:e.jsxs("form",{onSubmit:le,className:"edit-form-modern",children:[(l==="all"||l==="selected")&&e.jsxs("div",{className:"targeting-section",children:[e.jsx("label",{style:{fontSize:"0.875rem",fontWeight:600,marginBottom:"0.5rem",display:"block"},children:"Target Audience"}),e.jsxs("div",{className:"target-options",style:{display:"flex",gap:"1rem",marginBottom:"1rem"},children:[e.jsxs("label",{className:`target-option ${l==="all"?"active":""}`,style:{flex:1,padding:"0.75rem",border:"1px solid var(--border-color)",borderRadius:"8px",cursor:"pointer",background:l==="all"?"#EFF6FF":"white",borderColor:l==="all"?"#3B82F6":"var(--border-color)"},children:[e.jsx("input",{type:"radio",value:"all",checked:l==="all",onChange:()=>z("all"),hidden:!0}),e.jsx("div",{style:{fontWeight:600},children:"📢 All Active Users"}),e.jsxs("div",{style:{fontSize:"0.75rem",color:"var(--text-secondary)"},children:["Send to ",w.length," users"]})]}),e.jsxs("label",{className:`target-option ${l==="selected"?"active":""}`,style:{flex:1,padding:"0.75rem",border:"1px solid var(--border-color)",borderRadius:"8px",cursor:"pointer",background:l==="selected"?"#EFF6FF":"white",borderColor:l==="selected"?"#3B82F6":"var(--border-color)"},children:[e.jsx("input",{type:"radio",value:"selected",checked:l==="selected",onChange:()=>z("selected"),hidden:!0}),e.jsx("div",{style:{fontWeight:600},children:"🎯 Selected Users"}),e.jsx("div",{style:{fontSize:"0.75rem",color:"var(--text-secondary)"},children:"Choose specific users"})]})]}),l==="selected"&&e.jsxs("div",{className:"user-selector",style:{border:"1px solid var(--border-color)",borderRadius:"8px",overflow:"hidden",marginBottom:"1rem"},children:[e.jsxs("div",{style:{padding:"8px",background:"#F8FAFC",borderBottom:"1px solid var(--border-color)",display:"flex",gap:"8px",alignItems:"center"},children:[e.jsx(q,{size:14,color:"#64748B"}),e.jsx("input",{type:"text",placeholder:"Search to select...",value:C,onChange:t=>K(t.target.value),style:{border:"none",background:"transparent",flex:1,fontSize:"0.85rem",outline:"none"}}),e.jsxs("span",{style:{fontSize:"0.75rem",fontWeight:600,color:"#3B82F6"},children:[S.length," Selected"]})]}),e.jsxs("div",{style:{maxHeight:"180px",overflowY:"auto",background:"white"},children:[Y.map(t=>e.jsxs("label",{style:{display:"flex",alignItems:"center",gap:"8px",padding:"8px 12px",borderBottom:"1px solid #f1f5f9",cursor:"pointer",background:S.includes(t.id)?"#F8FAFC":"white",opacity:t.fcmToken?1:.6},children:[e.jsx("input",{type:"checkbox",checked:S.includes(t.id),onChange:()=>re(t.id)}),e.jsxs("div",{style:{display:"flex",flexDirection:"column",flex:1},children:[e.jsxs("span",{style:{fontSize:"0.85rem",fontWeight:600},children:[t.fullName," ",t.department?`(${t.department})`:""]}),e.jsx("span",{style:{fontSize:"0.75rem",color:"#64748B"},children:t.email})]}),!t.fcmToken&&e.jsx("span",{style:{fontSize:"0.7rem",color:"#EF4444",fontWeight:600,background:"#FEF2F2",padding:"2px 6px",borderRadius:"4px"},children:"No Device"})]},t.id)),Y.length===0&&e.jsx("div",{style:{padding:"12px",fontSize:"0.85rem",color:"#64748B",textAlign:"center"},children:"No users match search."})]})]}),e.jsx("div",{className:"detail-item",style:{marginBottom:"1rem",background:"#F8FAFC",padding:"12px",borderRadius:"8px",border:"1px solid #E2E8F0"},children:e.jsxs("p",{style:{fontSize:"0.8rem",color:"#475569",margin:0},children:["Use ",e.jsx("code",{style:{background:"#DBEAFE",padding:"2px 6px",borderRadius:"4px",color:"#1E3A8A"},children:"{{name}}"})," in the title or body to insert each user's personalized first name."]})})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Message Title"}),e.jsx("input",{type:"text",value:Q,onChange:t=>T(t.target.value),placeholder:"e.g. Special Offer for {{name}}!",className:"form-input-modern",required:!0,maxLength:50})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Message Body"}),e.jsx("textarea",{value:V,onChange:t=>M(t.target.value),placeholder:"Hi {{name}}, check out our newest updates...",className:"form-input-modern",rows:4,required:!0,maxLength:250})]}),e.jsxs("div",{className:"modal-actions-modern",children:[e.jsx("button",{type:"button",className:"btn btn-secondary",onClick:()=>A(!1),disabled:O,children:"Cancel"}),e.jsxs("button",{type:"submit",className:"btn btn-primary",disabled:O||l==="all"&&w.length===0||l==="selected"&&S.length===0,children:[O?"Processing...":"Broadcast Now"," ",e.jsx($,{size:16,style:{marginLeft:6}})]})]})]})}),e.jsx("style",{children:`
        .page-header {
           display: flex;
           justify-content: space-between;
           align-items: center;
           margin-bottom: var(--spacing-lg);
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
      `})]})};export{Qe as default};
