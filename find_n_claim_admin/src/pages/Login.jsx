import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../hooks/useAuth';
import { PlusSquare, Eye, EyeOff } from 'lucide-react';
import toast from 'react-hot-toast';
import '../styles/global.css';

const Login = () => {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [loading, setLoading] = useState(false);
  const { login } = useAuth();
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
      }
      toast.error(msg);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="login-container">
      <div className="login-card">
        <div className="login-header">
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '1rem', marginBottom: '1rem' }}>
            {/* 1. App Icon */}
            <img src={`${import.meta.env.BASE_URL}icon.png`} alt="App Logo" style={{ width: 48, height: 48, objectFit: 'contain', borderRadius: 10 }} />

            {/* 2. Text */}
            <div>
              <h1 className="brand-title" style={{ fontSize: '1.5rem', margin: 0 }}>Find N Claim</h1>
              <p className="brand-subtitle" style={{ margin: 0 }}>Admin Panel</p>
            </div>

            {/* 3. AIIMS Logo */}
            <img
              src={`${import.meta.env.BASE_URL}aiims_logo.png`}
              alt="AIIMS Logo"
              style={{ width: 48, height: 48, objectFit: 'contain', borderRadius: 24 }}
              onError={(e) => { e.target.style.display = 'none'; }}
            />
          </div>
        </div>

        <form onSubmit={handleSubmit} className="login-form">
          <div className="form-group">
            <label htmlFor="email">Email Address</label>
            <input
              type="email"
              id="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="admin@example.com"
              required
              className="form-input"
            />
          </div>

          <div className="form-group">
            <label htmlFor="password">Password</label>
            <div className="password-input-wrapper">
              <input
                type={showPassword ? 'text' : 'password'}
                id="password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="••••••••"
                required
                className="form-input"
              />
              <button
                type="button"
                className="toggle-password"
                onClick={() => setShowPassword(!showPassword)}
              >
                {showPassword ? <EyeOff size={20} /> : <Eye size={20} />}
              </button>
            </div>
          </div>

          <button type="submit" className="btn btn-primary login-btn" disabled={loading}>
            {loading ? <div className="spinner"></div> : 'Sign In'}
          </button>
        </form>
      </div>

      <style>{`
        .login-container {
          display: flex;
          align-items: center;
          justify-content: center;
          min-height: 100vh;
          background-color: var(--bg-color);
          padding: var(--spacing-md);
        }

        .login-card {
          background: white;
          border-radius: var(--radius-lg);
          box-shadow: var(--shadow-md);
          width: 100%;
          max-width: 400px;
          overflow: hidden;
          animation: slideUp 0.5s ease-out;
        }

        .login-header {
          background-color: #E0F2FE; /* Light blue tint */
          padding: var(--spacing-xl) var(--spacing-lg);
          text-align: center;
          border-bottom: 1px solid var(--border-color);
        }

        .brand-logo {
          display: inline-flex;
          align-items: center;
          justify-content: center;
          margin-bottom: var(--spacing-md);
          background: white;
          padding: 8px;
          border-radius: 12px;
          box-shadow: var(--shadow-sm);
        }

        .brand-title {
          font-size: 1.5rem;
          color: var(--primary-blue);
          margin-bottom: 4px;
        }

        .brand-subtitle {
          color: var(--text-secondary);
          font-size: 0.875rem;
          font-weight: 500;
        }

        .login-form {
          padding: var(--spacing-xl);
          display: flex;
          flex-direction: column;
          gap: var(--spacing-lg);
        }

        .form-group {
          display: flex;
          flex-direction: column;
          gap: var(--spacing-xs);
        }

        .form-group label {
          font-size: 0.875rem;
          font-weight: 600;
          color: var(--text-main);
        }

        .form-input {
          padding: 0.75rem;
          border: 1px solid var(--border-color);
          border-radius: var(--radius-md);
          font-size: 1rem;
          transition: border-color 0.2s;
        }

        .form-input:focus {
          outline: none;
          border-color: var(--primary-blue);
          box-shadow: 0 0 0 3px rgba(0, 128, 255, 0.1);
        }

        .password-input-wrapper {
          position: relative;
        }

        .password-input-wrapper input {
          width: 100%;
          padding-right: 40px;
        }

        .toggle-password {
          position: absolute;
          right: 10px;
          top: 50%;
          transform: translateY(-50%);
          background: none;
          border: none;
          color: var(--text-secondary);
          display: flex;
          align-items: center;
          justify-content: center;
        }

        .toggle-password:hover {
          color: var(--text-main);
        }

        .login-btn {
          width: 100%;
          padding: 0.875rem;
          font-size: 1rem;
        }
      `}</style>
    </div>
  );
};

export default Login;
