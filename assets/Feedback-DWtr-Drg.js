import{j as e}from"./index-CQBpCtaF.js";import{b as f}from"./charts-DfZyhr68.js";import{L as _}from"./Layout-Cv04MoVA.js";import{D as Z,a as $,M as H,u as J}from"./useExport-DoCjhpf1.js";import{S as M}from"./star-u8dO87CA.js";import{u as V}from"./useFirestore-DnAgtgzV.js";import{t as k,m as R,a as z,s as q,f as b}from"./format-DkB8xYvv.js";import{S as G}from"./search-Br_ZoLhK.js";import{c as U}from"./icon-AMQit6jK.js";import"./firebase-Bl7PDDMX.js";import"./excel-VTUIx_NK.js";const K=U("Calendar",[["path",{d:"M8 2v4",key:"1cmpym"}],["path",{d:"M16 2v4",key:"4m81vk"}],["rect",{width:"18",height:"18",x:"3",y:"4",rx:"2",key:"1hopcy"}],["path",{d:"M3 10h18",key:"8toen8"}]]);const Q=U("Filter",[["polygon",{points:"22 3 2 3 10 12.46 10 19 14 21 14 12.46 22 3",key:"1yg77f"}]]);function X(r){const a=k(r);return a.setHours(23,59,59,999),a}function ee(r,a){const n=+k(r),[s,i]=[+k(a.start),+k(a.end)].sort((d,m)=>d-m);return n>=s&&n<=i}function T(r,a){const s=se(r);let i;if(s.date){const l=ne(s.date,2);i=ie(l.restDateString,l.year)}if(!i||isNaN(i.getTime()))return new Date(NaN);const d=i.getTime();let m=0,p;if(s.time&&(m=oe(s.time),isNaN(m)))return new Date(NaN);if(s.timezone){if(p=de(s.timezone),isNaN(p))return new Date(NaN)}else{const l=new Date(d+m),u=new Date(0);return u.setFullYear(l.getUTCFullYear(),l.getUTCMonth(),l.getUTCDate()),u.setHours(l.getUTCHours(),l.getUTCMinutes(),l.getUTCSeconds(),l.getUTCMilliseconds()),u}return new Date(d+m+p)}const w={dateTimeDelimiter:/[T ]/,timeZoneDelimiter:/[Z ]/i,timezone:/([Z+-].*)$/},te=/^-?(?:(\d{3})|(\d{2})(?:-?(\d{2}))?|W(\d{2})(?:-?(\d{1}))?|)$/,ae=/^(\d{2}(?:[.,]\d*)?)(?::?(\d{2}(?:[.,]\d*)?))?(?::?(\d{2}(?:[.,]\d*)?))?$/,re=/^([+-])(\d{2})(?::?(\d{2}))?$/;function se(r){const a={},n=r.split(w.dateTimeDelimiter);let s;if(n.length>2)return a;if(/:/.test(n[0])?s=n[0]:(a.date=n[0],s=n[1],w.timeZoneDelimiter.test(a.date)&&(a.date=r.split(w.timeZoneDelimiter)[0],s=r.substr(a.date.length,r.length))),s){const i=w.timezone.exec(s);i?(a.time=s.replace(i[1],""),a.timezone=i[1]):a.time=s}return a}function ne(r,a){const n=new RegExp("^(?:(\\d{4}|[+-]\\d{"+(4+a)+"})|(\\d{2}|[+-]\\d{"+(2+a)+"})$)"),s=r.match(n);if(!s)return{year:NaN,restDateString:""};const i=s[1]?parseInt(s[1]):null,d=s[2]?parseInt(s[2]):null;return{year:d===null?i:d*100,restDateString:r.slice((s[1]||s[2]).length)}}function ie(r,a){if(a===null)return new Date(NaN);const n=r.match(te);if(!n)return new Date(NaN);const s=!!n[4],i=y(n[1]),d=y(n[2])-1,m=y(n[3]),p=y(n[4]),l=y(n[5])-1;if(s)return ue(a,p,l)?ce(a,p,l):new Date(NaN);{const u=new Date(0);return!me(a,d,m)||!pe(a,i)?new Date(NaN):(u.setUTCFullYear(a,d,Math.max(i,m)),u)}}function y(r){return r?parseInt(r):1}function oe(r){const a=r.match(ae);if(!a)return NaN;const n=F(a[1]),s=F(a[2]),i=F(a[3]);return ge(n,s,i)?n*R+s*z+i*1e3:NaN}function F(r){return r&&parseFloat(r.replace(",","."))||0}function de(r){if(r==="Z")return 0;const a=r.match(re);if(!a)return 0;const n=a[1]==="+"?-1:1,s=parseInt(a[2]),i=a[3]&&parseInt(a[3])||0;return fe(s,i)?n*(s*R+i*z):NaN}function ce(r,a,n){const s=new Date(0);s.setUTCFullYear(r,0,4);const i=s.getUTCDay()||7,d=(a-1)*7+n+1-i;return s.setUTCDate(s.getUTCDate()+d),s}const le=[31,null,31,30,31,30,31,31,30,31,30,31];function O(r){return r%400===0||r%4===0&&r%100!==0}function me(r,a,n){return a>=0&&a<=11&&n>=1&&n<=(le[a]||(O(r)?29:28))}function pe(r,a){return a>=1&&a<=(O(r)?366:365)}function ue(r,a,n){return a>=1&&a<=53&&n>=0&&n<=6}function ge(r,a,n){return r===24?a===0&&n===0:n>=0&&n<60&&a>=0&&a<60&&r>=0&&r<25}function fe(r,a){return a>=0&&a<=59}const v=({rating:r,max:a=5,size:n=16})=>e.jsxs("div",{className:"star-rating",children:[[...Array(a)].map((s,i)=>e.jsx(M,{size:n,fill:i<Math.round(r)?"#FFA600":"none",color:i<Math.round(r)?"#FFA600":"#CBD5E1"},i)),e.jsx("style",{children:`
                .star-rating {
                  display: flex;
                  gap: 2px;
                }
              `})]}),Fe=()=>{const{data:r,loading:a}=V("feedback"),{exportToExcel:n}=J(),[s,i]=f.useState(""),[d,m]=f.useState(""),[p,l]=f.useState(""),[u,I]=f.useState(""),[D,E]=f.useState(""),[c,P]=f.useState(null),[Y,C]=f.useState(!1),A=f.useMemo(()=>{if(!r||r.length===0)return{total:0,avg:0,common:"-"};const t=r.length,h=(r.reduce((x,j)=>x+(Number(j.rating)||0),0)/t).toFixed(1),g={};r.forEach(x=>{const j=Math.round(Number(x.rating)||0);g[j]=(g[j]||0)+1});const N=Object.entries(g).sort((x,j)=>j[1]-x[1])[0]?.[0]||"-";return{total:t,avg:h,common:Number(N)}},[r]),L=f.useMemo(()=>r?[...new Set(r.map(t=>t.department).filter(Boolean))]:[],[r]),S=f.useMemo(()=>r?r.filter(t=>{const o=(t.department||"").toLowerCase().includes(s.toLowerCase())||(t.improvement||"").toLowerCase().includes(s.toLowerCase())||(t.additionalFeedback||"").toLowerCase().includes(s.toLowerCase()),h=d?t.department===d:!0,g=p?Math.round(Number(t.rating))===Number(p):!0;let N=!0;if(u&&D)if(t.createdAt&&typeof t.createdAt.toDate=="function"){const x=t.createdAt.toDate();N=ee(x,{start:q(T(u)),end:X(T(D))})}else N=!1;return o&&h&&g&&N}):[],[r,s,d,p,u,D]),B=async()=>{const t=S.map(o=>{let h="-";const g=o.timestamp||o.createdAt;if(g)if(typeof g.toDate=="function")h=b(g.toDate(),"dd MMM yyyy, h:mm a");else try{h=b(new Date(g),"dd MMM yyyy, h:mm a")}catch{}return{Date:h,Department:o.department||"-",Position:o.position||"-","Ease of Use":o.easeOfUseRating?Number(o.easeOfUseRating).toFixed(1):"-","Data Accuracy":o.dataAccuracyRating?Number(o.dataAccuracyRating).toFixed(1):"-","App Speed":o.appSpeedRating?Number(o.appSpeedRating).toFixed(1):"-","Overall Rating":o.rating?Number(o.rating).toFixed(1):"-","Improvement Suggested":o.improvementText||o.improvement||"-","Additional Feedback":o.additionalFeedback||"-"}});await n(t,`MediPackages_Feedback_${b(new Date,"yyyy-MM-dd")}`)},W=[{header:"#",width:"50px",render:(t,o)=>o+1},{header:"Date",accessor:"timestamp",render:t=>{const o=t.timestamp||t.createdAt;if(o&&typeof o.toDate=="function")return b(o.toDate(),"dd MMM, h:mm a");if(o)try{return b(new Date(o),"dd MMM, h:mm a")}catch{return"-"}return"-"}},{header:"Department",accessor:"department",render:t=>t.department||"-"},{header:"Position",accessor:"position",render:t=>t.position||"-"},{header:"Ease of Use",accessor:"easeOfUseRating",render:t=>t.easeOfUseRating?e.jsx(v,{rating:t.easeOfUseRating}):"-"},{header:"Data Accuracy",accessor:"dataAccuracyRating",render:t=>t.dataAccuracyRating?e.jsx(v,{rating:t.dataAccuracyRating}):"-"},{header:"App Speed",accessor:"appSpeedRating",render:t=>t.appSpeedRating?e.jsx(v,{rating:t.appSpeedRating}):"-"},{header:"What to Improve",accessor:"improvementText",render:t=>e.jsx("span",{title:t.improvementText||t.improvement,children:(t.improvementText||t.improvement)&&(t.improvementText||t.improvement).length>25?(t.improvementText||t.improvement).substring(0,25)+"...":t.improvementText||t.improvement||"-"})},{header:"Action",width:"80px",render:t=>e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:()=>{P(t),C(!0)},children:"View"})}];return e.jsxs(e.Fragment,{children:[e.jsxs(_,{children:[e.jsxs("div",{className:"page-header",children:[e.jsxs("div",{className:"header-title",children:[e.jsx("h1",{children:"Feedback Center"}),e.jsx("p",{className:"subtitle",children:"Insights from your users"})]}),e.jsxs("button",{className:"btn btn-export",onClick:B,children:[e.jsx(Z,{size:18}),e.jsx("span",{children:"Export Report"})]})]}),e.jsxs("div",{className:"feedback-stats",children:[e.jsxs("div",{className:"stat-card blue-gradient",children:[e.jsx("div",{className:"stat-icon-wrapper",children:e.jsx("span",{className:"stat-icon",children:"💬"})}),e.jsxs("div",{className:"stat-content",children:[e.jsx("div",{className:"stat-value",children:A.total}),e.jsx("div",{className:"stat-label",children:"Total Responses"})]})]}),e.jsxs("div",{className:"stat-card orange-gradient",children:[e.jsx("div",{className:"stat-icon-wrapper",children:e.jsx("span",{className:"stat-icon",children:"⭐"})}),e.jsxs("div",{className:"stat-content",children:[e.jsx("div",{className:"stat-value flex-center",children:A.avg}),e.jsx("div",{className:"stat-label",children:"Average Rating"})]})]}),e.jsxs("div",{className:"stat-card green-gradient",children:[e.jsx("div",{className:"stat-icon-wrapper",children:e.jsx("span",{className:"stat-icon",children:"🏆"})}),e.jsxs("div",{className:"stat-content",children:[e.jsxs("div",{className:"stat-value",children:[A.common," Stars"]}),e.jsx("div",{className:"stat-label",children:"Most Common"})]})]})]}),e.jsxs("div",{className:"toolbar-container",children:[e.jsxs("div",{className:"search-box-modern",children:[e.jsx(G,{size:20,className:"search-icon"}),e.jsx("input",{type:"text",placeholder:"Search by department, feedback...",value:s,onChange:t=>i(t.target.value)})]}),e.jsxs("div",{className:"filters-modern",children:[e.jsxs("div",{className:"filter-group",children:[e.jsx(Q,{size:16,className:"filter-icon"}),e.jsxs("select",{value:d,onChange:t=>m(t.target.value),children:[e.jsx("option",{value:"",children:"All Departments"}),L.map(t=>e.jsx("option",{value:t,children:t},t))]})]}),e.jsxs("div",{className:"filter-group",children:[e.jsx(M,{size:16,className:"filter-icon"}),e.jsxs("select",{value:p,onChange:t=>l(t.target.value),children:[e.jsx("option",{value:"",children:"All Ratings"}),[5,4,3,2,1].map(t=>e.jsxs("option",{value:t,children:[t," Stars"]},t))]})]}),e.jsxs("div",{className:"date-filter-modern",children:[e.jsx(K,{size:16,className:"filter-icon"}),e.jsx("input",{type:"date",value:u,onChange:t=>I(t.target.value)}),e.jsx("span",{className:"date-separator",children:"to"}),e.jsx("input",{type:"date",value:D,onChange:t=>E(t.target.value)})]})]})]}),e.jsxs("div",{className:"table-card",children:[e.jsx($,{columns:W,data:S}),a&&e.jsxs("div",{className:"loading-state",children:[e.jsx("div",{className:"spinner"})," Loading feedback..."]})]}),e.jsx(H,{isOpen:Y,onClose:()=>C(!1),title:"Feedback Details",children:c&&e.jsxs("div",{className:"feedback-detail",children:[e.jsxs("div",{className:"rating-hero",children:[e.jsx("div",{className:"hero-stars",children:e.jsx(v,{rating:c.rating})}),e.jsxs("div",{className:"hero-score",children:[c.rating,".0"]})]}),e.jsxs("div",{className:"detail-grid",children:[e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Department"}),e.jsx("p",{className:"detail-value",children:c.department||"-"})]}),e.jsxs("div",{className:"detail-item",children:[e.jsx("label",{children:"Position"}),e.jsx("p",{className:"detail-value",children:c.position||"-"})]}),e.jsxs("div",{className:"detail-item full-width",children:[e.jsx("label",{children:"Date Submitted"}),e.jsx("p",{className:"detail-value",children:(()=>{const t=c.timestamp||c.createdAt;if(t&&typeof t.toDate=="function")return b(t.toDate(),"PPPP 'at' p");if(t)try{return b(new Date(t),"PPPP 'at' p")}catch{return"-"}return"-"})()})]})]}),e.jsxs("div",{className:"feedback-section",children:[e.jsx("label",{children:"Detailed Ratings Breakdown"}),e.jsxs("div",{className:"ratings-breakdown-box",children:[e.jsxs("div",{className:"rating-row",children:[e.jsx("span",{className:"rating-label",children:"Ease of Use"}),c.easeOfUseRating?e.jsx(v,{rating:c.easeOfUseRating}):"N/A"]}),e.jsxs("div",{className:"rating-row",children:[e.jsx("span",{className:"rating-label",children:"Data Accuracy"}),c.dataAccuracyRating?e.jsx(v,{rating:c.dataAccuracyRating}):"N/A"]}),e.jsxs("div",{className:"rating-row",children:[e.jsx("span",{className:"rating-label",children:"App Speed"}),c.appSpeedRating?e.jsx(v,{rating:c.appSpeedRating}):"N/A"]})]})]}),e.jsxs("div",{className:"feedback-section",children:[e.jsx("label",{children:"Area for Improvement"}),e.jsx("div",{className:"feedback-box warning",children:c.improvementText||c.improvement||"No comments provided."})]}),e.jsxs("div",{className:"feedback-section",children:[e.jsx("label",{children:"Additional Comments"}),e.jsx("div",{className:"feedback-box info",children:c.additionalFeedback||"No additional comments."})]})]})})]}),e.jsx("style",{children:`
                .page-header {
                    display: flex;
                    justify-content: space-between;
                    align-items: flex-end;
                    margin-bottom: 2rem;
                }

                .header-title h1 {
                    font-size: 2rem;
                    color: var(--text-main);
                    margin-bottom: 0.25rem;
                }

                .subtitle {
                    color: var(--text-secondary);
                    font-size: 1rem;
                }

                .btn-export {
                    display: flex;
                    align-items: center;
                    gap: 0.5rem;
                    background-color: var(--bg-surface);
                    border: 1px solid var(--border-color);
                    padding: 0.75rem 1.25rem;
                    border-radius: 50px;
                    color: var(--text-main);
                    font-weight: 600;
                    box-shadow: var(--shadow-sm);
                    transition: all 0.2s;
                }

                .btn-export:hover {
                    transform: translateY(-2px);
                    box-shadow: var(--shadow-md);
                    border-color: var(--primary-blue);
                    color: var(--primary-blue);
                }

                /* Stats Cards */
                .feedback-stats {
                    display: grid;
                    grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
                    gap: 1.5rem;
                    margin-bottom: 2rem;
                }

                .stat-card {
                    background: var(--bg-surface);
                    border-radius: 20px;
                    padding: 1.5rem;
                    display: flex;
                    align-items: center;
                    gap: 1.5rem;
                    box-shadow: var(--shadow-sm);
                    transition: transform 0.3s ease;
                    position: relative;
                    overflow: hidden;
                }

                .stat-card:hover {
                    transform: translateY(-5px);
                    box-shadow: var(--shadow-md);
                }

                .stat-card::before {
                    content: '';
                    position: absolute;
                    top: 0;
                    left: 0;
                    width: 100%;
                    height: 4px;
                }

                .blue-gradient::before { background: linear-gradient(90deg, #0080FF, #60A5FA); }
                .orange-gradient::before { background: linear-gradient(90deg, #FFA600, #FCD34D); }
                .green-gradient::before { background: linear-gradient(90deg, #009C46, #4ADE80); }

                .stat-icon-wrapper {
                    width: 60px;
                    height: 60px;
                    border-radius: 16px;
                    display: flex;
                    align-items: center;
                    justify-content: center;
                    background: var(--bg-surface-hover);
                    font-size: 1.75rem;
                }

                .stat-content {
                    flex: 1;
                }

                .stat-value {
                    font-size: 2rem;
                    font-weight: 800;
                    color: var(--text-main);
                    line-height: 1;
                    margin-bottom: 0.25rem;
                }

                .stat-label {
                    color: var(--text-secondary);
                    font-size: 0.875rem;
                    font-weight: 500;
                }

                /* Toolbar */
                .toolbar-container {
                    background: var(--bg-surface);
                    padding: 1rem;
                    border-radius: 16px;
                    box-shadow: var(--shadow-sm);
                    margin-bottom: 1.5rem;
                    display: flex;
                    flex-wrap: wrap;
                    gap: 1rem;
                    align-items: center;
                }

                .search-box-modern {
                    flex: 1;
                    min-width: 250px;
                    position: relative;
                    background: var(--bg-surface-hover);
                    border-radius: 12px;
                    transition: all 0.2s;
                }

                .search-box-modern:focus-within {
                    background: var(--bg-surface);
                    box-shadow: 0 0 0 2px var(--primary-blue);
                }

                .search-box-modern .search-icon {
                    position: absolute;
                    left: 12px;
                    top: 50%;
                    transform: translateY(-50%);
                    color: #94A3B8;
                }

                .search-box-modern input {
                    width: 100%;
                    padding: 0.75rem 0.75rem 0.75rem 2.75rem;
                    border: none;
                    background: transparent;
                    font-size: 0.95rem;
                    color: var(--text-main);
                    outline: none;
                }

                .filters-modern {
                    display: flex;
                    gap: 0.75rem;
                    flex-wrap: wrap;
                }

                .filter-group, .date-filter-modern {
                    display: flex;
                    align-items: center;
                    background: var(--bg-surface-hover);
                    border: 1px solid var(--border-color);
                    border-radius: 10px;
                    padding: 0 0.75rem;
                    height: 48px;
                }

                .filter-group:hover, .date-filter-modern:focus-within {
                    border-color: var(--primary-blue);
                    background: var(--sidebar-hover);
                }

                .filter-icon {
                    color: #94A3B8;
                    margin-right: 0.5rem;
                }

                .filter-group select {
                    background: transparent;
                    border: none;
                    font-size: 0.9rem;
                    color: var(--text-main);
                    font-weight: 500;
                    outline: none;
                    cursor: pointer;
                    padding-right: 1.5rem; /* For custom arrow if needed */
                }

                .date-filter-modern input {
                    background: transparent;
                    border: none;
                    color: var(--text-main);
                    font-family: inherit;
                    font-size: 0.9rem;
                    outline: none;
                    width: 110px;
                }

                .date-separator {
                    color: #94A3B8;
                    margin: 0 0.5rem;
                    font-size: 0.85rem;
                    font-weight: 600;
                }

                /* Table Card */
                .table-card {
                    background: var(--bg-surface);
                    border-radius: 20px;
                    box-shadow: var(--shadow-sm);
                    overflow: hidden;
                    padding: 0.5rem;
                }

                .loading-state {
                    display: flex;
                    align-items: center;
                    justify-content: center;
                    gap: 1rem;
                    padding: 2rem;
                    color: var(--text-secondary);
                }

                /* Modal Details */
                .feedback-detail {
                    padding: 0.5rem;
                }

                .rating-hero {
                    display: flex;
                    flex-direction: column;
                    align-items: center;
                    margin-bottom: 2rem;
                    background: rgba(245, 158, 11, 0.1);
                    padding: 1.5rem;
                    border-radius: 16px;
                    border: 1px solid rgba(245, 158, 11, 0.3);
                }

                .hero-stars {
                    transform: scale(1.5);
                    margin-bottom: 0.5rem;
                }

                .hero-score {
                    font-size: 2.5rem;
                    font-weight: 800;
                    color: #B45309;
                }

                .detail-grid {
                    display: grid;
                    grid-template-columns: 1fr 1fr;
                    gap: 1rem;
                    margin-bottom: 1.5rem;
                }

                .detail-item {
                    background: var(--bg-surface-hover);
                    padding: 1rem;
                    border-radius: 12px;
                }

                .detail-item.full-width {
                    grid-column: span 2;
                }

                .detail-item label {
                    display: block;
                    font-size: 0.75rem;
                    text-transform: uppercase;
                    color: #94A3B8;
                    font-weight: 700;
                    margin-bottom: 0.25rem;
                }

                .detail-value {
                    font-size: 1.1rem;
                    font-weight: 600;
                    color: var(--text-main);
                }

                .feedback-section {
                    margin-bottom: 1.5rem;
                }

                .feedback-section label {
                    display: block;
                    font-size: 0.9rem;
                    font-weight: 700;
                    margin-bottom: 0.5rem;
                    color: var(--text-main);
                }

                .feedback-box {
                    padding: 1.25rem;
                    border-radius: 12px;
                    line-height: 1.6;
                    font-size: 1rem;
                }

                .feedback-box.warning {
                    background-color: rgba(239, 68, 68, 0.1);
                    border: 1px solid rgba(239, 68, 68, 0.3);
                    color: #FCA5A5;
                }

                .feedback-box.info {
                    background-color: rgba(59, 130, 246, 0.1);
                    border: 1px solid rgba(59, 130, 246, 0.3);
                    color: #93C5FD;
                }

                .ratings-breakdown-box {
                    background: var(--bg-surface-hover);
                    padding: 1.25rem;
                    border-radius: 12px;
                    border: 1px solid var(--border-color);
                    display: flex;
                    flex-direction: column;
                    gap: 0.75rem;
                }

                .rating-row {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    border-bottom: 1px dashed #CBD5E1;
                    padding-bottom: 0.5rem;
                }

                .rating-row:last-child {
                    border-bottom: none;
                    padding-bottom: 0;
                }

                .rating-label {
                    font-weight: 600;
                    color: #334155;
                }
            `})]})};export{Fe as default};
