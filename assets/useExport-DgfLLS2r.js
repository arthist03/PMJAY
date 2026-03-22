import{c as x}from"./icon-AMQit6jK.js";import{j as e}from"./index-Bd0WW0V5.js";import{b as g,g as f}from"./charts-DfZyhr68.js";import{X as u}from"./Layout-DdXz_6jo.js";import{r as v}from"./excel-VTUIx_NK.js";const y=x("ChevronLeft",[["path",{d:"m15 18-6-6 6-6",key:"1wnfg3"}]]);const j=x("ChevronRight",[["path",{d:"m9 18 6-6-6-6",key:"mthhwq"}]]);const R=x("Download",[["path",{d:"M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4",key:"ih7n3h"}],["polyline",{points:"7 10 12 15 17 10",key:"2ggqvy"}],["line",{x1:"12",x2:"12",y1:"15",y2:"3",key:"1vk2je"}]]),L=({columns:d,data:t,itemsPerPage:o=25})=>{const[n,r]=g.useState(1),l=Math.ceil(t.length/o),s=(n-1)*o,p=t.slice(s,s+o),c=()=>{r(a=>Math.max(a-1,1))},i=()=>{r(a=>Math.min(a+1,l))};return t.length===0?e.jsx("div",{className:"empty-state",children:e.jsx("p",{children:"No data found."})}):e.jsxs("div",{className:"data-table-container",children:[e.jsx("div",{className:"table-wrapper",children:e.jsxs("table",{className:"data-table",children:[e.jsx("thead",{children:e.jsx("tr",{children:d.map((a,m)=>e.jsx("th",{style:{width:a.width},children:a.header},m))})}),e.jsx("tbody",{children:p.map((a,m)=>e.jsx("tr",{children:d.map((h,b)=>e.jsx("td",{children:h.render?h.render(a,s+m):a[h.accessor]},b))},m))})]})}),e.jsxs("div",{className:"pagination",children:[e.jsxs("span",{className:"pagination-info",children:["Showing ",s+1,"-",Math.min(s+o,t.length)," of ",t.length]}),e.jsxs("div",{className:"pagination-controls",children:[e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:c,disabled:n===1,children:e.jsx(y,{size:16})}),e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:i,disabled:n===l,children:e.jsx(j,{size:16})})]})]}),e.jsx("style",{children:`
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
      `})]})},M=({isOpen:d,onClose:t,title:o,children:n})=>d?e.jsxs("div",{className:"modal-backdrop",onClick:t,children:[e.jsxs("div",{className:"modal-content",onClick:r=>r.stopPropagation(),children:[e.jsxs("div",{className:"modal-header",children:[e.jsx("h2",{className:"modal-title",children:o}),e.jsx("button",{className:"close-btn",onClick:t,children:e.jsx(u,{size:20})})]}),e.jsx("div",{className:"modal-body",children:n})]}),e.jsx("style",{children:`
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
          width: 100%;
          max-width: 500px;
          max-height: 90vh;
          overflow-y: auto;
          box-shadow: var(--shadow-md);
          animation: scaleIn 0.2s ease-out;
        }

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
      `})]}):null;var w=v();const k=f(w),D=()=>({exportToExcel:async(t,o)=>{const n=".xlsx",r=new k.Workbook,l=r.addWorksheet("data");t.length>0&&(l.columns=Object.keys(t[0]).map(a=>({header:a,key:a,width:20}))),t.forEach(a=>l.addRow(a));const s=await r.xlsx.writeBuffer(),p=new Blob([s],{type:"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"}),c=window.URL.createObjectURL(p),i=document.createElement("a");i.href=c,i.download=o+n,document.body.appendChild(i),i.click(),document.body.removeChild(i),window.URL.revokeObjectURL(c)}});export{R as D,M,L as a,D as u};
