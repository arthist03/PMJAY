import{c as b}from"./icon-AMQit6jK.js";import{j as e}from"./index-HPVCnZkM.js";import{b as f,g as u}from"./charts-DfZyhr68.js";import{X as v}from"./Layout-Cd2hn7B3.js";import{r as y}from"./excel-VTUIx_NK.js";const w=b("ChevronLeft",[["path",{d:"m15 18-6-6 6-6",key:"1wnfg3"}]]);const j=b("ChevronRight",[["path",{d:"m9 18 6-6-6-6",key:"mthhwq"}]]);const L=b("Download",[["path",{d:"M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4",key:"ih7n3h"}],["polyline",{points:"7 10 12 15 17 10",key:"2ggqvy"}],["line",{x1:"12",x2:"12",y1:"15",y2:"3",key:"1vk2je"}]]),M=({columns:c,data:t,itemsPerPage:o=25,rowClassName:l})=>{const[n,r]=f.useState(1),m=Math.ceil(t.length/o),s=(n-1)*o,h=t.slice(s,s+o),d=()=>{r(a=>Math.max(a-1,1))},i=()=>{r(a=>Math.min(a+1,m))};return t.length===0?e.jsx("div",{className:"empty-state",children:e.jsx("p",{children:"No data found."})}):e.jsxs("div",{className:"data-table-container",children:[e.jsx("div",{className:"table-wrapper",children:e.jsxs("table",{className:"data-table",children:[e.jsx("thead",{children:e.jsx("tr",{children:c.map((a,p)=>e.jsx("th",{style:{width:a.width},children:a.header},p))})}),e.jsx("tbody",{children:h.map((a,p)=>e.jsx("tr",{className:l?l(a):"",children:c.map((x,g)=>e.jsx("td",{children:x.render?x.render(a,s+p):a[x.accessor]},g))},p))})]})}),e.jsxs("div",{className:"pagination",children:[e.jsxs("span",{className:"pagination-info",children:["Showing ",s+1,"-",Math.min(s+o,t.length)," of ",t.length]}),e.jsxs("div",{className:"pagination-controls",children:[e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:d,disabled:n===1,children:e.jsx(w,{size:16})}),e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:i,disabled:n===m,children:e.jsx(j,{size:16})})]})]}),e.jsx("style",{children:`
        .data-table-container {
          background: white;
          border-radius: var(--radius-lg);
          box-shadow: var(--shadow-sm);
          overflow: hidden;
        }

        .table-wrapper {
          overflow-x: auto;
        }

        .data-table {
          width: 100%;
          border-collapse: collapse;
          font-size: 0.875rem;
        }

        .data-table th, .data-table td {
            padding: var(--spacing-md);
            text-align: left;
            border-bottom: 1px solid var(--border-color);
        }

        .data-table th {
            background-color: #F8FAFC;
            font-weight: 600;
            color: var(--text-secondary);
            text-transform: uppercase;
            letter-spacing: 0.05em;
            font-size: 0.75rem;
        }

        .data-table tr:hover {
            background-color: #F1F5F9;
        }

        .data-table tr.online-row {
            background-color: #ecfdf5; /* light green */
        }
        .data-table tr.online-row:hover {
            background-color: #d1fae5;
        }

        .pagination {
            display: flex;
            justify-content: space-between;
            align-items: center;
            padding: var(--spacing-md);
            border-top: 1px solid var(--border-color);
        }

        .pagination-info {
            font-size: 0.875rem;
            color: var(--text-secondary);
        }

        .pagination-controls {
            display: gap;
            gap: var(--spacing-sm);
        }

        .btn-sm {
            padding: 0.25rem 0.5rem;
        }
        
        .empty-state {
            padding: var(--spacing-xl);
            text-align: center;
            color: var(--text-secondary);
            background: white;
            border-radius: var(--radius-lg);
        }
      `})]})},D=({isOpen:c,onClose:t,title:o,children:l,size:n})=>c?e.jsxs("div",{className:"modal-backdrop",onClick:t,children:[e.jsxs("div",{className:`modal-content ${n||"md"}`,onClick:r=>r.stopPropagation(),children:[e.jsxs("div",{className:"modal-header",children:[e.jsx("h2",{className:"modal-title",children:o}),e.jsx("button",{className:"close-btn",onClick:t,children:e.jsx(v,{size:20})})]}),e.jsx("div",{className:"modal-body",children:l})]}),e.jsx("style",{children:`
        .modal-backdrop {
          position: fixed;
          top: 0;
          left: 0;
          right: 0;
          bottom: 0;
          background-color: rgba(0, 0, 0, 0.5);
          backdrop-filter: blur(4px);
          display: flex;
          align-items: center;
          justify-content: center;
          z-index: 2000;
          animation: fadeIn 0.2s ease-out;
        }

        .modal-content {
          background: white;
          border-radius: var(--radius-lg);
          width: 95%;
          max-width: var(--modal-width, 500px);
          max-height: 90vh;
          overflow-y: auto;
          box-shadow: var(--shadow-md);
          animation: scaleIn 0.2s ease-out;
        }

        .modal-content.sm { --modal-width: 400px; }
        .modal-content.md { --modal-width: 600px; }
        .modal-content.lg { --modal-width: 850px; }
        .modal-content.xl { --modal-width: 1100px; }

        .modal-header {
          display: flex;
          align-items: center;
          justify-content: space-between;
          padding: var(--spacing-lg);
          border-bottom: 1px solid var(--border-color);
        }

        .modal-title {
          font-size: 1.25rem;
          font-weight: 700;
          margin: 0;
        }

        .close-btn {
          background: none;
          border: none;
          color: var(--text-secondary);
          padding: 4px;
          border-radius: 4px;
          display: flex;
          align-items: center;
          justify-content: center;
        }

        .close-btn:hover {
          background-color: #F1F5F9;
          color: var(--text-main);
        }

        .modal-body {
          padding: var(--spacing-lg);
        }

        @keyframes fadeIn {
          from { opacity: 0; }
          to { opacity: 1; }
        }

        @keyframes scaleIn {
          from { transform: scale(0.95); opacity: 0; }
          to { transform: scale(1); opacity: 1; }
        }
      `})]}):null;var k=y();const N=u(k),I=()=>({exportToExcel:async(t,o)=>{const l=".xlsx",n=new N.Workbook,r=n.addWorksheet("data");t.length>0&&(r.columns=Object.keys(t[0]).map(i=>({header:i,key:i,width:20}))),t.forEach(i=>r.addRow(i));const m=await n.xlsx.writeBuffer(),s=new Blob([m],{type:"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"}),h=window.URL.createObjectURL(s),d=document.createElement("a");d.href=h,d.download=o+l,document.body.appendChild(d),d.click(),document.body.removeChild(d),window.URL.revokeObjectURL(h)}});export{L as D,D as M,M as a,I as u};
