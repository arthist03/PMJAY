import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Eye, EyeOff } from 'lucide-react';
import { useAuth } from '../hooks/authContext';
import toast from 'react-hot-toast';
import '../styles/global.css';
import appIcon from '../assets/icon.png';

const Login = () => {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [loading, setLoading] = useState(false);
  const { login, loginWithGoogle } = useAuth();
  const navigate = useNavigate();

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!email || !password) {
      toast.error('Please fill in all fields');
      return;
    }

    setLoading(true);
    try {
      await login(email, password);
      // Login successful, redirect handled by auth state change usually, but here we can force or wait
      // The useAuth hook handles the state update.
      navigate('/dashboard');
    } catch (error) {
      // Error is handled in useAuth or here
      // Firebase errors: auth/invalid-credential, auth/user-not-found
      let msg = 'Failed to sign in.';
      if (error.code === 'auth/invalid-credential' || error.code === 'auth/user-not-found' || error.code === 'auth/wrong-password') {
        msg = 'Invalid email or password.';
      } else if (error.code === 'auth/too-many-requests') {
        msg = 'Too many failed attempts. Please try again later.';
      } else if (error.message === 'firebase-not-configured') {
        msg = 'Admin Firebase config missing. Please set VITE_FIREBASE_* in admin/.env.';
      }
      toast.error(msg);
    } finally {
      setLoading(false);
    }
  };

  const handleGoogleLogin = async () => {
    setLoading(true);
    try {
      await loginWithGoogle();
      navigate('/dashboard');
    } catch (error) {
      if (error.message === 'access-denied') {
        toast.error('Access Denied: Admin privileges required.');
      } else if (error.message === 'profile-not-found') {
        toast.error('Access Denied: User profile not found.');
      } else if (error.message === 'firebase-not-configured') {
        toast.error('Admin Firebase config missing. Please set VITE_FIREBASE_* in admin/.env.');
      } else if (error.code === 'auth/unauthorized-domain') {
        toast.error('This domain is not authorized in Firebase Auth. Add your admin URL to Authorized domains.');
      } else if (error.code === 'auth/operation-not-allowed') {
        toast.error('Google sign-in is not enabled in Firebase Authentication for this project.');
      } else if (error.code === 'auth/popup-blocked') {
        toast.error('Popup was blocked by browser. Allow popups and try again.');
      } else if (error.code === 'auth/network-request-failed') {
        toast.error('Network error while signing in with Google. Check internet and retry.');
      } else if (error.code !== 'auth/popup-closed-by-user') {
        toast.error(`Failed to sign in with Google (${error.code || 'unknown-error'}).`);
      }
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="login-wrapper">
      <div className="login-split">
        {/* Left Side - Brand & Graphics */}
        <div className="login-brand-side">
          <div className="brand-content">
            <div className="logo-container animate-fade-in-up">
              <img src={appIcon} alt="App Logo" className="brand-icon" />
              <div className="brand-text">
                <h1>MediPackages</h1>
                <p>Admin Control Center</p>
              </div>
            </div>
            <div className="hero-text animate-fade-in-up delay-1">
              <h2>Manage your healthcare ecosystem.</h2>
              <p>Sign in to access secure dashboard and administration tools.</p>
            </div>
          </div>
          <div className="decorative-circle circle-1"></div>
          <div className="decorative-circle circle-2"></div>
          <div className="decorative-circle circle-3"></div>
        </div>

        {/* Right Side - Form */}
        <div className="login-form-side">
          <div className="login-card animate-slide-in-right">
            <div className="form-header">
              <h2>Welcome Back</h2>
              <p>Please log in to continue</p>
            </div>

            <div className="social-login slide-up-1">
              <button
                type="button"
                className="btn google-btn animate-hover"
                onClick={handleGoogleLogin}
                disabled={loading}
              >
                <img src="https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg" alt="Google" className="google-icon" />
                Sign in with Google
              </button>
            </div>

            <div className="divider slide-up-2">
              <span>OR CONTINUE WITH EMAIL</span>
            </div>

            <form onSubmit={handleSubmit} className="login-form">
              <div className="form-group slide-up-3">
                <label htmlFor="email">Email Address</label>
                <input
                  type="email"
                  id="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="admin@medipackages.com"
                  required
                  className="form-input modern-input animate-focus"
                />
              </div>

              <div className="form-group slide-up-4">
                <label htmlFor="password">Password</label>
                <div className="password-input-wrapper">
                  <input
                    type={showPassword ? 'text' : 'password'}
                    id="password"
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    placeholder="••••••••"
                    required
                    className="form-input modern-input animate-focus"
                  />
                  <button
                    type="button"
                    className="toggle-password animate-hover-subtle"
                    onClick={() => setShowPassword(!showPassword)}
                  >
                    {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                  </button>
                </div>
              </div>

              <button type="submit" className="btn btn-primary login-btn slide-up-4 animate-hover" disabled={loading}>
                {loading ? <div className="spinner"></div> : 'Sign In'}
              </button>
            </form>
          </div>
        </div>
      </div>

      <style>{`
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
          color: #94A3B8;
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
      `}</style>
    </div>
  );
};

export default Login;
