import{j as e}from"./index-CQBpCtaF.js";import{b as u,e as N,B as F,C as R,X as z,Y as T,T as S,f as B,P as L,h as E,i as I,L as O}from"./charts-DfZyhr68.js";import{L as P,U as Y,M as $,B as q}from"./Layout-Cv04MoVA.js";import{u as D}from"./useFirestore-DnAgtgzV.js";import{g as W,G as _}from"./aiUsage-De3EY9ic.js";import{U as G,a as K}from"./user-x-BIhnMrPh.js";import{S as k}from"./star-u8dO87CA.js";import{f as b}from"./format-DkB8xYvv.js";import"./firebase-Bl7PDDMX.js";import"./icon-AMQit6jK.js";const h=({index:i=0,icon:p,title:l,value:n,color:o,delay:v=0})=>{const[g,f]=u.useState(0);u.useEffect(()=>{let d=0;const t=parseInt(n,10)||0;if(d===t)return;const a=t/(1e3/16),s=setInterval(()=>{d+=a,d>=t?(f(t),clearInterval(s)):f(Math.ceil(d))},16);return()=>clearInterval(s)},[n]);const j=i%2===0;return e.jsxs("div",{className:`triangle-wrapper ${j?"":"is-down"}`,style:{animationDelay:`${v}ms`},children:[e.jsx("div",{className:`triangle-card ${j?"triangle-up":"triangle-down"}`,children:e.jsxs("div",{className:"triangle-content",children:[e.jsx("div",{className:"stat-icon-wrapper",style:{backgroundColor:`${o}20`,color:o},children:e.jsx(p,{size:24})}),e.jsx("h3",{className:"stat-value",children:typeof n=="number"?g:n}),e.jsx("p",{className:"stat-title",children:l})]})}),e.jsx("style",{children:`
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
      `})]})},x=({height:i="1rem",width:p="100%",borderRadius:l="4px",count:n=1,style:o={}})=>e.jsxs("div",{className:"skeleton-container",style:{width:"100%",...o},children:[Array(n).fill(0).map((v,g)=>e.jsx("div",{className:"skeleton-pulse",style:{height:i,width:p,borderRadius:l,marginBottom:g<n-1?"0.5rem":0}},g)),e.jsx("style",{children:`
        .skeleton-pulse {
          background-color: #E2E8F0;
          animation: pulse 1.5s ease-in-out infinite;
        }

        @keyframes pulse {
          0% { opacity: 1; }
          50% { opacity: 0.5; }
          100% { opacity: 1; }
        }
      `})]}),ne=()=>{const{data:i,loading:p}=D("users"),{data:l,loading:n}=D("feedback"),o=u.useMemo(()=>{if(p||n)return null;const t=i.length,r=new Date;r.setHours(0,0,0,0);const a=r.getTime(),s=i.filter(c=>{const m=c.lastActiveAt||c.lastLogin;return m?(typeof m.toDate=="function"?m.toDate().getTime():new Date(m).getTime())>=a:!1}).length,w=i.filter(c=>c.isActive===!1).length,y=i.filter(c=>c.subscription?.plan==="pro"||c.subscription?.plan==="trial").length,M=t>0?Math.round(y/t*100):0,A=l.length,U=i.map(W).reduce((c,m)=>c+m.todayUsed,0),C=A>0?(l.reduce((c,m)=>c+(Number(m.rating)||0),0)/A).toFixed(1):0;return{totalUsers:t,activeUsers:s,proUsers:y,deactivatedUsers:w,conversionRate:M,totalFeedback:A,avgRating:C,totalAiRequestsToday:U}},[i,l,p,n]),v=u.useMemo(()=>{if(p)return[];const t={};i.forEach(a=>{let s=a.department||"Unknown";s.length>18&&(s=s.substring(0,16)+".."),t[s]=(t[s]||0)+1});const r=Object.entries(t).map(([a,s])=>({name:a,count:s})).sort((a,s)=>s.count-a.count);if(r.length>6){const a=r.slice(0,5),s=r.slice(5).reduce((w,y)=>w+y.count,0);return[...a,{name:"Others",count:s}]}return r},[i,p]),g=u.useMemo(()=>{if(n)return[];const t={1:0,2:0,3:0,4:0,5:0};return l.forEach(r=>{const a=Math.round(Number(r.rating)||0);t[a]!==void 0&&t[a]++}),[{name:"1 Star",value:t[1],color:"#D90000"},{name:"2 Stars",value:t[2],color:"#FFA600"},{name:"3 Stars",value:t[3],color:"#FACC15"},{name:"4 Stars",value:t[4],color:"#A3E635"},{name:"5 Stars",value:t[5],color:"#009C46"}].filter(r=>r.value>0)},[l,n]),f=u.useMemo(()=>[...i].sort((t,r)=>{const a=t.timestamp?.seconds||t.createdAt?.seconds||0;return(r.timestamp?.seconds||r.createdAt?.seconds||0)-a}).slice(0,10),[i]),j=u.useMemo(()=>[...l].sort((t,r)=>{const a=t.timestamp?.seconds||t.createdAt?.seconds||0;return(r.timestamp?.seconds||r.createdAt?.seconds||0)-a}).slice(0,5),[l]),d=p||n;return e.jsxs(e.Fragment,{children:[e.jsxs(P,{children:[e.jsxs("div",{className:"dashboard-header",children:[e.jsx("h1",{children:"Dashboard"}),e.jsx("p",{className:"subtitle",children:"Welcome back, Admin"})]}),d?e.jsx("div",{style:{display:"grid",gridTemplateColumns:"repeat(auto-fit, minmax(200px, 1fr))",gap:"1.5rem",marginBottom:"2rem"},children:e.jsx(x,{height:"120px",count:7})}):e.jsxs("div",{className:"stats-grid",children:[e.jsx(h,{index:0,icon:Y,title:"Total Users",value:o.totalUsers,color:"#0080FF",delay:0}),e.jsx(h,{index:1,icon:G,title:"Active Today",value:o.activeUsers,color:"#009C46",delay:100}),e.jsx(h,{index:2,icon:k,title:"Pro Users",value:o.proUsers,color:"#f59e0b",delay:200}),e.jsx(h,{index:3,icon:K,title:"Deactivated",value:o.deactivatedUsers,color:"#D90000",delay:300}),e.jsx(h,{index:4,icon:_,title:"Pro Conversion",value:o.conversionRate+"%",color:"#A3E635",delay:400}),e.jsx(h,{index:5,icon:k,title:"Avg Rating",value:o.avgRating,color:"#FFA600",delay:500}),e.jsx(h,{index:6,icon:$,title:"Total Feedback",value:o.totalFeedback,color:"#0080FF",delay:600}),e.jsx(h,{index:7,icon:q,title:"AI Requests",value:o.totalAiRequestsToday,color:"#2563EB",delay:700})]}),e.jsxs("div",{className:"charts-grid",children:[e.jsxs("div",{className:"card chart-card",children:[e.jsx("h3",{children:"Users by Department"}),e.jsx("div",{style:{height:"300px",marginTop:"1rem"},children:d?e.jsx(x,{height:"300px"}):e.jsx(N,{width:"100%",height:"100%",children:e.jsxs(F,{data:v,layout:"vertical",margin:{top:10,right:30,left:20,bottom:0},children:[e.jsx(R,{strokeDasharray:"3 3",horizontal:!0,vertical:!1,stroke:"var(--border-color)"}),e.jsx(z,{type:"number",axisLine:!1,tickLine:!1,tick:{fontSize:12,fill:"var(--text-secondary)"},allowDecimals:!1}),e.jsx(T,{type:"category",dataKey:"name",axisLine:!1,tickLine:!1,width:110,tick:{fontSize:12,fill:"var(--text-main)",fontWeight:500}}),e.jsx(S,{cursor:{fill:"var(--bg-surface-hover)"},contentStyle:{backgroundColor:"var(--bg-surface)",borderRadius:"8px",border:"1px solid var(--border-color)",color:"var(--text-main)"},itemStyle:{color:"var(--text-main)"}}),e.jsx(B,{dataKey:"count",fill:"var(--primary-blue)",radius:[0,6,6,0],barSize:28})]})})})]}),e.jsxs("div",{className:"card chart-card",children:[e.jsx("h3",{children:"Feedback Ratings"}),e.jsx("div",{style:{height:"300px",marginTop:"1rem"},children:d?e.jsx(x,{height:"300px"}):e.jsx(N,{width:"100%",height:"100%",children:e.jsxs(L,{children:[e.jsx(E,{data:g,cx:"50%",cy:"50%",innerRadius:60,outerRadius:100,paddingAngle:5,dataKey:"value",children:g.map((t,r)=>e.jsx(I,{fill:t.color},"cell-${index}"))}),e.jsx(S,{contentStyle:{backgroundColor:"var(--bg-surface)",borderRadius:"8px",border:"1px solid var(--border-color)",color:"var(--text-main)"},itemStyle:{color:"var(--text-main)"}}),e.jsx(O,{verticalAlign:"bottom",height:36,wrapperStyle:{color:"var(--text-secondary)"}})]})})})]})]}),e.jsxs("div",{className:"tables-grid",children:[e.jsxs("div",{className:"card",children:[e.jsx("h3",{children:"Recent Users"}),e.jsx("div",{className:"table-responsive",children:e.jsxs("table",{className:"simple-table",children:[e.jsx("thead",{children:e.jsxs("tr",{children:[e.jsx("th",{children:"Name"}),e.jsx("th",{children:"Dept"}),e.jsx("th",{children:"Joined"})]})}),e.jsx("tbody",{children:d?Array(5).fill(0).map((t,r)=>e.jsxs("tr",{children:[e.jsx("td",{children:e.jsx(x,{height:"20px"})}),e.jsx("td",{children:e.jsx(x,{height:"20px"})}),e.jsx("td",{children:e.jsx(x,{height:"20px"})})]},r)):f.length===0?e.jsx("tr",{children:e.jsx("td",{colSpan:"3",children:"No users yet"})}):f.map(t=>e.jsxs("tr",{children:[e.jsx("td",{style:{fontWeight:500},children:t.fullName||t.email||"N/A"}),e.jsx("td",{style:{color:"var(--text-secondary)"},children:t.department||"-"}),e.jsx("td",{style:{fontSize:"0.85rem"},children:(()=>{const r=t.timestamp||t.createdAt;if(r&&typeof r.toDate=="function")return b(r.toDate(),"dd MMM yyyy");if(r)try{return b(new Date(r),"dd MMM yyyy")}catch{return"-"}return"-"})()})]},t.id))})]})})]}),e.jsxs("div",{className:"card",children:[e.jsx("h3",{children:"Recent Feedback"}),e.jsx("div",{className:"table-responsive",children:e.jsxs("table",{className:"simple-table",children:[e.jsx("thead",{children:e.jsxs("tr",{children:[e.jsx("th",{children:"Dept"}),e.jsx("th",{children:"Rating"}),e.jsx("th",{children:"Date"})]})}),e.jsx("tbody",{children:d?Array(5).fill(0).map((t,r)=>e.jsxs("tr",{children:[e.jsx("td",{children:e.jsx(x,{height:"20px"})}),e.jsx("td",{children:e.jsx(x,{height:"20px"})}),e.jsx("td",{children:e.jsx(x,{height:"20px"})})]},r)):j.length===0?e.jsx("tr",{children:e.jsx("td",{colSpan:"3",children:"No feedback yet"})}):j.map(t=>e.jsxs("tr",{children:[e.jsx("td",{style:{fontWeight:500},children:t.department||"-"}),e.jsx("td",{children:e.jsx("div",{style:{display:"flex",gap:"2px"},children:[...Array(5)].map((r,a)=>e.jsx(k,{size:12,fill:a<t.rating?"#FFA600":"none",color:a<t.rating?"#FFA600":"#CBD5E1"},a))})}),e.jsx("td",{style:{fontSize:"0.85rem"},children:(()=>{const r=t.timestamp||t.createdAt;if(r&&typeof r.toDate=="function")return b(r.toDate(),"dd MMM");if(r)try{return b(new Date(r),"dd MMM")}catch{return"-"}return"-"})()})]},t.id))})]})})]})]})]}),e.jsx("style",{children:`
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
            `})]})};export{ne as default};
