import{c as x}from"./icon-AMQit6jK.js";import{j as e}from"./index-BEiE9Lgx.js";import{b as f,g as u}from"./charts-DfZyhr68.js";import{X as v}from"./Layout-DpCOuskV.js";import{r as y}from"./excel-VTUIx_NK.js";const j=x("ChevronLeft",[["path",{d:"m15 18-6-6 6-6",key:"1wnfg3"}]]);const w=x("ChevronRight",[["path",{d:"m9 18 6-6-6-6",key:"mthhwq"}]]);const M=x("Download",[["path",{d:"M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4",key:"ih7n3h"}],["polyline",{points:"7 10 12 15 17 10",key:"2ggqvy"}],["line",{x1:"12",x2:"12",y1:"15",y2:"3",key:"1vk2je"}]]),D=({columns:c,data:a,itemsPerPage:o=25,rowClassName:l})=>{const[r,n]=f.useState(1),m=Math.ceil(a.length/o),s=(r-1)*o,h=a.slice(s,s+o),d=()=>{n(t=>Math.max(t-1,1))},i=()=>{n(t=>Math.min(t+1,m))};return a.length===0?e.jsx("div",{className:"empty-state",children:e.jsx("p",{children:"No data found."})}):e.jsxs("div",{className:"data-table-container",children:[e.jsx("div",{className:"table-wrapper",children:e.jsxs("table",{className:"data-table",children:[e.jsx("thead",{children:e.jsx("tr",{children:c.map((t,p)=>e.jsx("th",{style:{width:t.width},children:t.header},p))})}),e.jsx("tbody",{children:h.map((t,p)=>e.jsx("tr",{className:l?l(t):"",children:c.map((b,g)=>e.jsx("td",{children:b.render?b.render(t,s+p):t[b.accessor]},g))},p))})]})}),e.jsxs("div",{className:"pagination",children:[e.jsxs("span",{className:"pagination-info",children:["Showing ",s+1,"-",Math.min(s+o,a.length)," of ",a.length]}),e.jsxs("div",{className:"pagination-controls",children:[e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:d,disabled:r===1,children:e.jsx(j,{size:16})}),e.jsx("button",{className:"btn btn-secondary btn-sm",onClick:i,disabled:r===m,children:e.jsx(w,{size:16})})]})]}),e.jsx("style",{children:`
        .data-table-container {
          background: var(--bg-surface);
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
            background-color: var(--bg-surface-hover);
            font-weight: 600;
            color: var(--text-secondary);
            text-transform: uppercase;
            letter-spacing: 0.05em;
            font-size: 0.75rem;
        }

        .data-table tr:hover {
            background-color: var(--sidebar-hover);
        }

        .data-table tr.online-row {
            background-color: rgba(34, 197, 94, 0.1);
        }
        .data-table tr.online-row:hover {
            background-color: rgba(34, 197, 94, 0.15);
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
            background: var(--bg-surface);
            border-radius: var(--radius-lg);
        }
      `})]})},I=({isOpen:c,onClose:a,title:o,children:l,size:r})=>c?e.jsxs("div",{className:"modal-backdrop",onClick:a,children:[e.jsxs("div",{className:`modal-content ${r||"md"}`,onClick:n=>n.stopPropagation(),children:[e.jsxs("div",{className:"modal-header",children:[e.jsx("h2",{className:"modal-title",children:o}),e.jsx("button",{className:"close-btn",onClick:a,children:e.jsx(v,{size:20})})]}),e.jsx("div",{className:"modal-body",children:l})]}),e.jsx("style",{children:`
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
          background: var(--bg-surface);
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
          background-color: var(--sidebar-hover);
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
      `})]}):null;var k=y();const N=u(k),U=()=>({exportToExcel:async(a,o)=>{const l=".xlsx",r=new N.Workbook,n=r.addWorksheet("data");a.length>0&&(n.columns=Object.keys(a[0]).map(i=>({header:i,key:i,width:20}))),a.forEach(i=>n.addRow(i));const m=await r.xlsx.writeBuffer(),s=new Blob([m],{type:"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"}),h=window.URL.createObjectURL(s),d=document.createElement("a");d.href=h,d.download=o+l,document.body.appendChild(d),d.click(),document.body.removeChild(d),window.URL.revokeObjectURL(h)}});export{M as D,I as M,D as a,U as u};
