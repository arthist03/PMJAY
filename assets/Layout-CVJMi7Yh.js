import{u as h,C as b,j as a,N as m,r as g}from"./index-yoFUiKUp.js";import{c as e,a as l}from"./icon-CQYz03W6.js";const x=e("Activity",[["path",{d:"M22 12h-4l-3 9L9 3l-3 9H2",key:"d5dnw9"}]]);const y=e("Bot",[["path",{d:"M12 8V4H8",key:"hb8ula"}],["rect",{width:"16",height:"12",x:"4",y:"8",rx:"2",key:"enze0r"}],["path",{d:"M2 14h2",key:"vft8re"}],["path",{d:"M20 14h2",key:"4cs60a"}],["path",{d:"M15 13v2",key:"1xurst"}],["path",{d:"M9 13v2",key:"rq6x2g"}]]);const v=e("Crown",[["path",{d:"m2 4 3 12h14l3-12-6 7-4-7-4 7-6-7zm3 16h14",key:"zkxr6b"}]]);const u=e("LayoutDashboard",[["rect",{width:"7",height:"9",x:"3",y:"3",rx:"1",key:"10lvy0"}],["rect",{width:"7",height:"5",x:"14",y:"3",rx:"1",key:"16une8"}],["rect",{width:"7",height:"9",x:"14",y:"12",rx:"1",key:"1hutg5"}],["rect",{width:"7",height:"5",x:"3",y:"16",rx:"1",key:"ldoo1y"}]]);const k=e("LogOut",[["path",{d:"M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4",key:"1uf3rs"}],["polyline",{points:"16 17 21 12 16 7",key:"1gabdz"}],["line",{x1:"21",x2:"9",y1:"12",y2:"12",key:"1uyos4"}]]);const f=e("Menu",[["line",{x1:"4",x2:"20",y1:"12",y2:"12",key:"1e0a9i"}],["line",{x1:"4",x2:"20",y1:"6",y2:"6",key:"1owob3"}],["line",{x1:"4",x2:"20",y1:"18",y2:"18",key:"yk5zj1"}]]);const w=e("MessageSquare",[["path",{d:"M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z",key:"1lielz"}]]);const j=e("Newspaper",[["path",{d:"M4 22h16a2 2 0 0 0 2-2V4a2 2 0 0 0-2-2H8a2 2 0 0 0-2 2v16a2 2 0 0 1-2 2Zm0 0a2 2 0 0 1-2-2v-9c0-1.1.9-2 2-2h2",key:"7pis2x"}],["path",{d:"M18 14h-8",key:"sponae"}],["path",{d:"M15 18h-5",key:"95g1m2"}],["path",{d:"M10 6h8v4h-8V6Z",key:"smlsk5"}]]);const N=e("Settings",[["path",{d:"M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z",key:"1qme2f"}],["circle",{cx:"12",cy:"12",r:"3",key:"1v7zrd"}]]);const M=e("Smartphone",[["rect",{width:"14",height:"20",x:"5",y:"2",rx:"2",ry:"2",key:"1yt0o3"}],["path",{d:"M12 18h.01",key:"mhygvu"}]]);const z=e("Users",[["path",{d:"M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2",key:"1yyitq"}],["circle",{cx:"9",cy:"7",r:"4",key:"nufk8"}],["path",{d:"M22 21v-2a4 4 0 0 0-3-3.87",key:"kshegd"}],["path",{d:"M16 3.13a4 4 0 0 1 0 7.75",key:"1da9ce"}]]);const S=e("X",[["path",{d:"M18 6 6 18",key:"1bl5f8"}],["path",{d:"m6 6 12 12",key:"d8bk6v"}]]),L=({isOpen:o,onClose:i})=>{const{logout:r,user:s}=h(),n=b(),d=[{path:"/dashboard",label:"Dashboard",icon:u},{path:"/users",label:"Users",icon:z},{path:"/ai-usage",label:"AI Usage",icon:y},{path:"/activity",label:"Activity",icon:x},{path:"/feedback",label:"Feedback",icon:w},...s?.role==="super_admin"?[{path:"/app-updates",label:"App Updates",icon:M}]:[],...s?.role==="super_admin"?[{path:"/subscriptions",label:"Subscriptions",icon:v}]:[],{path:"/newsletters",label:"Newsletters",icon:j},{path:"/settings",label:"Settings",icon:N}];return a.jsxs("aside",{className:`sidebar ${o?"open":""}`,children:[a.jsx("div",{className:"sidebar-header",children:a.jsxs("div",{className:"logo-container",style:{display:"flex",justifyContent:"space-between",width:"100%"},children:[a.jsxs("div",{style:{display:"flex",alignItems:"center",gap:"var(--spacing-sm)"},children:[a.jsx("img",{src:l,alt:"App Logo",style:{width:32,height:32,objectFit:"contain",borderRadius:8}}),a.jsxs("div",{style:{flex:1},children:[a.jsx("h1",{className:"brand-name",children:"MediPackages"}),a.jsx("p",{className:"brand-subtitle",children:"Admin Panel"})]})]}),a.jsx("button",{className:"mobile-close-btn",onClick:i,children:a.jsx(S,{size:24,color:"white"})})]})}),a.jsx("nav",{className:"sidebar-nav",children:d.map(t=>{const c=t.icon,p=n.pathname===t.path;return a.jsxs(m,{to:t.path,className:`nav-item ${p?"active":""}`,children:[a.jsx(c,{size:20}),a.jsx("span",{children:t.label})]},t.path)})}),a.jsxs("div",{className:"sidebar-footer",children:[a.jsx("div",{className:"admin-info",children:a.jsx("p",{className:"admin-email",title:s?.email,children:s?.email})}),a.jsxs("button",{onClick:r,className:"logout-btn",children:[a.jsx(k,{size:18}),a.jsx("span",{children:"Log Out"})]})]}),a.jsx("style",{children:`
        .sidebar {
          width: var(--sidebar-width);
          background-color: var(--sidebar-bg);
          height: 100vh;
          position: fixed;
          left: 0;
          top: 0;
          display: flex;
          flex-direction: column;
          color: white;
          z-index: 1000;
        }

        .sidebar-header {
          padding: var(--spacing-xl);
          border-bottom: 1px solid rgba(255, 255, 255, 0.1);
        }

        .logo-container {
          display: flex;
          align-items: center;
          gap: var(--spacing-sm);
        }

        .brand-name {
          font-size: 1.25rem;
          margin: 0;
          line-height: 1.2;
          color: white;
          white-space: nowrap;
        }

        .brand-subtitle {
          font-size: 0.875rem;
          color: rgba(255, 255, 255, 0.6);
          margin: 0;
        }

        .sidebar-nav {
          flex: 1;
          padding: var(--spacing-md);
          display: flex;
          flex-direction: column;
          gap: 4px;
          overflow-y: auto;
        }

        .nav-item {
          display: flex;
          align-items: center;
          gap: var(--spacing-sm);
          padding: 0.75rem var(--spacing-md);
          border-radius: var(--radius-md);
          color: rgba(255, 255, 255, 0.6);
          transition: all 0.2s;
          text-decoration: none;
        }

        .nav-item:hover {
          color: white;
          background-color: rgba(255, 255, 255, 0.05);
        }

        .nav-item.active {
          background-color: var(--primary-blue);
          color: white;
        }

        .sidebar-footer {
          padding: var(--spacing-md);
          border-top: 1px solid rgba(255, 255, 255, 0.1);
          background-color: rgba(0, 0, 0, 0.2);
        }

        .admin-email {
          font-size: 0.875rem;
          color: rgba(255, 255, 255, 0.8);
          margin-bottom: var(--spacing-md);
          white-space: nowrap;
          overflow: hidden;
          text-overflow: ellipsis;
        }

        .logout-btn {
          width: 100%;
          display: flex;
          align-items: center;
          gap: var(--spacing-sm);
          background: transparent;
          border: 1px solid rgba(255, 255, 255, 0.2);
          color: white;
          padding: var(--spacing-sm) var(--spacing-md);
          border-radius: var(--radius-md);
          transition: all 0.2s;
        }

        .logout-btn:hover {
          background-color: rgba(255, 255, 255, 0.1);
          border-color: white;
        }

        .mobile-close-btn {
          display: none;
          background: transparent;
          border: none;
          cursor: pointer;
          padding: 4px;
        }

        @media (max-width: 768px) {
          .sidebar {
            transform: translateX(-100%);
            transition: transform 0.3s cubic-bezier(0.4, 0, 0.2, 1);
            box-shadow: var(--shadow-2xl);
          }
          .sidebar.open {
            transform: translateX(0);
          }
          .mobile-close-btn {
            display: flex;
            align-items: center;
            justify-content: center;
          }
        }
      `})]})},I=({children:o})=>{const[i,r]=g.useState(!1),s=()=>{r(!i)},n=()=>{r(!1)};return a.jsxs("div",{className:"main-layout",children:[a.jsxs("div",{className:"mobile-header",children:[a.jsx("button",{className:"hamburger-btn",onClick:s,children:a.jsx(f,{size:24,color:"var(--text-main)"})}),a.jsxs("div",{className:"mobile-brand",children:[a.jsx("img",{src:l,alt:"App Logo",style:{width:28,height:28,objectFit:"contain",borderRadius:6}}),a.jsx("h1",{className:"mobile-brand-title",children:"MediPackages"})]})]}),a.jsx(L,{isOpen:i,onClose:n}),i&&a.jsx("div",{className:"sidebar-overlay",onClick:n}),a.jsx("main",{className:"main-content",children:o}),a.jsx("style",{children:`
                .mobile-header {
                    display: none;
                }

                .sidebar-overlay {
                    display: none;
                }

                @media (max-width: 768px) {
                    .mobile-header {
                        display: flex;
                        align-items: center;
                        padding: var(--spacing-sm) var(--spacing-md);
                        background: var(--bg-surface);
                        border-bottom: 1px solid var(--border-color);
                        position: sticky;
                        top: 0;
                        z-index: 1000;
                        height: 60px;
                        box-shadow: var(--shadow-sm);
                    }

                    .hamburger-btn {
                        background: transparent;
                        border: none;
                        padding: var(--spacing-xs);
                        margin-right: var(--spacing-md);
                        cursor: pointer;
                        display: flex;
                        align-items: center;
                        justify-content: center;
                    }

                    .mobile-brand {
                        display: flex;
                        align-items: center;
                        gap: var(--spacing-sm);
                    }

                    .mobile-brand-title {
                        font-size: 1.125rem;
                        margin: 0;
                        color: var(--text-main);
                        font-weight: 700;
                    }

                    .sidebar-overlay {
                        display: block;
                        position: fixed;
                        top: 0;
                        left: 0;
                        right: 0;
                        bottom: 0;
                        background: rgba(15, 23, 42, 0.4);
                        backdrop-filter: blur(2px);
                        z-index: 950;
                        animation: fadeIn 0.2s ease-out;
                    }
                }

                @keyframes fadeIn {
                    from { opacity: 0; }
                    to { opacity: 1; }
                }
            `})]})};export{x as A,y as B,v as C,I as L,j as N,M as S,z as U,S as X};
