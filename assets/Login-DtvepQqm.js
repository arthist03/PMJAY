import{u as w,a as y,j as e,z as i}from"./index-DvDThR6i.js";import{b as t}from"./charts-DfZyhr68.js";import{c as v,a as j}from"./icon-AMQit6jK.js";import{E as k}from"./eye-B0sM3O2T.js";import"./firebase-CxJuFEAJ.js";const N=v("EyeOff",[["path",{d:"M9.88 9.88a3 3 0 1 0 4.24 4.24",key:"1jxqfv"}],["path",{d:"M10.73 5.08A10.43 10.43 0 0 1 12 5c7 0 10 7 10 7a13.16 13.16 0 0 1-1.67 2.68",key:"9wicm4"}],["path",{d:"M6.61 6.61A13.526 13.526 0 0 0 2 12s3 7 10 7a9.74 9.74 0 0 0 5.39-1.61",key:"1jreej"}],["line",{x1:"2",x2:"22",y1:"2",y2:"22",key:"a6p6uj"}]]),F=()=>{const[s,m]=t.useState(""),[d,g]=t.useState(""),[l,f]=t.useState(!1),[c,o]=t.useState(!1),{login:h,loginWithGoogle:u}=w(),p=y(),b=async a=>{if(a.preventDefault(),!s||!d){i.error("Please fill in all fields");return}o(!0);try{await h(s,d),p("/dashboard")}catch(r){let n="Failed to sign in.";r.code==="auth/invalid-credential"||r.code==="auth/user-not-found"||r.code==="auth/wrong-password"?n="Invalid email or password.":r.code==="auth/too-many-requests"?n="Too many failed attempts. Please try again later.":r.message==="firebase-not-configured"&&(n="Admin Firebase config missing. Please set VITE_FIREBASE_* in admin/.env."),i.error(n)}finally{o(!1)}},x=async()=>{o(!0);try{await u(),p("/dashboard")}catch(a){a.message==="access-denied"?i.error("Access Denied: Admin privileges required."):a.message==="profile-not-found"?i.error("Access Denied: User profile not found."):a.message==="firebase-not-configured"?i.error("Admin Firebase config missing. Please set VITE_FIREBASE_* in admin/.env."):a.code==="auth/unauthorized-domain"?i.error("This domain is not authorized in Firebase Auth. Add your admin URL to Authorized domains."):a.code==="auth/operation-not-allowed"?i.error("Google sign-in is not enabled in Firebase Authentication for this project."):a.code==="auth/popup-blocked"?i.error("Popup was blocked by browser. Allow popups and try again."):a.code==="auth/network-request-failed"?i.error("Network error while signing in with Google. Check internet and retry."):a.code!=="auth/popup-closed-by-user"&&i.error(`Failed to sign in with Google (${a.code||"unknown-error"}).`)}finally{o(!1)}};return e.jsxs("div",{className:"login-wrapper",children:[e.jsxs("div",{className:"login-split",children:[e.jsxs("div",{className:"login-brand-side",children:[e.jsxs("div",{className:"brand-content",children:[e.jsxs("div",{className:"logo-container animate-fade-in-up",children:[e.jsx("img",{src:j,alt:"App Logo",className:"brand-icon"}),e.jsxs("div",{className:"brand-text",children:[e.jsx("h1",{children:"MediPackages"}),e.jsx("p",{children:"Admin Control Center"})]})]}),e.jsxs("div",{className:"hero-text animate-fade-in-up delay-1",children:[e.jsx("h2",{children:"Manage your healthcare ecosystem."}),e.jsx("p",{children:"Sign in to access secure dashboard and administration tools."})]})]}),e.jsx("div",{className:"decorative-circle circle-1"}),e.jsx("div",{className:"decorative-circle circle-2"}),e.jsx("div",{className:"decorative-circle circle-3"})]}),e.jsx("div",{className:"login-form-side",children:e.jsxs("div",{className:"login-card animate-slide-in-right",children:[e.jsxs("div",{className:"form-header",children:[e.jsx("h2",{children:"Welcome Back"}),e.jsx("p",{children:"Please log in to continue"})]}),e.jsx("div",{className:"social-login slide-up-1",children:e.jsxs("button",{type:"button",className:"btn google-btn animate-hover",onClick:x,disabled:c,children:[e.jsx("img",{src:"https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg",alt:"Google",className:"google-icon"}),"Sign in with Google"]})}),e.jsx("div",{className:"divider slide-up-2",children:e.jsx("span",{children:"OR CONTINUE WITH EMAIL"})}),e.jsxs("form",{onSubmit:b,className:"login-form",children:[e.jsxs("div",{className:"form-group slide-up-3",children:[e.jsx("label",{htmlFor:"email",children:"Email Address"}),e.jsx("input",{type:"email",id:"email",value:s,onChange:a=>m(a.target.value),placeholder:"admin@medipackages.com",required:!0,className:"form-input modern-input animate-focus"})]}),e.jsxs("div",{className:"form-group slide-up-4",children:[e.jsx("label",{htmlFor:"password",children:"Password"}),e.jsxs("div",{className:"password-input-wrapper",children:[e.jsx("input",{type:l?"text":"password",id:"password",value:d,onChange:a=>g(a.target.value),placeholder:"••••••••",required:!0,className:"form-input modern-input animate-focus"}),e.jsx("button",{type:"button",className:"toggle-password animate-hover-subtle",onClick:()=>f(!l),children:l?e.jsx(N,{size:18}):e.jsx(k,{size:18})})]})]}),e.jsx("button",{type:"submit",className:"btn btn-primary login-btn slide-up-4 animate-hover",disabled:c,children:c?e.jsx("div",{className:"spinner"}):"Sign In"})]})]})})]}),e.jsx("style",{children:`
        /* Modern Layout */
        .login-wrapper {
          min-height: 100vh;
          display: flex;
          background-color: #f1f5f9;
        }

        .login-split {
          display: flex;
          width: 100%;
          min-height: 100vh;
        }

        /* Left Side: Brand */
        .login-brand-side {
          flex: 1;
          background: linear-gradient(-45deg, #0f172a, #1e293b, #312e81, #1e1b4b, #172554);
          background-size: 400% 400%;
          animation: animateGradient 15s ease infinite;
          color: white;
          padding: 4rem;
          display: flex;
          flex-direction: column;
          justify-content: center;
          position: relative;
          overflow: hidden;
        }

        .brand-content {
          position: relative;
          z-index: 10;
          max-width: 500px;
        }

        .logo-container {
          display: flex;
          align-items: center;
          gap: 1.5rem;
          margin-bottom: 4rem;
        }

        .brand-icon {
          width: 64px;
          height: 64px;
          border-radius: 16px;
          box-shadow: 0 10px 25px rgba(0,0,0,0.2);
          background: white;
          padding: 8px;
        }

        .brand-text h1 {
          font-size: 2.2rem;
          font-weight: 800;
          letter-spacing: -0.5px;
          margin: 0 0 4px 0;
          background: linear-gradient(to right, #60a5fa, #c084fc, #f472b6, #60a5fa);
          background-size: 200% auto;
          -webkit-background-clip: text;
          color: transparent;
          animation: shine 4s linear infinite;
        }

        .brand-text p {
          color: #94a3b8;
          font-size: 1rem;
          margin: 0;
          text-transform: uppercase;
          letter-spacing: 1px;
          font-weight: 600;
        }

        .hero-text h2 {
          font-size: 3rem;
          line-height: 1.2;
          font-weight: 700;
          margin: 0 0 1.5rem 0;
          color: white;
        }

        .hero-text p {
          font-size: 1.125rem;
          color: #cbd5e1;
          line-height: 1.6;
        }

        /* Decorative Background Elements */
        .decorative-circle {
          position: absolute;
          border-radius: 50%;
          filter: blur(80px);
          opacity: 0.6;
          z-index: 1;
          animation: float 8s ease-in-out infinite;
        }

        .circle-1 {
          width: 450px;
          height: 450px;
          background: #3b82f6;
          top: -100px;
          left: -150px;
          animation-delay: 0s;
        }

        .circle-2 {
          width: 350px;
          height: 350px;
          background: #8b5cf6;
          bottom: -50px;
          right: -50px;
          animation-delay: -4s;
        }
        
        .circle-3 {
          width: 250px;
          height: 250px;
          background: #ec4899;
          top: 30%;
          right: 20%;
          animation-delay: -2s;
        }

        /* Right Side: Form */
        .login-form-side {
          flex: 0 0 550px;
          display: flex;
          align-items: center;
          justify-content: center;
          background: white;
          padding: 2rem;
        }

        .login-card {
          width: 100%;
          max-width: 400px;
          padding: 2.5rem;
          background: rgba(255, 255, 255, 0.9);
          backdrop-filter: blur(10px);
          border-radius: 24px;
          box-shadow: 0 25px 50px -12px rgba(0, 0, 0, 0.05);
          border: 1px solid rgba(226, 232, 240, 0.8);
        }

        .form-header {
          text-align: center;
          margin-bottom: 2.5rem;
        }

        .form-header h2 {
          font-size: 1.75rem;
          font-weight: 700;
          color: #0f172a;
          margin: 0 0 0.5rem 0;
        }

        .form-header p {
          color: #64748b;
          font-size: 0.95rem;
          margin: 0;
        }

        .login-form {
          display: flex;
          flex-direction: column;
          gap: 1.25rem;
        }

        .form-group label {
          font-size: 0.85rem;
          font-weight: 600;
          color: #334155;
          margin-bottom: 0.5rem;
          display: block;
        }

        .modern-input {
          width: 100%;
          padding: 0.875rem 1rem;
          border: 2px solid #e2e8f0;
          border-radius: 12px;
          font-size: 1rem;
          color: #0f172a;
          transition: all 0.3s ease;
          background: #f8fafc;
        }

        .modern-input:focus {
          outline: none;
          border-color: #3b82f6;
          background: white;
          box-shadow: 0 0 0 4px rgba(59, 130, 246, 0.1);
        }

        .password-input-wrapper {
          position: relative;
        }

        .toggle-password {
          position: absolute;
          right: 1rem;
          top: 50%;
          transform: translateY(-50%);
          background: none;
          border: none;
          color: #94a3b8;
          cursor: pointer;
          padding: 4px;
          display: flex;
          align-items: center;
          justify-content: center;
          transition: color 0.2s ease;
        }

        .toggle-password:hover {
          color: #3b82f6;
        }

        .login-btn {
          width: 100%;
          padding: 1rem;
          font-size: 1rem;
          font-weight: 600;
          border-radius: 12px;
          margin-top: 0.5rem;
          background: #0080FF;
          color: white;
          border: none;
          cursor: pointer;
          transition: all 0.2s ease;
          display: flex;
          justify-content: center;
          align-items: center;
          height: 52px;
        }

        .login-btn:hover:not(:disabled) {
          background: #006ce6;
          transform: translateY(-1px);
          box-shadow: 0 4px 12px rgba(0, 128, 255, 0.2);
        }

        .divider {
          display: flex;
          align-items: center;
          margin: 1rem 0;
          color: #94a3b8;
          font-size: 0.85rem;
          text-transform: uppercase;
          letter-spacing: 1px;
        }

        .divider::before,
        .divider::after {
          content: "";
          flex: 1;
          border-bottom: 1px solid #e2e8f0;
        }

        .divider span {
          padding: 0 1rem;
        }

        .google-btn {
          width: 100%;
          padding: 1rem;
          background: white;
          border: 2px solid #e2e8f0;
          color: #334155;
          font-weight: 600;
          font-size: 1rem;
          border-radius: 12px;
          display: flex;
          justify-content: center;
          align-items: center;
          gap: 12px;
          cursor: pointer;
          transition: all 0.2s ease;
        }

        .google-btn:hover:not(:disabled) {
          background: #f8fafc;
          border-color: #cbd5e1;
        }

        .google-icon {
          width: 22px;
          height: 22px;
        }

        /* Keyframes */
        @keyframes animateGradient {
          0% { background-position: 0% 50%; }
          50% { background-position: 100% 50%; }
          100% { background-position: 0% 50%; }
        }

        @keyframes float {
          0% { transform: translate(0px, 0px) scale(1); }
          33% { transform: translate(30px, -50px) scale(1.1); }
          66% { transform: translate(-20px, 20px) scale(0.9); }
          100% { transform: translate(0px, 0px) scale(1); }
        }

        @keyframes shine {
          to { background-position: 200% center; }
        }

        @keyframes fadeInUp {
          from { opacity: 0; transform: translateY(20px); }
          to { opacity: 1; transform: translateY(0); }
        }

        @keyframes slideInRight {
          from { opacity: 0; transform: translateX(30px); }
          to { opacity: 1; transform: translateX(0); }
        }

        .animate-fade-in-up {
          animation: fadeInUp 0.8s cubic-bezier(0.16, 1, 0.3, 1) forwards;
        }

        .animate-slide-in-right {
          animation: slideInRight 0.8s cubic-bezier(0.16, 1, 0.3, 1) forwards;
        }

        /* Interactive Animations */
        .animate-hover {
          transition: transform 0.2s cubic-bezier(0.34, 1.56, 0.64, 1), box-shadow 0.2s ease;
        }
        
        .animate-hover:hover:not(:disabled) {
          transform: translateY(-2px) scale(1.02);
        }

        .animate-hover:active:not(:disabled) {
          transform: translateY(1px) scale(0.98);
        }

        .animate-focus {
          transition: all 0.3s cubic-bezier(0.16, 1, 0.3, 1);
        }

        .animate-focus:focus {
          transform: scale(1.01);
          box-shadow: 0 4px 20px -5px rgba(59, 130, 246, 0.3);
        }

        .animate-hover-subtle {
          transition: transform 0.2s ease;
        }

        .animate-hover-subtle:hover {
          transform: translateY(-50%) scale(1.1);
        }

        .delay-1 { animation-delay: 0.2s; opacity: 0; }
        .slide-up-1 { animation: fadeInUp 0.5s cubic-bezier(0.16, 1, 0.3, 1) 0.3s forwards; opacity: 0; }
        .slide-up-2 { animation: fadeInUp 0.5s cubic-bezier(0.16, 1, 0.3, 1) 0.4s forwards; opacity: 0; }
        .slide-up-3 { animation: fadeInUp 0.5s cubic-bezier(0.16, 1, 0.3, 1) 0.5s forwards; opacity: 0; }
        .slide-up-4 { animation: fadeInUp 0.5s cubic-bezier(0.16, 1, 0.3, 1) 0.6s forwards; opacity: 0; }

        /* Responsive Design */
        @media (max-width: 968px) {
          .login-brand-side {
            display: none;
          }
          
          .login-form-side {
            flex: 1;
            padding: 1rem;
            background: #f1f5f9;
          }
          
          .login-card {
            padding: 2rem;
            box-shadow: 0 10px 25px -5px rgba(0, 0, 0, 0.1);
          }
        }
      `})]})};export{F as default};
