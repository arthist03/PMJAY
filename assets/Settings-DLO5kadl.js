import{u as N,j as e,d as x,z as r}from"./index-zHoSW4VN.js";import{b as t}from"./charts-DfZyhr68.js";import{L as k}from"./Layout-BXE3dblk.js";import{u as h,a as w}from"./useFirestore-CoJF0O56.js";import{q as A,n as z,m as M,r as S,u as F,d as D}from"./firebase-Bl7PDDMX.js";import{M as E}from"./mail-Ti5Q_iAS.js";import{c as o}from"./icon-AMQit6jK.js";const g=o("Shield",[["path",{d:"M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10",key:"1irkt0"}]]);const U=o("Trash2",[["path",{d:"M3 6h18",key:"d0wm0j"}],["path",{d:"M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6",key:"4alrt4"}],["path",{d:"M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2",key:"v07s0e"}],["line",{x1:"10",x2:"10",y1:"11",y2:"17",key:"1uufr5"}],["line",{x1:"14",x2:"14",y1:"11",y2:"17",key:"xtxkd"}]]);const q=o("UserPlus",[["path",{d:"M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2",key:"1yyitq"}],["circle",{cx:"9",cy:"7",r:"4",key:"nufk8"}],["line",{x1:"19",x2:"19",y1:"8",y2:"14",key:"1bvyxn"}],["line",{x1:"22",x2:"16",y1:"11",y2:"11",key:"1shjgl"}]]),H=()=>{const{user:s}=N(),{data:i}=h("users"),{updateDocument:f}=w("users"),{data:v}=h("feedback"),y=t.useMemo(()=>i.filter(a=>a.role==="admin"),[i]),[n,l]=t.useState(""),[c,m]=t.useState(!1),b=async a=>{if(a.preventDefault(),!!n){m(!0);try{const d=A(z(x,"users"),M("email","==",n)),p=await S(d);if(p.empty)r.error("User not found with this email.");else{const u=p.docs[0];u.data().role==="admin"?r.error("User is already an admin."):(await F(D(x,"users",u.id),{role:"admin"}),r.success("Admin access granted successfully!"),l(""))}}catch(d){console.error("Error adding admin:",d),r.error("Failed to add admin.")}finally{m(!1)}}},j=async a=>{if(window.confirm("Are you sure you want to remove admin access from this user?"))try{await f(a,{role:"user"}),r.success("Admin access removed.")}catch{r.error("Failed to remove admin.")}};return e.jsxs(e.Fragment,{children:[e.jsxs(k,{children:[e.jsx("h1",{children:"Settings"}),e.jsxs("div",{className:"settings-grid",children:[e.jsxs("div",{className:"card",children:[e.jsx("h2",{children:"Your Profile"}),e.jsxs("div",{className:"profile-info",children:[e.jsx("div",{className:"avatar-placeholder",children:(s?.fullName||s?.email)?.charAt(0).toUpperCase()}),e.jsxs("div",{children:[e.jsx("p",{className:"profile-email",children:s?.fullName||s?.email}),e.jsx("span",{className:"badge-admin",children:s?.role==="super_admin"?"Super Admin":"Admin"})]})]})]}),e.jsxs("div",{className:"card",children:[e.jsx("h2",{children:"App Information"}),e.jsxs("div",{className:"info-list",children:[e.jsxs("div",{className:"info-item",children:[e.jsx("span",{className:"label",children:"App Version"}),e.jsx("span",{className:"value",children:"MediPackages v1.0.0"})]}),e.jsxs("div",{className:"info-item",children:[e.jsx("span",{className:"label",children:"Total Users"}),e.jsx("span",{className:"value",children:i.length})]}),e.jsxs("div",{className:"info-item",children:[e.jsx("span",{className:"label",children:"Total Feedback"}),e.jsx("span",{className:"value",children:v.length})]})]})]})]}),e.jsxs("div",{className:"card",style:{marginTop:"2rem"},children:[e.jsx("h2",{children:"Admin Management"}),e.jsx("p",{className:"subtitle",children:"Manage who has access to this dashboard."}),s?.role==="super_admin"?e.jsxs("div",{className:"admin-management",children:[e.jsxs("div",{className:"add-admin-section",children:[e.jsx("h3",{children:"Add New Admin"}),e.jsxs("form",{onSubmit:b,className:"add-admin-form",children:[e.jsxs("div",{className:"input-wrapper",children:[e.jsx(E,{size:18,className:"input-icon"}),e.jsx("input",{type:"email",placeholder:"Enter user email address",value:n,onChange:a=>l(a.target.value),required:!0})]}),e.jsxs("button",{type:"submit",className:"btn btn-primary",disabled:c,children:[e.jsx(q,{size:18,style:{marginRight:8}}),c?"Adding...":"Grant Access"]})]})]}),e.jsxs("div",{className:"current-admins-section",children:[e.jsx("h3",{children:"Current Admins"}),e.jsx("div",{className:"admin-list",children:y.map(a=>e.jsxs("div",{className:"admin-item",children:[e.jsxs("div",{className:"admin-item-info",children:[e.jsx(g,{size:18,color:"#0080FF"}),e.jsxs("div",{style:{display:"flex",flexDirection:"column"},children:[e.jsx("span",{style:{fontWeight:500},children:a.fullName||"No Name Provided"}),e.jsx("span",{style:{fontSize:"0.8rem",color:"var(--text-secondary)"},children:a.email})]}),s?.uid===a.id&&e.jsx("span",{className:"badge-you",children:"(You)"})]}),s?.uid!==a.id&&e.jsx("button",{className:"btn-icon-danger",onClick:()=>j(a.id),title:"Remove Admin Access",children:e.jsx(U,{size:18})})]},a.id))})]})]}):e.jsxs("div",{className:"restricted-access-message",style:{marginTop:"1.5rem",padding:"1rem",backgroundColor:"var(--bg-surface-hover)",borderRadius:"8px",color:"var(--text-secondary)",display:"flex",alignItems:"center",gap:"0.5rem"},children:[e.jsx(g,{size:20}),e.jsx("span",{children:"Only Super Admins can add or remove other admins."})]})]})]}),e.jsx("style",{children:`
                .settings-grid {
                    display: grid;
                    grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
                    gap: var(--spacing-lg);
                    margin-top: var(--spacing-lg);
                }

                .profile-info {
                    display: flex;
                    align-items: center;
                    gap: var(--spacing-md);
                    margin-top: var(--spacing-md);
                }

                .avatar-placeholder {
                    width: 64px;
                    height: 64px;
                    background-color: #E0F2FE;
                    color: var(--primary-blue);
                    border-radius: 50%;
                    display: flex;
                    align-items: center;
                    justify-content: center;
                    font-size: 1.5rem;
                    font-weight: 700;
                }

                .profile-email {
                    font-weight: 600;
                    margin-bottom: 4px;
                    font-size: 1.1rem;
                }

                .badge-admin {
                    background-color: var(--primary-blue);
                    color: white;
                    padding: 2px 8px;
                    border-radius: 4px;
                    font-size: 0.75rem;
                    font-weight: 600;
                    text-transform: uppercase;
                }

                .info-list {
                    margin-top: var(--spacing-md);
                    display: flex;
                    flex-direction: column;
                    gap: var(--spacing-sm);
                }

                .info-item {
                    display: flex;
                    justify-content: space-between;
                    padding-bottom: var(--spacing-sm);
                    border-bottom: 1px solid var(--border-color);
                }

                .info-item:last-child {
                    border-bottom: none;
                }

                .info-item .label {
                    color: var(--text-secondary);
                }

                .info-item .value {
                    font-weight: 600;
                }

                .admin-management {
                    display: grid;
                    grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
                    gap: var(--spacing-xl);
                    margin-top: var(--spacing-lg);
                }

                .add-admin-form {
                    display: flex;
                    gap: var(--spacing-sm);
                    margin-top: var(--spacing-md);
                }

                .input-wrapper {
                    position: relative;
                    flex: 1;
                }

                .input-wrapper input {
                    width: 100%;
                    padding: 0.6rem 0.6rem 0.6rem 2.2rem;
                    border: 1px solid var(--border-color);
                    border-radius: var(--radius-md);
                    background: var(--bg-surface-hover);
                    color: var(--text-main);
                }

                .input-icon {
                    position: absolute;
                    left: 10px;
                    top: 50%;
                    transform: translateY(-50%);
                    color: var(--text-secondary);
                }

                .admin-list {
                    margin-top: var(--spacing-md);
                    border: 1px solid var(--border-color);
                    border-radius: var(--radius-md);
                    overflow: hidden;
                }

                .admin-item {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    padding: var(--spacing-md);
                    border-bottom: 1px solid var(--border-color);
                    background: var(--bg-surface-hover);
                }

                .admin-item:last-child {
                    border-bottom: none;
                }

                .admin-item-info {
                    display: flex;
                    align-items: center;
                    gap: var(--spacing-sm);
                }

                .badge-you {
                    background-color: var(--sidebar-hover);
                    color: var(--text-secondary);
                    padding: 2px 6px;
                    border-radius: 4px;
                    font-size: 0.75rem;
                }

                .btn-icon-danger {
                    background: none;
                    border: none;
                    color: var(--red);
                    padding: 4px;
                    border-radius: 4px;
                    cursor: pointer;
                    display: flex;
                    align-items: center;
                    justify-content: center;
                    transition: all 0.2s;
                }

                .btn-icon-danger:hover {
                    background-color: rgba(239, 68, 68, 0.1);
                }
            `})]})};export{H as default};
