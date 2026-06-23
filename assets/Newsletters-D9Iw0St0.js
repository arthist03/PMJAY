import{r as l,q as S,o as D,h as j,k as I,j as e,p as n,A as U,b as w,d as p,e as q,T as h,B as E}from"./index-yoFUiKUp.js";import{L as T,N as P,X as R}from"./Layout-CVJMi7Yh.js";import{c as x}from"./icon-CQYz03W6.js";import{P as F}from"./pen-Chj5Nw8H.js";import{T as O}from"./trash-2-4ZiTHoOC.js";const H=x("ExternalLink",[["path",{d:"M15 3h6v6",key:"1q9fwt"}],["path",{d:"M10 14 21 3",key:"gplh6r"}],["path",{d:"M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6",key:"a6xqqp"}]]);const B=x("Image",[["rect",{width:"18",height:"18",x:"3",y:"3",rx:"2",ry:"2",key:"1m3agn"}],["circle",{cx:"9",cy:"9",r:"2",key:"af1f0g"}],["path",{d:"m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21",key:"1xmnt7"}]]);const G=x("Plus",[["path",{d:"M5 12h14",key:"1ays0h"}],["path",{d:"M12 5v14",key:"s699le"}]]),K=()=>{const[u,k]=l.useState([]),[N,f]=l.useState(!0),[A,y]=l.useState(!1),[i,m]=l.useState(null),[a,g]=l.useState({title:"",summary:"",imageUrl:"",readMoreLink:"",category:"indian",isActive:!0});l.useEffect(()=>{const r=S(j(p,"newsletters"),D("createdAt","desc")),t=I(r,s=>{const b=s.docs.map(c=>({id:c.id,...c.data()}));k(b),f(!1)},s=>{console.error("Error fetching newsletters:",s),n.error("Failed to load newsletters"),f(!1)});return()=>t()},[]);const v=(r=null)=>{r?(g({title:r.title||"",summary:r.summary||"",imageUrl:r.imageUrl||"",readMoreLink:r.readMoreLink||"",category:r.category||"indian",isActive:r.isActive!==!1}),m(r.id)):(g({title:"",summary:"",imageUrl:"",readMoreLink:"",category:"indian",isActive:!0}),m(null)),y(!0)},d=()=>{y(!1),m(null)},o=r=>{const{name:t,value:s,type:b,checked:c}=r.target;g(M=>({...M,[t]:b==="checkbox"?c:s}))},z=async r=>{if(r.preventDefault(),!a.title||!a.summary||!a.imageUrl){n.error("Title, Summary, and Image URL are required");return}try{if(i){const t=w(p,"newsletters",i);await q(t,{...a,updatedAt:h.now()}),n.success("Newsletter updated successfully")}else await E(j(p,"newsletters"),{...a,createdAt:h.now(),updatedAt:h.now()}),n.success("Newsletter created successfully");d()}catch(t){console.error("Error saving newsletter:",t),n.error("Failed to save newsletter")}},C=async r=>{if(window.confirm("Are you sure you want to delete this newsletter?"))try{await U(w(p,"newsletters",r)),n.success("Newsletter deleted")}catch(t){console.error("Error deleting newsletter:",t),n.error("Failed to delete newsletter")}},L=r=>{if(!r)return"-";const t=r.toDate?r.toDate():new Date(r.seconds*1e3);return new Intl.DateTimeFormat("en-US",{month:"short",day:"numeric",year:"numeric"}).format(t)};return e.jsxs(T,{children:[e.jsxs("div",{className:"nl-header",children:[e.jsxs("div",{children:[e.jsx("h1",{children:"Newsletters"}),e.jsx("p",{style:{color:"var(--text-secondary)",marginTop:4},children:"Manage Inshorts-style news content for apps"})]}),e.jsxs("button",{className:"nl-primary-btn",onClick:()=>v(),children:[e.jsx(G,{size:18}),e.jsx("span",{children:"Add Newsletter"})]})]}),N?e.jsx("div",{style:{padding:"2rem",textAlign:"center",color:"var(--text-secondary)"},children:e.jsx("p",{children:"Loading newsletters..."})}):u.length===0?e.jsxs("div",{className:"nl-empty-state",children:[e.jsx(P,{size:48,style:{opacity:.3,marginBottom:16}}),e.jsx("h3",{children:"No newsletters yet"}),e.jsx("p",{children:'Click "Add Newsletter" to create your first premium news card.'})]}):e.jsx("div",{className:"nl-table-container",children:e.jsxs("table",{className:"nl-table",children:[e.jsx("thead",{children:e.jsxs("tr",{children:[e.jsx("th",{style:{width:"80px"},children:"Image"}),e.jsx("th",{children:"Newsletter Content"}),e.jsx("th",{style:{width:"120px"},children:"Section"}),e.jsx("th",{style:{width:"100px"},children:"Status"}),e.jsx("th",{style:{width:"120px"},children:"Date"}),e.jsx("th",{style:{width:"140px",textAlign:"right"},children:"Actions"})]})}),e.jsx("tbody",{children:u.map(r=>e.jsxs("tr",{className:r.isActive?"":"inactive",children:[e.jsx("td",{children:e.jsx("div",{className:"nl-table-img-wrapper",children:r.imageUrl?e.jsx("img",{src:r.imageUrl,alt:"thumbnail",className:"nl-table-img"}):e.jsx("div",{className:"nl-table-img-placeholder",children:e.jsx(B,{size:20})})})}),e.jsxs("td",{children:[e.jsx("div",{className:"nl-table-title",children:r.title}),e.jsx("div",{className:"nl-table-summary",children:r.summary})]}),e.jsx("td",{children:e.jsx("span",{className:`nl-category-tag ${r.category||"indian"}`,children:r.category==="indian"?"Indian":r.category==="global"?"Global":r.category==="tip"?"Tips":r.category==="startup"?"Startups":r.category||"Indian"})}),e.jsx("td",{children:e.jsx("span",{className:`nl-badge ${r.isActive?"active":"draft"}`,children:r.isActive?"Active":"Draft"})}),e.jsx("td",{children:e.jsx("span",{className:"nl-date",children:L(r.createdAt)})}),e.jsx("td",{children:e.jsxs("div",{className:"nl-table-actions",children:[r.readMoreLink&&e.jsx("a",{href:r.readMoreLink,target:"_blank",rel:"noopener noreferrer",className:"nl-action-btn link",title:"Open Link",children:e.jsx(H,{size:16})}),e.jsx("button",{onClick:()=>v(r),className:"nl-action-btn edit",title:"Edit",children:e.jsx(F,{size:16})}),e.jsx("button",{onClick:()=>C(r.id),className:"nl-action-btn delete",title:"Delete",children:e.jsx(O,{size:16})})]})})]},r.id))})]})}),A&&e.jsx("div",{className:"nl-modal-overlay",onClick:d,children:e.jsxs("div",{className:"nl-modal-content",onClick:r=>r.stopPropagation(),children:[e.jsxs("div",{className:"nl-modal-header",children:[e.jsx("h2",{children:i?"Edit Newsletter":"Add Newsletter"}),e.jsx("button",{className:"nl-icon-btn",onClick:d,children:e.jsx(R,{size:20})})]}),e.jsxs("form",{onSubmit:z,className:"nl-form",children:[e.jsxs("div",{className:"nl-form-group",children:[e.jsx("label",{children:"Title *"}),e.jsx("input",{type:"text",name:"title",value:a.title,onChange:o,placeholder:"e.g. New Scheme Launched",required:!0})]}),e.jsxs("div",{className:"nl-form-group",children:[e.jsx("label",{children:"Image URL * (Required for full-screen UI)"}),e.jsx("input",{type:"url",name:"imageUrl",value:a.imageUrl,onChange:o,placeholder:"https://example.com/image.jpg",required:!0}),a.imageUrl&&e.jsx("div",{className:"nl-img-preview",children:e.jsx("img",{src:a.imageUrl,alt:"Preview",onError:r=>r.target.style.display="none"})})]}),e.jsxs("div",{className:"nl-form-group",children:[e.jsx("label",{children:"Summary * (Short text for the card)"}),e.jsx("textarea",{name:"summary",value:a.summary,onChange:o,placeholder:"A brief summary of the news...",rows:"4",required:!0})]}),e.jsxs("div",{className:"nl-form-group",children:[e.jsx("label",{children:"Read More Link (Optional)"}),e.jsx("input",{type:"url",name:"readMoreLink",value:a.readMoreLink,onChange:o,placeholder:"https://example.com/full-article"})]}),e.jsxs("div",{className:"nl-form-group",children:[e.jsx("label",{children:"Section / Category *"}),e.jsxs("select",{name:"category",value:a.category||"indian",onChange:o,required:!0,children:[e.jsx("option",{value:"indian",children:"Indian Healthcare"}),e.jsx("option",{value:"global",children:"Global Healthcare"}),e.jsx("option",{value:"tip",children:"Health Tips"}),e.jsx("option",{value:"startup",children:"Startups & Research"})]})]}),e.jsx("div",{className:"nl-form-group nl-checkbox-group",children:e.jsxs("label",{className:"nl-checkbox-label",children:[e.jsx("input",{type:"checkbox",name:"isActive",checked:a.isActive,onChange:o}),e.jsx("span",{children:"Active (Visible in apps)"})]})}),e.jsxs("div",{className:"nl-modal-footer",children:[e.jsx("button",{type:"button",className:"nl-secondary-btn",onClick:d,children:"Cancel"}),e.jsx("button",{type:"submit",className:"nl-primary-btn",children:i?"Save Changes":"Create Newsletter"})]})]})]})}),e.jsx("style",{children:`
        .nl-header {
          display: flex; justify-content: space-between; align-items: center; margin-bottom: 2rem; flex-wrap: wrap; gap: 1rem;
        }
        .nl-header h1 { font-size: 1.5rem; margin: 0; }
        .nl-primary-btn {
          display: flex; align-items: center; gap: 0.5rem; background: var(--primary-blue); color: white;
          padding: 0.6rem 1.2rem; border-radius: 8px; border: none; font-weight: 600; cursor: pointer; transition: background 0.2s;
        }
        .nl-primary-btn:hover { background: #0056b3; }
        .nl-secondary-btn {
          padding: 0.6rem 1.2rem; border-radius: 8px; border: 1px solid var(--border-color); background: transparent;
          color: var(--text-main); font-weight: 600; cursor: pointer; transition: background 0.2s;
        }
        .nl-secondary-btn:hover { background: var(--sidebar-hover); }

        .nl-table-container {
          background: var(--bg-surface);
          border: 1px solid var(--border-color);
          border-radius: 12px;
          overflow: auto;
        }
        .nl-table {
          width: 100%;
          border-collapse: collapse;
          text-align: left;
        }
        .nl-table th {
          padding: 1rem;
          background: var(--sidebar-hover);
          color: var(--text-secondary);
          font-weight: 600;
          font-size: 0.85rem;
          border-bottom: 1px solid var(--border-color);
        }
        .nl-table td {
          padding: 1rem;
          border-bottom: 1px solid var(--border-color);
          vertical-align: top;
        }
        .nl-table tr:last-child td {
          border-bottom: none;
        }
        .nl-table tr:hover td {
          background: rgba(255, 255, 255, 0.02);
        }
        .nl-table tr.inactive td {
          opacity: 0.6;
        }
        
        .nl-table-img-wrapper {
          width: 60px;
          height: 60px;
          border-radius: 8px;
          overflow: hidden;
          background: #1e293b;
          border: 1px solid var(--border-color);
        }
        .nl-table-img {
          width: 100%;
          height: 100%;
          object-fit: cover;
        }
        .nl-table-img-placeholder {
          width: 100%;
          height: 100%;
          display: flex;
          align-items: center;
          justify-content: center;
          color: #475569;
        }
        
        .nl-table-title {
          font-size: 1.05rem;
          font-weight: 700;
          color: var(--text-main);
          margin-bottom: 0.25rem;
        }
        .nl-table-summary {
          font-size: 0.85rem;
          color: var(--text-secondary);
          display: -webkit-box;
          -webkit-line-clamp: 2;
          -webkit-box-orient: vertical;
          overflow: hidden;
        }
        
        .nl-badge { padding: 4px 8px; border-radius: 4px; font-size: 0.7rem; font-weight: 700; text-transform: uppercase; display: inline-block; }
        .nl-badge.active { background: rgba(16, 185, 129, 0.2); color: #10b981; border: 1px solid rgba(16, 185, 129, 0.3); }
        .nl-badge.draft { background: rgba(100, 116, 139, 0.2); color: #94a3b8; border: 1px solid rgba(100, 116, 139, 0.3); }
        
        .nl-date { font-size: 0.85rem; color: var(--text-secondary); white-space: nowrap; }

        .nl-table-actions { display: flex; gap: 0.5rem; justify-content: flex-end; }
        .nl-action-btn { background: var(--sidebar-hover); border: none; padding: 8px; border-radius: 6px; color: var(--text-secondary); cursor: pointer; transition: all 0.2s; display: inline-flex; align-items: center; justify-content: center; }
        .nl-action-btn:hover { background: var(--text-main); color: var(--bg-main); }
        .nl-action-btn.delete:hover { background: rgba(239, 68, 68, 0.1); color: #ef4444; border: 1px solid rgba(239, 68, 68, 0.2); }
        .nl-action-btn.link:hover { background: rgba(59, 130, 246, 0.1); color: #3b82f6; border: 1px solid rgba(59, 130, 246, 0.2); }

        .nl-empty-state { padding: 4rem 2rem; text-align: center; background: var(--bg-surface); border: 1px dashed var(--border-color); border-radius: 12px; }
        .nl-empty-state h3 { margin: 0 0 0.5rem; font-size: 1.2rem; }
        .nl-empty-state p { color: var(--text-secondary); margin: 0; }

        /* Modal Styles */
        .nl-modal-overlay { position: fixed; top: 0; left: 0; right: 0; bottom: 0; background: rgba(0,0,0,0.7); backdrop-filter: blur(4px); display: flex; align-items: center; justify-content: center; z-index: 1000; padding: 1rem; }
        .nl-modal-content { background: var(--bg-surface); width: 100%; max-width: 600px; border-radius: 16px; border: 1px solid var(--border-color); box-shadow: 0 20px 40px rgba(0,0,0,0.3); max-height: 90vh; overflow-y: auto; }
        .nl-modal-header { padding: 1.5rem; border-bottom: 1px solid var(--border-color); display: flex; justify-content: space-between; align-items: center; position: sticky; top: 0; background: var(--bg-surface); z-index: 10; }
        .nl-modal-header h2 { margin: 0; font-size: 1.25rem; }
        .nl-icon-btn { background: transparent; border: none; color: var(--text-secondary); cursor: pointer; padding: 4px; border-radius: 4px; }
        .nl-icon-btn:hover { background: var(--sidebar-hover); color: var(--text-main); }
        
        .nl-form { padding: 1.5rem; display: flex; flex-direction: column; gap: 1.2rem; }
        .nl-form-group { display: flex; flex-direction: column; gap: 0.5rem; }
        .nl-form-group label { font-size: 0.85rem; font-weight: 600; color: var(--text-secondary); }
        .nl-form-group input[type="text"], .nl-form-group input[type="url"], .nl-form-group textarea, .nl-form-group select {
          padding: 0.75rem; border-radius: 8px; border: 1px solid var(--border-color); background: var(--bg-main); color: var(--text-main); font-family: inherit; font-size: 0.95rem; transition: border-color 0.2s;
        }
        .nl-form-group input:focus, .nl-form-group textarea:focus, .nl-form-group select:focus { outline: none; border-color: var(--primary-blue); box-shadow: 0 0 0 2px rgba(37,99,235,0.2); }
        .nl-form-group textarea { resize: vertical; min-height: 100px; }
        
        .nl-img-preview { margin-top: 0.5rem; height: 120px; border-radius: 8px; overflow: hidden; border: 1px solid var(--border-color); }
        .nl-img-preview img { width: 100%; height: 100%; object-fit: cover; }
        
        .nl-checkbox-group { flex-direction: row; align-items: center; margin-top: 0.5rem; }
        .nl-checkbox-label { display: flex; align-items: center; gap: 0.5rem; cursor: pointer; color: var(--text-main) !important; font-size: 0.95rem !important; }
        .nl-checkbox-label input { width: 18px; height: 18px; cursor: pointer; }
        
        .nl-category-tag { padding: 4px 8px; border-radius: 4px; font-size: 0.7rem; font-weight: 700; text-transform: uppercase; display: inline-block; text-align: center; }
        .nl-category-tag.indian { background: rgba(255, 159, 10, 0.15); color: #ff9f0a; border: 1px solid rgba(255, 159, 10, 0.25); }
        .nl-category-tag.global { background: rgba(10, 132, 255, 0.15); color: #0a84ff; border: 1px solid rgba(10, 132, 255, 0.25); }
        .nl-category-tag.tip { background: rgba(48, 209, 88, 0.15); color: #30d158; border: 1px solid rgba(48, 209, 88, 0.25); }
        .nl-category-tag.startup { background: rgba(191, 90, 242, 0.15); color: #bf5af2; border: 1px solid rgba(191, 90, 242, 0.25); }
        
        .nl-modal-footer { margin-top: 1rem; padding-top: 1.5rem; border-top: 1px solid var(--border-color); display: flex; justify-content: flex-end; gap: 1rem; }
      `})]})};export{K as default};
