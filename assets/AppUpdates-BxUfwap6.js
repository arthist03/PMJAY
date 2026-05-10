import{d as k,n as d,j as e,s as J}from"./index-DygVkkt1.js";import{b as n}from"./charts-DfZyhr68.js";import{d as M,c as Q,r as W,n as ee,t as re,v as ae,x as se,y as te}from"./firebase-Bl7PDDMX.js";import{L,S as D,U as ie}from"./Layout-BwXvMNdT.js";import{c as h}from"./icon-AMQit6jK.js";import{S as oe}from"./search-Br_ZoLhK.js";import{C as ne}from"./check-circle-8z23xTfA.js";const O=h("Apple",[["path",{d:"M12 20.94c1.5 0 2.75 1.06 4 1.06 3 0 6-8 6-12.22A4.91 4.91 0 0 0 17 5c-2.22 0-4 1.44-5 2-1-.56-2.78-2-5-2a4.9 4.9 0 0 0-5 4.78C2 14 5 22 8 22c1.25 0 2.5-1.06 4-1.06Z",key:"3s7exb"}],["path",{d:"M10 2c1 .5 2 2 2 5",key:"fcco2y"}]]);const de=h("Box",[["path",{d:"M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16Z",key:"hh9hay"}],["path",{d:"m3.3 7 8.7 5 8.7-5",key:"g66t2b"}],["path",{d:"M12 22V12",key:"d0xqtd"}]]);const w=h("Info",[["circle",{cx:"12",cy:"12",r:"10",key:"1mglay"}],["path",{d:"M12 16v-4",key:"1dtifu"}],["path",{d:"M12 8h.01",key:"e9boi3"}]]);const le=h("Link",[["path",{d:"M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71",key:"1cjeqo"}],["path",{d:"M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71",key:"19qd67"}]]);const ce=h("Save",[["path",{d:"M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z",key:"1owoqh"}],["polyline",{points:"17 21 17 13 7 13 7 21",key:"1md35c"}],["polyline",{points:"7 3 7 8 15 8",key:"8nz8an"}]]);const pe=h("ShieldAlert",[["path",{d:"M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10",key:"1irkt0"}],["path",{d:"M12 8v4",key:"1got3b"}],["path",{d:"M12 16h.01",key:"1drbdi"}]]);const me=h("UploadCloud",[["path",{d:"M4 14.899A7 7 0 1 1 15.71 8h1.79a4.5 4.5 0 0 1 2.5 8.242",key:"1pljnt"}],["path",{d:"M12 12v9",key:"192myk"}],["path",{d:"m16 16-4-4-4 4",key:"119tzi"}]]),je=()=>{const[P,T]=n.useState(!0),[b,F]=n.useState(!1),[z,S]=n.useState(0),[i,A]=n.useState("android"),[f,B]=n.useState([]),[c,_]=n.useState("all"),[p,v]=n.useState([]),[j,R]=n.useState(""),[r,m]=n.useState({android_version:"",android_url:"",android_text:"",android_force_update:!1,android_release_notes:"",ios_version:"",ios_url:"",ios_text:"",ios_force_update:!1,ios_release_notes:"",target_mode:"all",target_user_ids:[]}),[l,C]=n.useState(null);n.useEffect(()=>{I(),K()},[]);const I=async()=>{try{const a=M(k,"app_config","deploy_config"),t=await Q(a);if(t.exists()){const s=t.data();m(u=>({...u,android_version:s.android_version||"",android_url:s.android_url||s.apk_url||"",android_text:s.android_text||"",android_force_update:s.android_force_update??s.force_update??!1,android_release_notes:s.android_release_notes||s.release_notes||"",ios_version:s.ios_version||"",ios_url:s.ios_url||"",ios_text:s.ios_text||"",ios_force_update:s.ios_force_update??!1,ios_release_notes:s.ios_release_notes||"",target_mode:s.target_mode||"all",target_user_ids:s.target_user_ids||[],updated_at:s.updated_at||null})),_(s.target_mode||"all"),v(s.target_user_ids||[])}}catch(a){console.error("Error fetching config:",a),d.error("Failed to load configuration")}finally{T(!1)}},K=async()=>{try{const t=(await W(ee(k,"users"))).docs.map(s=>({id:s.id,...s.data()})).filter(s=>s.isActive!==!1&&s.role!=="super_admin");B(t)}catch(a){console.error("Error fetching users:",a)}},U=n.useMemo(()=>{if(!j.trim())return f;const a=j.toLowerCase();return f.filter(t=>(t.fullName||"").toLowerCase().includes(a)||(t.email||"").toLowerCase().includes(a)||(t.department||"").toLowerCase().includes(a))},[f,j]),q=a=>{v(t=>t.includes(a)?t.filter(s=>s!==a):[...t,a])},V=a=>{a.target.files[0]&&C(a.target.files[0])},Y=async a=>{a.preventDefault();const t=i,s=`${t}_version`,u=`${t}_url`;if(!r[s]){d.error("Version number is required");return}if(t==="android"&&!l&&!r[u]&&!r[`${t}_text`]){d.error("Please upload an APK, enter a URL, or provide instructions");return}if(t==="ios"&&!r[u]&&!r[`${t}_text`]){d.error("Please enter a URL or provide fallback instructions");return}if(c==="selected"&&p.length===0){d.error("Please select at least one user");return}F(!0);const x=d.loading("Starting deployment...");try{let g=r[u];if(t==="android"&&l){d.loading("Uploading APK: 0%",{id:x});const N=re(J,`apk_uploads/v${r.android_version}/${l.name}`),$=ae(N,l);await new Promise((H,X)=>{$.on("state_changed",y=>{const E=y.bytesTransferred/y.totalBytes*100;S(E),d.loading(`Uploading APK: ${Math.round(E)}%`,{id:x})},y=>X(y),async()=>{g=await se($.snapshot.ref),H()})})}d.loading("Updating configuration...",{id:x});const Z={...r,[u]:g,target_mode:c,target_user_ids:c==="selected"?p:[],updated_at:new Date().toISOString(),apk_url:t==="android"?g:r.android_url||r.apk_url||"",force_update:t==="android"?r.android_force_update:r.android_force_update??!1,release_notes:t==="android"?r.android_release_notes:r.android_release_notes||""};await te(M(k,"app_config","deploy_config"),Z);const G=t==="android"?"Android":"iOS";d.success(`${G} v${r[s]} deployed successfully!`,{id:x}),m(N=>({...N,[u]:g})),C(null),S(0)}catch(g){console.error("Error saving update:",g),d.error("Deployment failed: "+g.message,{id:x})}finally{F(!1)}};if(P)return e.jsx(L,{children:e.jsxs("div",{className:"loading-state",children:[e.jsx("div",{className:"spinner"}),e.jsx("p",{children:"Loading deployment configuration..."})]})});const o=i;return e.jsxs(L,{children:[e.jsxs("div",{className:"page-container",children:[e.jsx("header",{className:"page-header",children:e.jsxs("div",{className:"header-content",children:[e.jsxs("div",{children:[e.jsx("h1",{className:"page-title",children:"App Deployment"}),e.jsx("p",{className:"page-subtitle",children:"Manage app versions and OTA updates for Android & iOS"})]}),e.jsxs("div",{className:"version-badges",children:[e.jsxs("div",{className:"current-badge",children:[e.jsx("span",{className:"label",children:"🤖 Android"}),e.jsx("span",{className:"version",children:r.android_version||"v0.0.0"})]}),e.jsxs("div",{className:"current-badge ios-badge",children:[e.jsx("span",{className:"label",children:"🍎 iOS"}),e.jsx("span",{className:"version",children:r.ios_version||"v0.0.0"})]})]})]})}),e.jsxs("div",{className:"platform-tabs",children:[e.jsxs("button",{className:`tab-btn ${i==="android"?"active android":""}`,onClick:()=>A("android"),children:[e.jsx(D,{size:18}),"Android"]}),e.jsxs("button",{className:`tab-btn ${i==="ios"?"active ios":""}`,onClick:()=>A("ios"),children:[e.jsx(O,{size:18}),"iOS"]})]}),e.jsxs("div",{className:"deployment-grid",children:[e.jsx("div",{className:"main-column",children:e.jsxs("form",{onSubmit:Y,className:"card deployment-card",children:[e.jsxs("div",{className:"card-header",children:[e.jsx("div",{className:`icon-wrapper ${i==="android"?"bg-green":"bg-dark"}`,children:i==="android"?e.jsx(D,{size:24}):e.jsx(O,{size:24})}),e.jsxs("div",{children:[e.jsxs("h3",{children:[i==="android"?"Android":"iOS"," Release"]}),e.jsxs("p",{children:["Configure and deploy a new ",i==="android"?"Android":"iOS"," version"]})]})]}),e.jsxs("div",{className:"form-grid",children:[e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Version Number"}),e.jsxs("div",{className:"input-wrapper",children:[e.jsx(de,{size:18,className:"input-icon"}),e.jsx("input",{type:"text",value:r[`${o}_version`],onChange:a=>m({...r,[`${o}_version`]:a.target.value}),placeholder:"e.g. 1.0.1",className:"input-field with-icon",required:!0})]}),e.jsx("small",{className:"hint",children:"Must be higher than the current live version."})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:i==="android"?"Update URL (Optional if uploading APK)":"App Store / TestFlight URL"}),e.jsxs("div",{className:"input-wrapper",children:[e.jsx(le,{size:18,className:"input-icon"}),e.jsx("input",{type:"url",value:r[`${o}_url`],onChange:a=>m({...r,[`${o}_url`]:a.target.value}),placeholder:i==="android"?"https://play.google.com/store/...":"https://apps.apple.com/...",className:"input-field with-icon",required:i==="ios"})]})]}),e.jsx("div",{className:"form-group checkbox-section",children:e.jsxs("label",{className:`checkbox-card ${r[`${o}_force_update`]?"checked":""}`,children:[e.jsx("input",{type:"checkbox",checked:r[`${o}_force_update`],onChange:a=>m({...r,[`${o}_force_update`]:a.target.checked})}),e.jsxs("div",{className:"checkbox-content",children:[e.jsxs("div",{className:"cb-header",children:[e.jsx(pe,{size:20,className:r[`${o}_force_update`]?"text-red":"text-gray"}),e.jsx("span",{className:"cb-title",children:"Force Update"})]}),e.jsx("p",{className:"cb-desc",children:"Users will be blocked from using the app until they update."})]})]})}),e.jsxs("div",{className:"form-group full-width",children:[e.jsx("label",{children:"Update Instructions (Optional)"}),e.jsxs("div",{className:"input-wrapper",children:[e.jsx(w,{size:18,className:"input-icon"}),e.jsx("input",{type:"text",value:r[`${o}_text`],onChange:a=>m({...r,[`${o}_text`]:a.target.value}),placeholder:"e.g. Please update via TestFlight or contact admin.",className:"input-field with-icon"})]}),e.jsx("small",{className:"hint",children:"Additional instructions to show to users (e.g. manual update steps)."})]})]}),e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"Release Notes"}),e.jsx("textarea",{value:r[`${o}_release_notes`],onChange:a=>m({...r,[`${o}_release_notes`]:a.target.value}),rows:4,className:"input-field",placeholder:`- Added new feature X
- Fixed bug Y
- Improved performance`})]}),i==="android"&&e.jsxs("div",{className:"form-group",children:[e.jsx("label",{children:"APK File (Optional)"}),e.jsxs("div",{className:`upload-zone ${l?"has-file":""}`,children:[e.jsx("input",{type:"file",accept:".apk",onChange:V,id:"apk-upload",hidden:!0}),e.jsxs("label",{htmlFor:"apk-upload",className:"upload-label",children:[e.jsx("div",{className:"cloud-icon",children:e.jsx(me,{size:40})}),e.jsxs("div",{className:"upload-text",children:[l?e.jsx("span",{className:"filename",children:l.name}):e.jsx("span",{children:"Click or Drag APK here"}),e.jsx("span",{className:"filesize",children:l?(l.size/1024/1024).toFixed(2)+" MB":"Supports .apk only"})]})]})]}),b&&e.jsxs("div",{className:"progress-container",children:[e.jsxs("div",{className:"progress-info",children:[e.jsx("span",{children:"Uploading..."}),e.jsxs("span",{children:[Math.round(z),"%"]})]}),e.jsx("div",{className:"progress-bar-bg",children:e.jsx("div",{className:"progress-bar-fill",style:{width:`${z}%`}})})]})]}),e.jsxs("div",{className:"targeting-section",children:[e.jsxs("h4",{children:[e.jsx(ie,{size:18})," Deployment Target"]}),e.jsxs("div",{className:"target-options",children:[e.jsxs("label",{className:`target-option ${c==="all"?"active":""}`,children:[e.jsx("input",{type:"radio",name:"targetMode",value:"all",checked:c==="all",onChange:()=>_("all")}),e.jsxs("div",{className:"target-content",children:[e.jsx("span",{className:"target-title",children:"📢 All Users"}),e.jsx("span",{className:"target-desc",children:"Push update to every user"})]})]}),e.jsxs("label",{className:`target-option ${c==="selected"?"active":""}`,children:[e.jsx("input",{type:"radio",name:"targetMode",value:"selected",checked:c==="selected",onChange:()=>_("selected")}),e.jsxs("div",{className:"target-content",children:[e.jsx("span",{className:"target-title",children:"🎯 Selected Users"}),e.jsx("span",{className:"target-desc",children:"Choose specific users to update"})]})]})]}),c==="selected"&&e.jsxs("div",{className:"user-selector",children:[e.jsxs("div",{className:"selector-header",children:[e.jsxs("div",{className:"selector-search",children:[e.jsx(oe,{size:16}),e.jsx("input",{type:"text",placeholder:"Search users...",value:j,onChange:a=>R(a.target.value)})]}),e.jsxs("div",{className:"selector-actions",children:[e.jsx("button",{type:"button",className:"btn-sm",onClick:()=>v(f.map(a=>a.id)),children:"Select All"}),e.jsx("button",{type:"button",className:"btn-sm btn-outline",onClick:()=>v([]),children:"Clear"})]})]}),p.length>0&&e.jsxs("div",{className:"selected-count",children:[e.jsx(ne,{size:14}),p.length," user",p.length>1?"s":""," selected"]}),e.jsxs("div",{className:"user-list",children:[U.map(a=>e.jsxs("label",{className:`user-item ${p.includes(a.id)?"selected":""}`,children:[e.jsx("input",{type:"checkbox",checked:p.includes(a.id),onChange:()=>q(a.id)}),e.jsxs("div",{className:"user-info",children:[e.jsx("span",{className:"user-name",children:a.fullName||"No Name"}),e.jsx("span",{className:"user-email",children:a.email})]}),a.department&&e.jsx("span",{className:"user-dept",children:a.department})]},a.id)),U.length===0&&e.jsx("p",{className:"no-users",children:"No users found"})]})]})]}),e.jsx("div",{className:"form-actions",children:e.jsxs("button",{type:"submit",className:"btn btn-primary btn-lg",disabled:b,children:[b?"Deploying...":`Deploy ${i==="android"?"Android":"iOS"} Update`,!b&&e.jsx(ce,{size:18})]})})]})}),e.jsxs("div",{className:"side-column",children:[e.jsxs("div",{className:"card status-card",children:[e.jsxs("div",{className:"card-header",children:[e.jsx("div",{className:"icon-wrapper bg-blue",children:e.jsx(w,{size:24})}),e.jsx("h3",{children:"Current Status"})]}),e.jsx("h5",{className:"status-section-title",children:"🤖 Android"}),e.jsxs("div",{className:"status-list",children:[e.jsxs("div",{className:"status-item",children:[e.jsx("span",{className:"label",children:"Version"}),e.jsx("span",{className:"value",children:r.android_version||"N/A"})]}),e.jsxs("div",{className:"status-item",children:[e.jsx("span",{className:"label",children:"Update Type"}),e.jsx("span",{className:`badge ${r.android_force_update?"badge-red":"badge-green"}`,children:r.android_force_update?"Forced":"Optional"})]}),r.android_url&&e.jsx("div",{className:"status-item",children:e.jsx("a",{href:r.android_url,target:"_blank",rel:"noreferrer",className:"mini-link",children:"Open Link ↗"})})]}),e.jsx("h5",{className:"status-section-title",style:{marginTop:"1.5rem"},children:"🍎 iOS"}),e.jsxs("div",{className:"status-list",children:[e.jsxs("div",{className:"status-item",children:[e.jsx("span",{className:"label",children:"Version"}),e.jsx("span",{className:"value",children:r.ios_version||"N/A"})]}),e.jsxs("div",{className:"status-item",children:[e.jsx("span",{className:"label",children:"Update Type"}),e.jsx("span",{className:`badge ${r.ios_force_update?"badge-red":"badge-green"}`,children:r.ios_force_update?"Forced":"Optional"})]}),r.ios_url&&e.jsx("div",{className:"status-item",children:e.jsx("a",{href:r.ios_url,target:"_blank",rel:"noreferrer",className:"mini-link",children:"Open Link ↗"})})]}),e.jsxs("div",{className:"status-list",style:{marginTop:"1.5rem"},children:[e.jsxs("div",{className:"status-item",children:[e.jsx("span",{className:"label",children:"Target"}),e.jsx("span",{className:`badge ${r.target_mode==="all"?"badge-green":"badge-blue"}`,children:r.target_mode==="all"?"All Users":`${(r.target_user_ids||[]).length} Selected`})]}),e.jsxs("div",{className:"status-item",children:[e.jsx("span",{className:"label",children:"Last Updated"}),e.jsx("span",{className:"value text-sm",children:r.updated_at?new Date(r.updated_at).toLocaleDateString():"Never"})]})]})]}),e.jsxs("div",{className:"card guide-card",children:[e.jsxs("h4",{children:[e.jsx(w,{size:18})," Deployment Guide"]}),e.jsxs("ul",{children:[e.jsxs("li",{children:["Increment the ",e.jsx("strong",{children:"Version Number"})," in ",e.jsx("code",{children:"pubspec.yaml"})," before building."]}),e.jsxs("li",{children:["For ",e.jsx("strong",{children:"Android"}),", upload APK or paste a Play Store link."]}),e.jsxs("li",{children:["For ",e.jsx("strong",{children:"iOS"}),", paste an App Store or TestFlight link."]}),e.jsxs("li",{children:["Use ",e.jsx("strong",{children:"Selected Users"})," for beta testing before rolling out to everyone."]})]})]})]})]})]}),e.jsx("style",{children:`
                .deployment-grid {
                    display: grid;
                    grid-template-columns: 2fr 1fr;
                    gap: 2rem;
                }

                .page-header {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                }

                .header-content {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    width: 100%;
                }

                .version-badges {
                    display: flex;
                    gap: 0.75rem;
                }

                .current-badge {
                    background: var(--bg-surface);
                    padding: 0.5rem 1rem;
                    border-radius: var(--radius-lg);
                    box-shadow: var(--shadow-sm);
                    display: flex;
                    flex-direction: column;
                    align-items: flex-end;
                    border: 1px solid var(--border-color);
                }
                .current-badge .label {
                    font-size: 0.75rem;
                    color: var(--text-secondary);
                    text-transform: uppercase;
                    letter-spacing: 0.5px;
                }
                .current-badge .version {
                    font-size: 1.25rem;
                    font-weight: 700;
                    color: #10B981;
                }
                .ios-badge .version {
                    color: #6366F1;
                }

                /* Platform Tabs */
                .platform-tabs {
                    display: flex;
                    gap: 0.5rem;
                    margin-bottom: 1.5rem;
                    background: var(--bg-surface);
                    padding: 0.375rem;
                    border-radius: var(--radius-lg);
                    box-shadow: var(--shadow-sm);
                    width: fit-content;
                    border: 1px solid var(--border-color);
                }
                .tab-btn {
                    padding: 0.625rem 1.5rem;
                    border: none;
                    border-radius: var(--radius-md);
                    cursor: pointer;
                    font-weight: 600;
                    font-size: 0.9rem;
                    display: flex;
                    align-items: center;
                    gap: 0.5rem;
                    background: transparent;
                    color: var(--text-secondary);
                    transition: all 0.25s;
                }
                .tab-btn:hover { background: #F1F5F9; }
                .tab-btn.active.android {
                    background: linear-gradient(135deg, #10B981, #059669);
                    color: white;
                    box-shadow: 0 2px 8px rgba(16, 185, 129, 0.3);
                }
                .tab-btn.active.ios {
                    background: linear-gradient(135deg, #6366F1, #4F46E5);
                    color: white;
                    box-shadow: 0 2px 8px rgba(99, 102, 241, 0.3);
                }

                .card-header {
                    display: flex;
                    align-items: center;
                    gap: 1rem;
                    margin-bottom: 2rem;
                    padding-bottom: 1rem;
                    border-bottom: 1px solid var(--border-color);
                }
                .card-header h3 { margin: 0; font-size: 1.25rem; }
                .card-header p { margin: 0; color: var(--text-secondary); font-size: 0.9rem; }

                .icon-wrapper {
                    width: 48px;
                    height: 48px;
                    border-radius: 12px;
                    display: flex;
                    align-items: center;
                    justify-content: center;
                    color: white;
                    flex-shrink: 0;
                }
                .bg-blue { background: linear-gradient(135deg, #3B82F6, #2563EB); }
                .bg-green { background: linear-gradient(135deg, #10B981, #059669); }
                .bg-dark { background: linear-gradient(135deg, #6366F1, #4F46E5); }

                .input-wrapper { position: relative; }
                .input-icon {
                    position: absolute;
                    left: 1rem;
                    top: 50%;
                    transform: translateY(-50%);
                    color: var(--text-secondary);
                }
                .input-field.with-icon { padding-left: 3rem; }

                .checkbox-card {
                    display: block;
                    cursor: pointer;
                    border: 1px solid var(--border-color);
                    border-radius: var(--radius-md);
                    padding: 1rem;
                    transition: all 0.2s;
                }
                .checkbox-card:hover { border-color: var(--primary-blue); }
                .checkbox-card.checked {
                    background-color: #FEF2F2;
                    border-color: #EF4444;
                }
                .checkbox-card input { display: none; }
                .cb-header { display: flex; align-items: center; gap: 0.5rem; margin-bottom: 0.25rem; }
                .cb-title { font-weight: 600; font-size: 1rem; }
                .cb-desc { font-size: 0.875rem; color: var(--text-secondary); margin: 0; }
                .text-red { color: #DC2626; }
                .text-gray { color: #9CA3AF; }

                .upload-zone {
                    border: 2px dashed var(--border-color);
                    border-radius: var(--radius-lg);
                    padding: 2rem;
                    background: var(--bg-surface-hover);
                    transition: all 0.2s;
                    cursor: pointer;
                }
                .upload-zone:hover {
                    background: var(--sidebar-hover);
                    border-color: var(--primary-blue);
                }
                .upload-zone.has-file {
                    background: rgba(37, 99, 235, 0.1);
                    border-color: var(--primary-blue);
                    border-style: solid;
                }
                .upload-label {
                    display: flex;
                    flex-direction: column;
                    align-items: center;
                    gap: 1rem;
                    cursor: pointer;
                    width: 100%;
                }
                .cloud-icon {
                    background: var(--bg-surface);
                    padding: 1rem;
                    border-radius: 50%;
                    box-shadow: var(--shadow-sm);
                    color: var(--primary-blue);
                }
                .upload-text {
                    text-align: center;
                    display: flex;
                    flex-direction: column;
                    gap: 0.25rem;
                }
                .filename { font-weight: 600; color: var(--text-main); }
                .filesize { color: var(--text-secondary); font-size: 0.875rem; }

                .progress-container { margin-top: 1rem; }
                .progress-info { display: flex; justify-content: space-between; font-size: 0.875rem; margin-bottom: 0.5rem; }
                .progress-bar-bg { height: 8px; background: #E2E8F0; border-radius: 4px; overflow: hidden; }
                .progress-bar-fill { height: 100%; background: var(--primary-blue); transition: width 0.3s ease; }

                /* Targeting Section */
                .targeting-section {
                    margin-top: 1rem;
                    padding: 1.25rem;
                    border: 1px solid var(--border-color);
                    border-radius: var(--radius-lg);
                    background: var(--bg-surface-hover);
                }
                .targeting-section h4 {
                    display: flex;
                    align-items: center;
                    gap: 0.5rem;
                    margin: 0 0 1rem 0;
                    font-size: 1rem;
                    color: var(--text-main);
                }
                .target-options {
                    display: grid;
                    grid-template-columns: 1fr 1fr;
                    gap: 0.75rem;
                    margin-bottom: 1rem;
                }
                .target-option {
                    display: flex;
                    align-items: center;
                    gap: 0.75rem;
                    padding: 1rem;
                    border: 2px solid var(--border-color);
                    border-radius: var(--radius-md);
                    cursor: pointer;
                    transition: all 0.2s;
                    background: var(--bg-surface);
                }
                .target-option:hover { border-color: var(--primary-blue); }
                .target-option.active {
                    border-color: var(--primary-blue);
                    background: rgba(37, 99, 235, 0.1);
                }
                .target-option input { display: none; }
                .target-content { display: flex; flex-direction: column; }
                .target-title { font-weight: 600; font-size: 0.95rem; }
                .target-desc { font-size: 0.8rem; color: var(--text-secondary); }

                /* User Selector */
                .user-selector {
                    border: 1px solid var(--border-color);
                    border-radius: var(--radius-md);
                    background: var(--bg-surface);
                    overflow: hidden;
                }
                .selector-header {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    padding: 0.75rem;
                    background: var(--bg-surface-hover);
                    border-bottom: 1px solid var(--border-color);
                    gap: 0.5rem;
                }
                .selector-search {
                    display: flex;
                    align-items: center;
                    gap: 0.5rem;
                    flex: 1;
                    color: var(--text-secondary);
                }
                .selector-search input {
                    border: none;
                    background: transparent;
                    font-size: 0.875rem;
                    outline: none;
                    width: 100%;
                }
                .selector-actions {
                    display: flex;
                    gap: 0.375rem;
                }
                .btn-sm {
                    padding: 0.25rem 0.625rem;
                    font-size: 0.75rem;
                    border-radius: 6px;
                    border: 1px solid var(--primary-blue);
                    background: var(--primary-blue);
                    color: white;
                    cursor: pointer;
                    font-weight: 600;
                }
                .btn-sm.btn-outline {
                    background: transparent;
                    color: var(--text-secondary);
                    border-color: var(--border-color);
                }
                .selected-count {
                    display: flex;
                    align-items: center;
                    gap: 0.375rem;
                    padding: 0.5rem 0.75rem;
                    background: #EFF6FF;
                    color: var(--primary-blue);
                    font-size: 0.8rem;
                    font-weight: 600;
                    border-bottom: 1px solid var(--border-color);
                }
                .user-list {
                    max-height: 280px;
                    overflow-y: auto;
                }
                .user-item {
                    display: flex;
                    align-items: center;
                    gap: 0.75rem;
                    padding: 0.625rem 0.75rem;
                    border-bottom: 1px solid #F1F5F9;
                    cursor: pointer;
                    transition: background 0.15s;
                }
                .user-item:hover { background: #F8FAFC; }
                .user-item.selected { background: #EFF6FF; }
                .user-item:last-child { border-bottom: none; }
                .user-item input[type="checkbox"] {
                    accent-color: var(--primary-blue);
                    width: 16px;
                    height: 16px;
                }
                .user-info {
                    flex: 1;
                    display: flex;
                    flex-direction: column;
                }
                .user-name { font-weight: 500; font-size: 0.875rem; }
                .user-email { font-size: 0.75rem; color: var(--text-secondary); }
                .user-dept {
                    font-size: 0.7rem;
                    padding: 0.125rem 0.5rem;
                    background: #F1F5F9;
                    border-radius: 4px;
                    color: var(--text-secondary);
                    font-weight: 500;
                }
                .no-users {
                    text-align: center;
                    padding: 2rem;
                    color: var(--text-secondary);
                    font-size: 0.875rem;
                }

                /* Status Card */
                .status-section-title {
                    margin: 0 0 0.75rem 0;
                    font-size: 0.9rem;
                    color: var(--text-main);
                }
                .status-list { display: flex; flex-direction: column; gap: 0.75rem; }
                .status-item {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    padding-bottom: 0.5rem;
                    border-bottom: 1px dashed var(--border-color);
                }
                .status-item:last-child { border-bottom: none; }
                .status-item .label { color: var(--text-secondary); font-size: 0.85rem; }
                .status-item .value { font-weight: 600; }

                .badge {
                    padding: 0.25rem 0.75rem;
                    border-radius: 20px;
                    font-size: 0.75rem;
                    font-weight: 600;
                }
                .badge-green { background: #DCFCE7; color: #166534; }
                .badge-red { background: #FEE2E2; color: #991B1B; }
                .badge-blue { background: #DBEAFE; color: #1E40AF; }

                .mini-link {
                    font-size: 0.8rem;
                    color: var(--primary-blue);
                    font-weight: 500;
                    text-decoration: none;
                }
                .mini-link:hover { text-decoration: underline; }

                .guide-card {
                    margin-top: 1.5rem;
                    background: #FFFBEB;
                    border: 1px solid #FEF3C7;
                }
                .guide-card h4 { color: #92400E; margin-bottom: 1rem; display: flex; align-items: center; gap: 0.5rem; }
                .guide-card ul { padding-left: 1.25rem; color: #92400E; font-size: 0.9rem; }
                .guide-card li { margin-bottom: 0.5rem; }

                .btn-lg {
                    width: 100%;
                    padding: 1rem;
                    font-size: 1.1rem;
                    gap: 0.75rem;
                }

                @media (max-width: 900px) {
                    .deployment-grid { grid-template-columns: 1fr; }
                    .version-badges { flex-direction: column; }
                    .target-options { grid-template-columns: 1fr; }
                }
            `})]})};export{je as default};
