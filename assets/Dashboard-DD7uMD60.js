import{j as e}from"./index-HPVCnZkM.js";import{b as u,e as k,B as w,C as T,X as L,Y as R,T as F,f as B,P as E,h as z,i as I,L as q}from"./charts-DfZyhr68.js";import{L as Y,U as _,M as G,B as K}from"./Layout-Cd2hn7B3.js";import{u as N}from"./useFirestore-ZsRNIdMP.js";import{g as O,G as P}from"./aiUsage-De3EY9ic.js";import{U as W,a as X}from"./user-x-BIhnMrPh.js";import{S as D}from"./star-u8dO87CA.js";import{f as y}from"./format-DkB8xYvv.js";import"./firebase-Bl7PDDMX.js";import"./icon-AMQit6jK.js";const g=({icon:i,title:c,value:r,color:n,delay:l=0})=>{const[f,m]=u.useState(0);return u.useEffect(()=>{let x=0;const p=parseInt(r,10)||0;if(x===p)return;const t=p/(1e3/16),s=setInterval(()=>{x+=t,x>=p?(m(p),clearInterval(s)):m(Math.ceil(x))},16);return()=>clearInterval(s)},[r]),e.jsxs("div",{className:"card stat-card",style:{animationDelay:`${l}ms`},children:[e.jsx("div",{className:"stat-icon-wrapper",style:{backgroundColor:`${n}20`,color:n},children:e.jsx(i,{size:24})}),e.jsxs("div",{className:"stat-content",children:[e.jsx("h3",{className:"stat-value",children:typeof r=="number"?f:r}),e.jsx("p",{className:"stat-title",children:c})]}),e.jsx("style",{children:`
        .stat-card {
          display: flex;
          align-items: center;
          gap: var(--spacing-md);
          opacity: 0;
          animation: slideUp 0.5s ease-out forwards;
        }

        @keyframes slideUp {
          from { opacity: 0; transform: translateY(20px); }
          to { opacity: 1; transform: translateY(0); }
        }

        .stat-icon-wrapper {
          width: 48px;
          height: 48px;
          border-radius: 50%;
          display: flex;
          align-items: center;
          justify-content: center;
          flex-shrink: 0;
        }

        .stat-content {
          display: flex;
          flex-direction: column;
        }

        .stat-value {
          font-size: 1.5rem;
          font-weight: 700;
          line-height: 1.2;
          font-family: 'JetBrains Mono', monospace;
        }

        .stat-title {
          font-size: 0.875rem;
          color: var(--text-secondary);
          margin-top: 2px;
        }
      `})]})},d=({height:i="1rem",width:c="100%",borderRadius:r="4px",count:n=1,style:l={}})=>e.jsxs("div",{className:"skeleton-container",style:{width:"100%",...l},children:[Array(n).fill(0).map((f,m)=>e.jsx("div",{className:"skeleton-pulse",style:{height:i,width:c,borderRadius:r,marginBottom:m<n-1?"0.5rem":0}},m)),e.jsx("style",{children:`
        .skeleton-pulse {
          background-color: #E2E8F0;
          animation: pulse 1.5s ease-in-out infinite;
        }

        @keyframes pulse {
          0% { opacity: 1; }
          50% { opacity: 0.5; }
          100% { opacity: 1; }
        }
      `})]}),ie=()=>{const{data:i,loading:c}=N("users"),{data:r,loading:n}=N("feedback"),l=u.useMemo(()=>{if(c||n)return null;const t=i.length,s=new Date;s.setHours(0,0,0,0);const a=s.getTime(),v=i.filter(o=>{const h=o.lastActiveAt||o.lastLogin;return h?(typeof h.toDate=="function"?h.toDate().getTime():new Date(h).getTime())>=a:!1}).length,M=i.filter(o=>o.isActive===!1).length,b=r.length,A=i.map(O),S=A.reduce((o,h)=>o+h.todayUsed,0),U=A.filter(o=>o.remaining===0).length,C=b>0?(r.reduce((o,h)=>o+(Number(h.rating)||0),0)/b).toFixed(1):0;return{totalUsers:t,activeUsers:v,deactivatedUsers:M,totalFeedback:b,avgRating:C,totalAiRequestsToday:S,usersAtAiLimit:U}},[i,r,c,n]),f=u.useMemo(()=>{if(c)return[];const t={};return i.forEach(s=>{const a=s.department||"Unknown";t[a]=(t[a]||0)+1}),Object.entries(t).map(([s,a])=>({name:s,count:a}))},[i,c]),m=u.useMemo(()=>{if(n)return[];const t={1:0,2:0,3:0,4:0,5:0};return r.forEach(s=>{const a=Math.round(Number(s.rating)||0);t[a]!==void 0&&t[a]++}),[{name:"1 Star",value:t[1],color:"#D90000"},{name:"2 Stars",value:t[2],color:"#FFA600"},{name:"3 Stars",value:t[3],color:"#FACC15"},{name:"4 Stars",value:t[4],color:"#A3E635"},{name:"5 Stars",value:t[5],color:"#009C46"}].filter(s=>s.value>0)},[r,n]),x=u.useMemo(()=>[...i].sort((t,s)=>{const a=t.timestamp?.seconds||t.createdAt?.seconds||0;return(s.timestamp?.seconds||s.createdAt?.seconds||0)-a}).slice(0,10),[i]),p=u.useMemo(()=>[...r].sort((t,s)=>{const a=t.timestamp?.seconds||t.createdAt?.seconds||0;return(s.timestamp?.seconds||s.createdAt?.seconds||0)-a}).slice(0,5),[r]),j=c||n;return e.jsxs(e.Fragment,{children:[e.jsxs(Y,{children:[e.jsxs("div",{className:"dashboard-header",children:[e.jsx("h1",{children:"Dashboard"}),e.jsx("p",{className:"subtitle",children:"Welcome back, Admin"})]}),j?e.jsx("div",{style:{display:"grid",gridTemplateColumns:"repeat(auto-fit, minmax(200px, 1fr))",gap:"1.5rem",marginBottom:"2rem"},children:e.jsx(d,{height:"120px",count:7})}):e.jsxs("div",{className:"stats-grid",children:[e.jsx(g,{icon:_,title:"Total Users",value:l.totalUsers,color:"#0080FF",delay:0}),e.jsx(g,{icon:W,title:"Active Today",value:l.activeUsers,color:"#009C46",delay:100}),e.jsx(g,{icon:X,title:"Deactivated",value:l.deactivatedUsers,color:"#D90000",delay:200}),e.jsx(g,{icon:D,title:"Avg Rating",value:l.avgRating,color:"#FFA600",delay:300}),e.jsx(g,{icon:G,title:"Total Feedback",value:l.totalFeedback,color:"#0080FF",delay:400}),e.jsx(g,{icon:K,title:"AI Requests Today",value:l.totalAiRequestsToday,color:"#2563EB",delay:500}),e.jsx(g,{icon:P,title:"Users At AI Limit",value:l.usersAtAiLimit,color:"#9333EA",delay:600})]}),e.jsxs("div",{className:"charts-grid",children:[e.jsxs("div",{className:"card chart-card",children:[e.jsx("h3",{children:"Users by Department"}),e.jsx("div",{style:{height:"300px",marginTop:"1rem"},children:j?e.jsx(d,{height:"300px"}):e.jsx(k,{width:"100%",height:"100%",children:e.jsxs(w,{data:f,children:[e.jsx(T,{strokeDasharray:"3 3",vertical:!1,stroke:"#E2E8F0"}),e.jsx(L,{dataKey:"name",interval:0,angle:-45,textAnchor:"end",height:80,tick:{fontSize:11,fill:"#64748b"},axisLine:!1,tickLine:!1}),e.jsx(R,{allowDecimals:!1,tick:{fontSize:12,fill:"#64748b"},axisLine:!1,tickLine:!1}),e.jsx(F,{cursor:{fill:"#F1F5F9"},contentStyle:{borderRadius:"8px",border:"none",boxShadow:"0 4px 6px -1px rgba(0, 0, 0, 0.1)"}}),e.jsx(B,{dataKey:"count",fill:"#0080FF",radius:[4,4,0,0],barSize:40})]})})})]}),e.jsxs("div",{className:"card chart-card",children:[e.jsx("h3",{children:"Feedback Ratings"}),e.jsx("div",{style:{height:"300px",marginTop:"1rem"},children:j?e.jsx(d,{height:"300px"}):e.jsx(k,{width:"100%",height:"100%",children:e.jsxs(E,{children:[e.jsx(z,{data:m,cx:"50%",cy:"50%",innerRadius:60,outerRadius:100,paddingAngle:5,dataKey:"value",children:m.map((t,s)=>e.jsx(I,{fill:t.color},"cell-${index}"))}),e.jsx(F,{}),e.jsx(q,{verticalAlign:"bottom",height:36})]})})})]})]}),e.jsxs("div",{className:"tables-grid",children:[e.jsxs("div",{className:"card",children:[e.jsx("h3",{children:"Recent Users"}),e.jsx("div",{className:"table-responsive",children:e.jsxs("table",{className:"simple-table",children:[e.jsx("thead",{children:e.jsxs("tr",{children:[e.jsx("th",{children:"Name"}),e.jsx("th",{children:"Dept"}),e.jsx("th",{children:"Joined"})]})}),e.jsx("tbody",{children:j?Array(5).fill(0).map((t,s)=>e.jsxs("tr",{children:[e.jsx("td",{children:e.jsx(d,{height:"20px"})}),e.jsx("td",{children:e.jsx(d,{height:"20px"})}),e.jsx("td",{children:e.jsx(d,{height:"20px"})})]},s)):x.length===0?e.jsx("tr",{children:e.jsx("td",{colSpan:"3",children:"No users yet"})}):x.map(t=>e.jsxs("tr",{children:[e.jsx("td",{style:{fontWeight:500},children:t.fullName||t.email||"N/A"}),e.jsx("td",{style:{color:"var(--text-secondary)"},children:t.department||"-"}),e.jsx("td",{style:{fontSize:"0.85rem"},children:(()=>{const s=t.timestamp||t.createdAt;if(s&&typeof s.toDate=="function")return y(s.toDate(),"dd MMM yyyy");if(s)try{return y(new Date(s),"dd MMM yyyy")}catch{return"-"}return"-"})()})]},t.id))})]})})]}),e.jsxs("div",{className:"card",children:[e.jsx("h3",{children:"Recent Feedback"}),e.jsx("div",{className:"table-responsive",children:e.jsxs("table",{className:"simple-table",children:[e.jsx("thead",{children:e.jsxs("tr",{children:[e.jsx("th",{children:"Dept"}),e.jsx("th",{children:"Rating"}),e.jsx("th",{children:"Date"})]})}),e.jsx("tbody",{children:j?Array(5).fill(0).map((t,s)=>e.jsxs("tr",{children:[e.jsx("td",{children:e.jsx(d,{height:"20px"})}),e.jsx("td",{children:e.jsx(d,{height:"20px"})}),e.jsx("td",{children:e.jsx(d,{height:"20px"})})]},s)):p.length===0?e.jsx("tr",{children:e.jsx("td",{colSpan:"3",children:"No feedback yet"})}):p.map(t=>e.jsxs("tr",{children:[e.jsx("td",{style:{fontWeight:500},children:t.department||"-"}),e.jsx("td",{children:e.jsx("div",{style:{display:"flex",gap:"2px"},children:[...Array(5)].map((s,a)=>e.jsx(D,{size:12,fill:a<t.rating?"#FFA600":"none",color:a<t.rating?"#FFA600":"#CBD5E1"},a))})}),e.jsx("td",{style:{fontSize:"0.85rem"},children:(()=>{const s=t.timestamp||t.createdAt;if(s&&typeof s.toDate=="function")return y(s.toDate(),"dd MMM");if(s)try{return y(new Date(s),"dd MMM")}catch{return"-"}return"-"})()})]},t.id))})]})})]})]})]}),e.jsx("style",{children:`
                .stats-grid {
                    display: grid;
                    grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
                    gap: var(--spacing-lg);
                    margin-bottom: var(--spacing-xl);
                }

                .charts-grid {
                    display: grid;
                    grid-template-columns: repeat(auto-fit, minmax(400px, 1fr));
                    gap: var(--spacing-lg);
                    margin-bottom: var(--spacing-xl);
                }

                .tables-grid {
                    display: grid;
                    grid-template-columns: repeat(auto-fit, minmax(400px, 1fr));
                    gap: var(--spacing-lg);
                }

                .dashboard-header {
                    margin-bottom: var(--spacing-xl);
                }

                .subtitle {
                    color: var(--text-secondary);
                    margin-top: var(--spacing-xs);
                }

                .simple-table {
                    width: 100%;
                    border-collapse: collapse;
                    margin-top: var(--spacing-md);
                }

                .simple-table th {
                    text-align: left;
                    font-size: 0.75rem;
                    color: var(--text-secondary);
                    text-transform: uppercase;
                    padding-bottom: var(--spacing-sm);
                    border-bottom: 1px solid var(--border-color);
                }

                .simple-table td {
                    padding: var(--spacing-md) 0;
                    border-bottom: 1px solid var(--border-color);
                    font-size: 0.9rem;
                }
                
                .simple-table tr:last-child td {
                    border-bottom: none;
                }

                @media (max-width: 768px) {
                    .charts-grid, .tables-grid {
                        grid-template-columns: 1fr;
                    }
                }
            `})]})};export{ie as default};
