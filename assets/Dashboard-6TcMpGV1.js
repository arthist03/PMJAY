import{j as e}from"./index-DygVkkt1.js";import{b as g,e as A,B as F,C,X as U,Y as z,T as N,f as R,P as T,h as B,i as L,L as E}from"./charts-DfZyhr68.js";import{L as I,U as O,M as Y,B as $}from"./Layout-BwXvMNdT.js";import{u as S}from"./useFirestore-BU1kLyYw.js";import{g as q}from"./aiUsage-DRwFhoFl.js";import{U as P}from"./user-check-DnfjFZRO.js";import{S as k}from"./star-u8dO87CA.js";import{f as b}from"./format-DkB8xYvv.js";import"./firebase-Bl7PDDMX.js";import"./icon-AMQit6jK.js";const u=({index:i=0,icon:p,title:o,value:n,color:l,delay:v=0})=>{const[h,f]=g.useState(0);g.useEffect(()=>{let d=0;const t=parseInt(n,10)||0;if(d===t)return;const a=t/(1e3/16),s=setInterval(()=>{d+=a,d>=t?(f(t),clearInterval(s)):f(Math.ceil(d))},16);return()=>clearInterval(s)},[n]);const j=i%2===0;return e.jsxs("div",{className:`triangle-wrapper ${j?"":"is-down"}`,style:{animationDelay:`${v}ms`},children:[e.jsx("div",{className:`triangle-card ${j?"triangle-up":"triangle-down"}`,children:e.jsxs("div",{className:"triangle-content",children:[e.jsx("div",{className:"stat-icon-wrapper",style:{backgroundColor:`${l}20`,color:l},children:e.jsx(p,{size:24})}),e.jsx("h3",{className:"stat-value",children:typeof n=="number"?h:n}),e.jsx("p",{className:"stat-title",children:o})]})}),e.jsx("style",{children:`
        .triangle-wrapper {
            width: 220px;
            height: 200px;
            position: relative;
            flex-shrink: 0;
            opacity: 0;
            animation: slideUp 0.5s ease-out forwards;
            filter: drop-shadow(0 4px 6px rgba(0,0,0,0.2));
            transition: transform 0.2s, filter 0.2s;
            cursor: pointer;
        }

        .triangle-wrapper.is-down {
            /* No vertical shift needed, we will use horizontal separation */
        }

        .triangle-wrapper ~ .triangle-wrapper {
            margin-left: -100px; /* 220px width / 2 = 110px. Overlapping by 100px leaves a perfect 10px horizontal gap! */
        }

        .triangle-wrapper:hover {
            z-index: 10;
            transform: translateY(-5px) scale(1.03);
            filter: drop-shadow(0 8px 15px rgba(0,0,0,0.5));
        }

        .triangle-card {
            width: 100%;
            height: 100%;
            background: var(--bg-surface);
            display: flex;
            justify-content: center;
            align-items: center;
            transition: background 0.2s, transform 0.2s;
        }

        .triangle-wrapper:hover .triangle-card {
            background: var(--bg-surface-hover);
        }

        .triangle-up {
            clip-path: polygon(50% 0%, 0% 100%, 100% 100%);
            align-items: flex-end;
            padding-bottom: 20px;
        }

        .triangle-down {
            clip-path: polygon(0% 0%, 100% 0%, 50% 100%);
            align-items: flex-start;
            padding-top: 20px;
        }

        .triangle-content {
            display: flex;
            flex-direction: column;
            align-items: center;
            text-align: center;
            width: 100px;
            gap: 2px;
        }

        .stat-icon-wrapper {
            width: 36px;
            height: 36px;
            border-radius: 50%;
            display: flex;
            align-items: center;
            justify-content: center;
            margin-bottom: 2px;
        }

        .stat-icon-wrapper svg {
            width: 18px;
            height: 18px;
        }

        .stat-value {
            font-size: 1.3rem;
            font-weight: 800;
            line-height: 1.1;
            font-family: 'JetBrains Mono', monospace;
            color: var(--text-main);
        }

        .stat-title {
            font-size: 0.7rem;
            color: var(--text-secondary);
            margin-top: 0px;
            font-weight: 600;
            line-height: 1.2;
            word-spacing: -1px;
        }

        @keyframes slideUp {
          from { opacity: 0; transform: translateY(20px); }
          to { opacity: 1; transform: translateY(0); }
        }
      `})]})},m=({height:i="1rem",width:p="100%",borderRadius:o="4px",count:n=1,style:l={}})=>e.jsxs("div",{className:"skeleton-container",style:{width:"100%",...l},children:[Array(n).fill(0).map((v,h)=>e.jsx("div",{className:"skeleton-pulse",style:{height:i,width:p,borderRadius:o,marginBottom:h<n-1?"0.5rem":0}},h)),e.jsx("style",{children:`
        .skeleton-pulse {
          background-color: #E2E8F0;
          animation: pulse 1.5s ease-in-out infinite;
        }

        @keyframes pulse {
          0% { opacity: 1; }
          50% { opacity: 0.5; }
          100% { opacity: 1; }
        }
      `})]}),re=()=>{const{data:i,loading:p}=S("users"),{data:o,loading:n}=S("feedback"),l=g.useMemo(()=>{if(p||n)return null;const t=i.length,r=new Date;r.setHours(0,0,0,0);const a=r.getTime(),s=i.filter(c=>{const x=c.lastActiveAt||c.lastLogin;return x?(typeof x.toDate=="function"?x.toDate().getTime():new Date(x).getTime())>=a:!1}).length;i.filter(c=>c.isActive===!1).length;const w=i.filter(c=>c.subscription?.plan==="pro"||c.subscription?.plan==="trial").length,y=o.length,D=i.map(q).reduce((c,x)=>c+x.todayUsed,0),M=y>0?(o.reduce((c,x)=>c+(Number(x.rating)||0),0)/y).toFixed(1):0;return{totalUsers:t,activeUsers:s,proUsers:w,totalFeedback:y,avgRating:M,totalAiRequestsToday:D}},[i,o,p,n]),v=g.useMemo(()=>{if(p)return[];const t={};i.forEach(a=>{let s=a.department||"Unknown";s.length>18&&(s=s.substring(0,16)+".."),t[s]=(t[s]||0)+1});const r=Object.entries(t).map(([a,s])=>({name:a,count:s})).sort((a,s)=>s.count-a.count);if(r.length>6){const a=r.slice(0,5),s=r.slice(5).reduce((w,y)=>w+y.count,0);return[...a,{name:"Others",count:s}]}return r},[i,p]),h=g.useMemo(()=>{if(n)return[];const t={1:0,2:0,3:0,4:0,5:0};return o.forEach(r=>{const a=Math.round(Number(r.rating)||0);t[a]!==void 0&&t[a]++}),[{name:"1 Star",value:t[1],color:"#D90000"},{name:"2 Stars",value:t[2],color:"#FFA600"},{name:"3 Stars",value:t[3],color:"#FACC15"},{name:"4 Stars",value:t[4],color:"#A3E635"},{name:"5 Stars",value:t[5],color:"#009C46"}].filter(r=>r.value>0)},[o,n]),f=g.useMemo(()=>[...i].sort((t,r)=>{const a=t.timestamp?.seconds||t.createdAt?.seconds||0;return(r.timestamp?.seconds||r.createdAt?.seconds||0)-a}).slice(0,10),[i]),j=g.useMemo(()=>[...o].sort((t,r)=>{const a=t.timestamp?.seconds||t.createdAt?.seconds||0;return(r.timestamp?.seconds||r.createdAt?.seconds||0)-a}).slice(0,5),[o]),d=p||n;return e.jsxs(e.Fragment,{children:[e.jsxs(I,{children:[e.jsxs("div",{className:"dashboard-header",children:[e.jsx("h1",{children:"Dashboard"}),e.jsx("p",{className:"subtitle",children:"Welcome back, Admin"})]}),d?e.jsx("div",{style:{display:"grid",gridTemplateColumns:"repeat(auto-fit, minmax(200px, 1fr))",gap:"1.5rem",marginBottom:"2rem"},children:e.jsx(m,{height:"120px",count:7})}):e.jsxs("div",{className:"stats-grid",children:[e.jsx(u,{index:0,icon:O,title:"Total Users",value:l.totalUsers,color:"#0080FF",delay:0}),e.jsx(u,{index:1,icon:P,title:"Active Today",value:l.activeUsers,color:"#009C46",delay:100}),e.jsx(u,{index:2,icon:k,title:"Pro Users",value:l.proUsers,color:"#f59e0b",delay:200}),e.jsx(u,{index:3,icon:k,title:"Avg Rating",value:l.avgRating,color:"#FFA600",delay:300}),e.jsx(u,{index:4,icon:Y,title:"Total Feedback",value:l.totalFeedback,color:"#0080FF",delay:400}),e.jsx(u,{index:5,icon:$,title:"AI Requests",value:l.totalAiRequestsToday,color:"#2563EB",delay:500})]}),e.jsxs("div",{className:"charts-grid",children:[e.jsxs("div",{className:"card chart-card",children:[e.jsx("h3",{children:"Users by Department"}),e.jsx("div",{style:{height:"300px",marginTop:"1rem"},children:d?e.jsx(m,{height:"300px"}):e.jsx(A,{width:"100%",height:"100%",children:e.jsxs(F,{data:v,layout:"vertical",margin:{top:10,right:30,left:20,bottom:0},children:[e.jsx(C,{strokeDasharray:"3 3",horizontal:!0,vertical:!1,stroke:"var(--border-color)"}),e.jsx(U,{type:"number",axisLine:!1,tickLine:!1,tick:{fontSize:12,fill:"var(--text-secondary)"},allowDecimals:!1}),e.jsx(z,{type:"category",dataKey:"name",axisLine:!1,tickLine:!1,width:110,tick:{fontSize:12,fill:"var(--text-main)",fontWeight:500}}),e.jsx(N,{cursor:{fill:"var(--bg-surface-hover)"},contentStyle:{backgroundColor:"var(--bg-surface)",borderRadius:"8px",border:"1px solid var(--border-color)",color:"var(--text-main)"},itemStyle:{color:"var(--text-main)"}}),e.jsx(R,{dataKey:"count",fill:"var(--primary-blue)",radius:[0,6,6,0],barSize:28})]})})})]}),e.jsxs("div",{className:"card chart-card",children:[e.jsx("h3",{children:"Feedback Ratings"}),e.jsx("div",{style:{height:"300px",marginTop:"1rem"},children:d?e.jsx(m,{height:"300px"}):e.jsx(A,{width:"100%",height:"100%",children:e.jsxs(T,{children:[e.jsx(B,{data:h,cx:"50%",cy:"50%",innerRadius:60,outerRadius:100,paddingAngle:5,dataKey:"value",children:h.map((t,r)=>e.jsx(L,{fill:t.color},"cell-${index}"))}),e.jsx(N,{contentStyle:{backgroundColor:"var(--bg-surface)",borderRadius:"8px",border:"1px solid var(--border-color)",color:"var(--text-main)"},itemStyle:{color:"var(--text-main)"}}),e.jsx(E,{verticalAlign:"bottom",height:36,wrapperStyle:{color:"var(--text-secondary)"}})]})})})]})]}),e.jsxs("div",{className:"tables-grid",children:[e.jsxs("div",{className:"card",children:[e.jsx("h3",{children:"Recent Users"}),e.jsx("div",{className:"table-responsive",children:e.jsxs("table",{className:"simple-table",children:[e.jsx("thead",{children:e.jsxs("tr",{children:[e.jsx("th",{children:"Name"}),e.jsx("th",{children:"Dept"}),e.jsx("th",{children:"Joined"})]})}),e.jsx("tbody",{children:d?Array(5).fill(0).map((t,r)=>e.jsxs("tr",{children:[e.jsx("td",{children:e.jsx(m,{height:"20px"})}),e.jsx("td",{children:e.jsx(m,{height:"20px"})}),e.jsx("td",{children:e.jsx(m,{height:"20px"})})]},r)):f.length===0?e.jsx("tr",{children:e.jsx("td",{colSpan:"3",children:"No users yet"})}):f.map(t=>e.jsxs("tr",{children:[e.jsx("td",{style:{fontWeight:500},children:t.fullName||t.email||"N/A"}),e.jsx("td",{style:{color:"var(--text-secondary)"},children:t.department||"-"}),e.jsx("td",{style:{fontSize:"0.85rem"},children:(()=>{const r=t.timestamp||t.createdAt;if(r&&typeof r.toDate=="function")return b(r.toDate(),"dd MMM yyyy");if(r)try{return b(new Date(r),"dd MMM yyyy")}catch{return"-"}return"-"})()})]},t.id))})]})})]}),e.jsxs("div",{className:"card",children:[e.jsx("h3",{children:"Recent Feedback"}),e.jsx("div",{className:"table-responsive",children:e.jsxs("table",{className:"simple-table",children:[e.jsx("thead",{children:e.jsxs("tr",{children:[e.jsx("th",{children:"Dept"}),e.jsx("th",{children:"Rating"}),e.jsx("th",{children:"Date"})]})}),e.jsx("tbody",{children:d?Array(5).fill(0).map((t,r)=>e.jsxs("tr",{children:[e.jsx("td",{children:e.jsx(m,{height:"20px"})}),e.jsx("td",{children:e.jsx(m,{height:"20px"})}),e.jsx("td",{children:e.jsx(m,{height:"20px"})})]},r)):j.length===0?e.jsx("tr",{children:e.jsx("td",{colSpan:"3",children:"No feedback yet"})}):j.map(t=>e.jsxs("tr",{children:[e.jsx("td",{style:{fontWeight:500},children:t.department||"-"}),e.jsx("td",{children:e.jsx("div",{style:{display:"flex",gap:"2px"},children:[...Array(5)].map((r,a)=>e.jsx(k,{size:12,fill:a<t.rating?"#FFA600":"none",color:a<t.rating?"#FFA600":"#CBD5E1"},a))})}),e.jsx("td",{style:{fontSize:"0.85rem"},children:(()=>{const r=t.timestamp||t.createdAt;if(r&&typeof r.toDate=="function")return b(r.toDate(),"dd MMM");if(r)try{return b(new Date(r),"dd MMM")}catch{return"-"}return"-"})()})]},t.id))})]})})]})]})]}),e.jsx("style",{children:`
                .stats-grid {
                    display: flex;
                    flex-direction: row;
                    flex-wrap: nowrap;
                    justify-content: center;
                    align-items: center;
                    margin-bottom: var(--spacing-xl);
                    padding: 1rem 0 2rem;
                    overflow-x: auto;
                    overflow-y: visible;
                }

                /* Mobile padding for horizontal scrolling */
                @media (max-width: 768px) {
                    .stats-grid {
                        justify-content: flex-start;
                        padding-left: 1rem;
                        padding-right: 1rem;
                    }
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
            `})]})};export{re as default};
