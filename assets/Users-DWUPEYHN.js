import{j as e,u as _,z as E}from"./index-BOi7fKke.js";import{b as i}from"./charts-DfZyhr68.js";import{L as B}from"./Layout-QyFHYUON.js";import{D as R,a as T,M as w,u as Y}from"./useExport-B4iHc6AJ.js";import{u as I,a as V}from"./useFirestore-CzjLLa5k.js";import{S as q}from"./search-Br_ZoLhK.js";import{E as J}from"./eye-B0sM3O2T.js";import{c as X}from"./icon-AMQit6jK.js";import{a as Z,U as G}from"./user-x-BIhnMrPh.js";import{f}from"./format-DkB8xYvv.js";import"./firebase-CxJuFEAJ.js";import"./excel-VTUIx_NK.js";const H=X("Pen",[["path",{d:"M17 3a2.85 2.83 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5Z",key:"5qss01"}]]),K=({type:o,text:n})=>{const c=(()=>{switch(o){case"active":case"success":return{bg:"#E6F6ED",color:"#009C46"};case"inactive":case"error":case"danger":return{bg:"#FEF2F2",color:"#D90000"};case"warning":return{bg:"#FFFBE6",color:"#FFA600"};default:return{bg:"#E0F2FE",color:"#0080FF"}}})();return e.jsxs("span",{className:"badge",style:{backgroundColor:c.bg,color:c.color},children:[n,e.jsx("style",{children:`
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
      `})]})},pe=()=>{const{user:o}=_(),{data:n,loading:g}=I("users"),{updateDocument:c}=V("users"),{exportToExcel:A}=Y(),[d,D]=i.useState(""),[m,S]=i.useState(""),[p,C]=i.useState(""),[u,F]=i.useState(""),[r,L]=i.useState(null),[t,l]=i.useState(null),[M,x]=i.useState(!1),[U,v]=i.useState(!1),[Q,W]=i.useState(null),j=i.useMemo(()=>[...new Set(n.map(s=>s.department).filter(Boolean))],[n]),b=i.useMemo(()=>[...new Set(n.map(s=>s.position).filter(s=>!!s&&s!=="Admin"))],[n]),y=i.useMemo(()=>n.filter(s=>{if(s.role==="super_admin")return!1;const a=(s.fullName||"").toLowerCase().includes(d.toLowerCase())||(s.email||"").toLowerCase().includes(d.toLowerCase())||(s.department||"").toLowerCase().includes(d.toLowerCase()),h=m?s.department===m:!0,N=p?s.position===p:!0,$=u?u==="active"?s.isActive!==!1:s.isActive===!1:!0;return a&&h&&N&&$}),[n,d,m,p,u]),z=async()=>{const s=y.map(a=>({Name:a.fullName,Email:a.email,Department:a.department,Position:a.position,Experience:a.yearsOfExperience||a.experience,LastLogin:a.lastLogin&&typeof a.lastLogin.toDate=="function"?f(a.lastLogin.toDate(),"dd MMM yyyy, h:mm a"):"-",Status:a.isActive!==!1?"Active":"Deactivated"}));await A(s,`MediPackages_Users_${f(new Date,"yyyy-MM-dd")}`)},O=async s=>{s.preventDefault();try{const a={fullName:t.fullName,department:t.department,position:t.position,yearsOfExperience:t.yearsOfExperience||t.experience};o&&o.role==="super_admin"&&(a.role=t.role),await c(t.id,a),E.success("User updated successfully"),x(!1)}catch{}},k=async s=>{const a=s.isActive===!1,h=a?"Activate":"Deactivate";if(window.confirm(`Are you sure you want to ${h.toLowerCase()} ${s.fullName}?`))try{await c(s.id,{isActive:a}),E.success(`User ${h}d successfully`)}catch{}},P=[{header:"#",width:"50px",render:(s,a)=>a+1},{header:"Name",accessor:"fullName",render:s=>e.jsx("div",{className:"font-medium",children:s.fullName||"N/A"})},{header:"Department",accessor:"department"},{header:"Position",accessor:"position"},{header:"Experience",accessor:"yearsOfExperience",render:s=>s.yearsOfExperience||s.experience?`${s.yearsOfExperience||s.experience} Years`:"-"},{header:"Last Login",accessor:"lastLogin",render:s=>s.lastLogin&&typeof s.lastLogin.toDate=="function"?f(s.lastLogin.toDate(),"dd MMM, h:mm a"):"-"},{header:"Status",accessor:"isActive",render:s=>e.jsx(K,{type:s.isActive!==!1?"success":"error",text:s.isActive!==!1?"Active":"Deactivated"})},{header:"Actions",width:"120px",render:s=>e.jsxs("div",{className:"action-buttons",children:[e.jsx("button",{className:"icon-btn",onClick:()=>{L(s),v(!0)},children:e.jsx(J,{size:16})}),e.jsx("button",{className:"icon-btn",onClick:()=>{l(s),x(!0)},children:e.jsx(H,{size:16})}),e.jsx("button",{className:`icon-btn ${s.isActive!==!1?"text-red":"text-green"}`,onClick:()=>k(s),title:s.isActive!==!1?"Deactivate":"Activate",children:s.isActive!==!1?e.jsx(Z,{size:16}):e.jsx(G,{size:16})})]})}];return e.jsxs(B,{children:[e.jsxs("div",{className:"page-header",children:[e.jsx("h1",{children:"Users Management"}),e.jsxs("button",{className:"btn btn-success",onClick:z,children:[e.jsx(R,{size:16,style:{marginRight:"8px"}})," Export Excel"]})]}),e.jsxs("div",{className:"toolbar",children:[e.jsxs("div",{className:"search-box",children:[e.jsx(q,{size:18,className:"search-icon"}),e.jsx("input",{type:"text",placeholder:"Search by name, email, or department...",value:d,onChange:s=>D(s.target.value)})]}),e.jsxs("div",{className:"filters",children:[e.jsxs("select",{value:m,onChange:s=>S(s.target.value),children:[e.jsx("option",{value:"",children:"All Departments"}),j.map(s=>e.jsx("option",{value:s,children:s},s))]}),e.jsxs("select",{value:p,onChange:s=>C(s.target.value),children:[e.jsx("option",{value:"",children:"All Positions"}),b.map(s=>e.jsx("option",{value:s,children:s},s))]}),e.jsxs("select",{value:u,onChange:s=>F(s.target.value),children:[e.jsx("option",{value:"",children:"All Status"}),e.jsx("option",{value:"active",children:"Active"}),e.jsx("option",{value:"deactivated",children:"Deactivated"})]})]})]}),e.jsxs("div",{className:"card",children:[e.jsx(T,{columns:P,data:y}),g&&e.jsx("div",{style:{padding:"1rem"},children:e.jsx("p",{children:"Loading..."})})]}),e.jsx(w,{isOpen:U,onClose:()=>v(!1),title:"User Details",children:r&&e.jsxs("div",{className:"user-details-grid",children:[e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Full Name"}),e.jsx("p",{children:r.fullName})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Department"}),e.jsx("p",{children:r.department})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Position"}),e.jsx("p",{children:r.position})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Experience"}),e.jsx("p",{children:r.yearsOfExperience||r.experience?`${r.yearsOfExperience||r.experience} Years`:"-"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Role"}),e.jsx("p",{className:"badge-role",children:r.role||"User"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Status"}),e.jsx("p",{children:r.isActive!==!1?"Active":"Deactivated"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Date Joined"}),e.jsx("p",{children:r.createdAt&&typeof r.createdAt.toDate=="function"?f(r.createdAt.toDate(),"PPP"):"-"})]})]})}),e.jsx(w,{isOpen:M,onClose:()=>x(!1),title:"Edit User",children:t&&e.jsxs("form",{onSubmit:O,className:"edit-form-modern",children:[e.jsxs("div",{className:"form-grid",children:[e.jsxs("div",{className:"form-group full-width",children:[e.jsx("label",{children:"Full Name"}),e.jsx("input",{type:"text",value:t.fullName||"",onChange:s=>l({...t,fullName:s.target.value}),className:"form-input-modern"})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Department"}),e.jsxs("select",{value:t.department||"",onChange:s=>l({...t,department:s.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"",children:"Select Department"}),j.map(s=>e.jsx("option",{value:s,children:s},s))]})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Position"}),e.jsxs("select",{value:t.position||"",onChange:s=>l({...t,position:s.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"",children:"Select Position"}),b.map(s=>e.jsx("option",{value:s,children:s},s))]})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Experience (Years)"}),e.jsx("input",{type:"number",value:t.yearsOfExperience||t.experience||"",onChange:s=>l({...t,yearsOfExperience:s.target.value}),className:"form-input-modern"})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Role"}),o&&o.role==="super_admin"?e.jsxs("select",{value:t.role||"user",onChange:s=>l({...t,role:s.target.value}),className:"form-input-modern",children:[e.jsx("option",{value:"user",children:"User"}),e.jsx("option",{value:"admin",children:"Admin"})]}):e.jsxs("div",{className:"form-input-modern readonly",style:{backgroundColor:"#f3f4f6",color:"#6b7280"},children:[t.role==="admin"?"Admin":"User",e.jsx("span",{style:{marginLeft:"8px",fontSize:"0.75rem",color:"#ef4444"},children:"(Only Super Admin can change roles)"})]})]})]}),e.jsxs("div",{className:"modal-actions-modern",children:[e.jsx("button",{type:"button",className:"btn btn-secondary",onClick:()=>x(!1),children:"Cancel"}),e.jsx("button",{type:"submit",className:"btn btn-primary",children:"Save Changes"})]})]})}),e.jsx("style",{children:`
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
      `})]})};export{pe as default};
